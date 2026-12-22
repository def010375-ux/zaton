extends RefCounted
## A visual mesh may share a single pass for several individual finishes.
## Vertex alpha selects the paint recipe. Unrelated surfaces retain their own materials.
const Cabinets=preload("res://paint_book.gd")
const Palette=preload("res://shaders/pigments.gdshader")
const DEFAULTS:=["sedan","trimauto","chassis","trolley","trolleytrim","linesman","farebox",
	"panels","shell","balconies","bedsit","plumbing","vestibule",
	"park","boulevard","pipeline","heat_outline","waymarks","river_port","courthouse",
	"barrel_vault","waiting","counters","quay","spall","abutments","spanwork","collapse",
	"causeway","harbor","portwork","summit","electric_car","breakwater","hawser",
	"ascent","saloon","infirmary","fittings","platform","permanent_way","locks"]
var recipes:={}
var stored:={}
var allowed:=DEFAULTS.duplicate()
var skipped:={}
var active:=true
var export_mode:=false
var total:=0
var after:=0
var groups:=0
var checking:=OS.get_cmdline_user_args().has("--run=coatings")
var validated:={}
var failures:=[]
var gear
var media:=[]
func _init(machine):
	gear=machine.get_script()
	media=[gear.Paint,gear.Bluing,gear.Wood,gear.Leather,gear.Fabric]
	for option in OS.get_cmdline_user_args():
		if option=="--single-finishes":active=false
		if option=="--run=paint_bake" and OS.has_feature("editor"):export_mode=true
		if option.begins_with("--palette="):
			allowed=Array(option.trim_prefix("--palette=").split(","))
		if option.begins_with("--keep-paint="):
			for key in option.trim_prefix("--keep-paint=").split(","):skipped[key]=true

func eligible(m:Material)->bool:
	if not m is ShaderMaterial or m.shader!=gear.Surface:return false
	if m.resource_name in ["carlight","sodium"]:return false
	if m.get_shader_parameter("floor_grating") or m.get_shader_parameter("world_space") or m.get_shader_parameter("soot"):return false
	if not m.get_shader_parameter("finish_map") in media:return false
	var span:float=m.get_shader_parameter("span")
	var relief:float=m.get_shader_parameter("relief")
	var luma:float=m.get_shader_parameter("luma")
	return absf(relief-clampf(span*.00138,.000268,.0042))<.000001 and luma<.99

func swatch(m:Material,k:String,value:float)->float:
	var x=m.get_shader_parameter(k)
	return value if x==null else float(x)

func group(surface:Mesh,indices:Array)->ShaderMaterial:
	var paints:=[]
	for row in indices:paints.append(surface.surface_get_material(row))
	if recipes.has(paints):return recipes[paints]
	var combined:=ShaderMaterial.new()
	combined.shader=Palette
	var table:=PackedVector4Array()
	table.resize(128)
	var paths:=["finish_map","blue_map","oak_map","hide_map","cloth_map"]
	for j in media.size():
		combined.set_shader_parameter(paths[j],media[j])
	combined.set_shader_parameter("corrosion",gear.Oxide)
	combined.set_shader_parameter("fields",gear.Fields)
	for i in paints.size():
		var m:ShaderMaterial=paints[i]
		var row:=4*i
		var tint:Color=m.get_shader_parameter("tint")
		tint=tint.srgb_to_linear()
		var border=m.get_shader_parameter("edge_metal")
		var metal:Color=border if border is Color else Color(.62,.54,.42)
		metal=metal.srgb_to_linear()
		table[row]=Vector4(tint.r,tint.g,tint.b,swatch(m,"rough",.431))
		table[row+1]=Vector4(metal.r,metal.g,metal.b,swatch(m,"metal",.34))
		table[row+2]=Vector4(swatch(m,"rust",.41),swatch(m,"edge_wear",.78),swatch(m,"span",1.2),swatch(m,"grain",1.))
		var mapid:=media.find(m.get_shader_parameter("finish_map"))
		table[row+3]=Vector4(swatch(m,"lit",.0),swatch(m,"gloss",.13),float(mapid)+swatch(m,"luma",.32),swatch(m,"break_up",.0))
	combined.set_shader_parameter("swatches",table)
	combined.set_meta(&"recipes",paints)
	recipes[paints]=combined
	return combined

func paint(asset:String,part:String,mesh:Mesh)->Mesh:
	if not active or asset in skipped or mesh.get_surface_count()<2:return mesh
	var id:=asset+"_"+part
	if export_mode:
		if asset not in allowed:return mesh
		if not stored.has(id):
			var indices:=[]
			for i in mesh.get_surface_count():
				if eligible(mesh.surface_get_material(i)):indices.append(i)
			if indices.size()>=2 and indices.size()<=32:
				stored[id]=preload("res://paint_bake.gd").assemble(mesh,indices)
		return mesh
	if not Cabinets.STOCK.has(id):return mesh
	var origin:ArrayMesh=Cabinets.STOCK[id]
	if mesh.get_surface_count()!=origin.get_meta("sources"):return mesh
	for i in mesh.get_surface_count():
		if mesh.surface_get_array_len(i)!=origin.get_meta("vertices")[i]:
			return mesh
	if checking and not validated.has(id):
		if not preload("res://paint_bake.gd").matches(mesh,origin):failures.append(id)
		validated[id]=true
	var grouped:Array=origin.get_meta("paints")
	for i in grouped:
		if not eligible(mesh.surface_get_material(i)):return mesh
	var compound:=origin.duplicate() as ArrayMesh
	compound.surface_set_material(0,group(mesh,grouped))
	# Keep the cumulative ends of the original material runs in the merged
	# triangle stream. Hits can recover the finish without reading GPU data.
	var limits:=PackedInt32Array()
	var index:=0
	for i in grouped:
		index+=mesh.surface_get_array_index_len(i)
		limits.append(index)
	compound.set_meta(&"end_indices",limits)
	for j in range(1,compound.get_surface_count()):
		var from:int=origin.get_meta("direct")[j-1]
		compound.surface_set_material(j,mesh.surface_get_material(from))
	groups+=1
	total+=mesh.get_surface_count()
	after+=compound.get_surface_count()
	return compound

func bake()->bool:
	if not export_mode or stored.is_empty():return false
	return preload("res://paint_bake.gd").save_book(stored)
