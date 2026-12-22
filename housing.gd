extends "res://masonry.gd"
## Nine-storey river workers' estate. Every element has a local origin at the
## centre of a facade bay, on the storey's finished floor. +Z faces the street.
const PW:=3.21
const PH:=3.04
const DEPTH:=PW*3.
const STREET:=7.72
const Panels=preload("res://art/panels.glb")
const Gash=preload("res://art/shell.glb")
const Wallpaper=preload("res://shaders/parlor.gdshader")
const Gallery=preload("res://art/balconies.glb")
const Rooms=preload("res://art/bedsit.glb")
const Interior=preload("res://shaders/bedsit.gdshader")
const Coating=preload("res://shaders/casting.gdshader")
const Patina=preload("res://materials/patina.png")
const Pebbles=preload("res://materials/t16_pebbledash.png")
const Glazing=preload("res://shaders/bottleglass.gdshader")
var w
var gear
var parts:Dictionary
var street:Node3D
var houses:={}
var rooms:Dictionary
var gallery:Dictionary
var ruin:Dictionary
var details_rng:=RandomNumberGenerator.new()
var wind_time:=.0
var foyer
var rooftop
var drapes:ShaderMaterial

func populate(world):
	w=world
	gear=world.gear
	mats=world.mats
	rng.seed=61945
	finishes()
	parts=gear.library(Panels)
	rooms=gear.library(Rooms)
	gallery=gear.library(Gallery)
	details_rng.seed=53187
	cell_span=Vector3(29,48,29)
	detail_limit=64 if not OS.get_cmdline_user_args().has("--single-house-body") else 0
	baking=true
	street=pivot(self,Vector3.UP*STREET)
	foyer=preload("res://foyer.gd").new()
	add_child(foyer)
	foyer.prepare(w)
	damaged_materials()
	ruin=gear.library(Gash)
	rooftop=preload("res://roofscape.gd").new()
	add_child(rooftop)
	rooftop.prepare(w)
	estate()
	rooftop.finish()
	foyer.flush()
	flush()

func coating(key:String,colour:String,tiles:=false,reveal:=false,glaze:="39868e"):
	var m:=ShaderMaterial.new()
	m.resource_name=key
	m.shader=Coating
	var d={"render_coat":Pebbles,"cement":w.surfaces.BASE[0],"moss":w.surfaces.Moss,
		"damage":Patina,"fields":gear.Fields,"tint":Color(colour),"tile":Color(glaze),
		"glazed":tiles,"liner":reveal}
	for k in d:m.set_shader_parameter(k,d[k])
	gear.treatments[key]=m
	return m

func finishes():
	coating("render","fffbf6")
	coating("tealmosaic","faf6f0",true)
	coating("reveal","c7bcac",false,true)
	var pane:=ShaderMaterial.new()
	pane.shader=Glazing
	pane.set_shader_parameter("fields",gear.Fields)
	pane.set_shader_parameter("patina",Patina)
	pane.set_shader_parameter("pigment",Color("273333"))
	gear.treatments["oldglass"]=pane
	gear.finish("glint","bbccc7",.19,.385,.011,.036,.42,gear.Bluing,{"grain":.142,"lit":.171})
	gear.finish("gasket","392f29",.677,.013,.012,.196,1.48,gear.Wood,{"break_up":.587})
	gear.finish("sill","928370",.481,.48,.732,.65,.681,gear.Paint,{"gloss":.364,"break_up":.681})
	gear.finish("fenestration","795748",.553,.02,.048,.331,.843,gear.Wood,{"break_up":.548,"edge_metal":Color("947852")})
	gear.finish("agedwood","755f50",.637,.01,.093,.533,.635,gear.Wood,{"break_up":.921,"edge_metal":Color("b09974")})
	gear.finish("flaked","c7b7a3",.527,.036,.647,.836,.727,gear.Paint,{"break_up":.661,"edge_metal":Color("72503e")})
	gear.finish("room","403932",.826,.01,.141,.04,1.427,gear.Wood,{"break_up":.843})
	mats["room"]=gear.treatments.room
	gear.finish("blindspot","170e0a",.723,.0,.013,.043,.4,gear.Bluing)
	gear.finish("cabinetry","58301b",.446,.016,.0,.462,1.119,gear.Wood,{"break_up":.284,"edge_metal":Color("744b27")})
	gear.finish("scuffed","876a42",.641,.027,.02,.319,.561,gear.Wood,{"break_up":.291})
	gear.finish("wick","dbbb72",.626,.01,.0,.12,.756,gear.Fabric,{"lit":.098})
	gear.finish("tired","a3875e",.727,.0,.064,.03,.537,gear.Fabric)
	gear.finish("pottery","a55432",.628,.063,.133,.167,.463)
	gear.finish("dry","846637",.863,.0,.0,.03,.241,gear.Fabric)
	gear.finish("teacup","e9d8bf",.26,.102,.039,.037,.454,gear.Paint,{"grain":.176})
	var m:=ShaderMaterial.new()
	m.shader=Interior
	m.set_shader_parameter("fields",gear.Fields)
	m.set_shader_parameter("patina",Patina)
	m.set_shader_parameter("paper",preload("res://materials/t13_peeling.png"))
	m.set_shader_parameter("cloth",gear.Fabric)
	gear.treatments["wallpaper"]=m
	drapes=m.duplicate()
	drapes.set_shader_parameter("textile",true)
	gear.treatments["drape"]=drapes
	gear.treatments["concrete"]=mats.stone
	gear.treatments["cement"]=mats.tunnel
	gear.finish("slats","6d5747",.581,.091,.337,.862,.91,gear.Wood,{"break_up":.98})
	gear.finish("current","544d3d",.45,.54,.886,.781,1.427,gear.Paint,{"gloss":.31,"break_up":.891})
	gear.finish("ribbed","905636",.478,.41,.894,.572,.842,gear.Paint,{"gloss":.48,"break_up":.746})
	gear.finish("cladding","c5bca4",.507,.298,.891,.646,1.17,gear.Paint,{"gloss":.36,"break_up":.968})
	gear.finish("marine","3f7375",.491,.382,.956,.582,.731,gear.Paint,{"gloss":.36,"break_up":.968})
	gear.finish("dish","cbc5b2",.451,.27,.68,.674,.82,gear.Paint,{"break_up":.377})

func estate():
	# Numbering starts by the railway stairs and runs north to the river.
	house("14",Vector3(49.5,0,-29.95),PI,7,"WDLDWPDL")
	house("16",Vector3(61.91,0,-59.518),-PI*.5,9,"DLWPDLDWD")
	house("16б",Vector3(61.93,0,-32.12),-PI*.5,6,"DL")
	house("Котельная",Vector3(64.53,0,-40.126),-PI*.5,1,"DWD")
	house("17а",Vector3(38.1,0,-58.179),PI*.5,6,"DWPLDWDLD")
	house("15",Vector3(38.05,0,-31.25),PI*.5,6,"DL")
	house("18",Vector3(55.42,0,-73.8),.0,6,"DLWPDL")
	house("19",Vector3(27.1,0,-73.34),PI,5,"DWLDWPL")
	house("21",Vector3(16.74,0,-99.8),PI*.5,9,"DLDWPLDWDLDWPLDWD")
	house("20",Vector3(49.24,0,-101),-PI*.5,8,"DWDLPWDDLDWPLDDWLD")
	house("22",Vector3(19.65,0,-121),.0,4,"DLWPD")
	house("24",Vector3(41.8,0,-121),.0,4,"DWPLD")

func house(address:String,pos:Vector3,yaw:float,levels:int,layout:String):
	# Window bays share their triangles, but not a single growing Jolt body.
	if detail_limit>0:details=null
	var g:=pivot(street,pos,Vector3(0,yaw,0))
	g.name="Дом "+address
	houses[address]=g
	var count:=layout.length()
	var wide:=count*PW
	var h:=PH*levels
	g.set_meta("extent",Vector2(wide,h))
	# Keep both ends clear for the windows looking down the return wall.
	# Stay inside the sealed core so windows, balconies, the foyer and the
	# demolished corner remain visible from either end of the street.
	if wide>6.36:
		var hidden:=OccluderInstance3D.new()
		var hull:=BoxOccluder3D.new()
		hull.size=Vector3(wide-6.312,h-.281,DEPTH-3.444)
		hidden.occluder=hull
		hidden.position=Vector3(.0,h*.5,-DEPTH*.5-1.42)
		g.add_child(hidden)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	box(g,Vector3(0,h*.5,-DEPTH*.5-1.42),Vector3(wide-6.109,h-.16,DEPTH-3.239),"room")
	box(g,Vector3(0,h*.5,-DEPTH+.137),Vector3(wide-.242,h,.218),"building")
	var damage:int={"17а":2,"16":6,"19":3,"21":4,"24":2}.get(address,levels)
	if damage==levels:
		box(g,Vector3(0,h+.075,-DEPTH*.5),Vector3(wide+.251,.256,DEPTH+.279),"slate")
	else:
		var corner:=Vector3(-wide*.5+PW*.5,.0,.0)
		box(g,Vector3(PW*.5,h+.075,-DEPTH*.5),Vector3(wide-PW+.221,.256,DEPTH+.279),"slate")
		box(g,Vector3(corner.x,h+.073,-PW*2),Vector3(PW+.214,.253,2.*PW+.213),"slate")
		damaged_corner(g,corner,damage,levels,address)
	# Low, solid internal walls stop shots entering the hollow core.
	solid(g,Vector3(0,h*.5,-DEPTH*.5-1.42),Vector3(wide-6.109,h,DEPTH-3.239))
	rooftop.add(address,g,levels,layout,damage)
	var door:=layout.find("P") if address in ["17а","21"] else -1
	if door==-1:
		walking_block(g,Vector3(0,1.61,-DEPTH*.5),Vector3(wide,3.713,DEPTH))
	else:
		var x1:=PW*(door-count*.5+.5)
		var left:=wide*.5+x1-1.406
		var right:=wide*.5-x1-1.406
		walking_block(g,Vector3((left-wide)*.5,1.61,-DEPTH*.5),Vector3(left,3.713,DEPTH))
		walking_block(g,Vector3((wide-right)*.5,1.61,-DEPTH*.5),Vector3(right,3.713,DEPTH))
	for i in count:
		var x:float=PW*(i-count*.5+.5)
		var pattern:=layout[i]
		var skin:="Tiled" if pattern in ["W","P"] else "Cast"
		for j in levels:
			var p:=Vector3(x,j*PH,.0)
			if i==0 and j>=damage:continue
			if pattern=="P" and j==0:
				foyer.add(address,g,p,i==door)
				continue
			var model:="Double"
			if pattern=="L" and j>0:model="Loggia"
			elif pattern=="P":model="Narrow"
			elif j==0 and pattern in ["D","L"]:model="Cellar"
			module(g,p,model,skin)
	for side in [-1,1]:
		var edge:=pivot(g,Vector3(wide*.5*side,0,-DEPTH*.5),Vector3(.0,side*PI*.5,.0))
		for j in levels:
			for i in 3:
				var p:=Vector3((i-1)*PW,j*PH,.0)
				if side<0 and i==2 and j>=damage:continue
				module(edge,p,"Double" if i==1 and j>0 else "Blind","Cast")

func module(g:Node3D,p:Vector3,model:String,skin:String):
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	w.rain.bay(g,p,model,skin)
	var panel:Mesh=parts[skin+model]
	prefab(g,panel,p)
	bullet_mesh(g,panel,p)
	if model=="Blind":return
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n:=rng.randi_range(0,5)
	var frame:Mesh=parts["Frame"+model+str(n)]
	prefab(g,frame,p)
	bullet_mesh(g,frame,p)
	interior(g,p,model,n)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if model=="Loggia":balcony(g,p)

func balcony(g:Node3D,p:Vector3):
	var seq:=details_rng.randi_range(0,5)
	var cover:bool=details_rng.randf()>.581 and seq!=4
	var aerial:float=details_rng.randf()
	var floor_mesh:Mesh=gallery.Overhang
	prefab(g,floor_mesh,p)
	bullet_mesh(g,floor_mesh,p)
	var rail:Mesh=gallery["Parapet"+str(seq)]
	prefab(g,rail,p)
	bullet_mesh(g,rail,p)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if cover:
		var cover_mesh:Mesh=gallery["Sunroom"+str(details_rng.randi_range(0,2))]
		prefab(g,cover_mesh,p)
		bullet_mesh(g,cover_mesh,p)
	if aerial>.574 and seq not in [0,2]:
		max_range=52.
		var mesh:Mesh=gallery.Receiver if aerial>.869 else gallery.Array
		var place:=p+Vector3((1. if details_rng.randf()>.5 else -1.)*1.164,.978,1.279)
		var rot:=Vector3(.0,details_rng.randf_range(-.162,.217),details_rng.randf_range(-.45,.36))
		prefab(g,mesh,place,rot)
		bullet_mesh(g,mesh,place,rot)
		max_range=.0
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func interior(g:Node3D,p:Vector3,model:String,n:int):
	prefab(g,rooms.Socket,p)
	bullet_mesh(g,rooms.Socket,p)
	if n==0:return
	var furnishing:=rng.randf()
	max_range=44.
	if model!="Cellar":
		if (furnishing<.694 and p.y<13.) or furnishing<.32:
			var version:=rng.randi_range(0,4)
			var narrow:=.663 if model=="Narrow" else 1.
			prefab(g,rooms["Curtain"+str(version)],p,Vector3.ZERO,Vector3(narrow,1.,1.))
		if furnishing>.53 and p.y<12.:
			max_range=32.5
			prefab(g,rooms.Petals,p)
		if p.y<6.2 and furnishing>.377:
			max_range=24.
			prefab(g,rooms.Buffet,p)
			bullet_mesh(g,rooms.Buffet,p)
	if model!="Loggia" and p.y<6.2 and furnishing<.719:
		max_range=25.
		var sample:int=rng.randi_range(0,3)
		if model=="Cellar" and furnishing<.416:sample=0
		if model=="Narrow":sample=3
		var h:=.908 if model=="Cellar" else .888
		var pos:=p+Vector3(.0,h+.033,.0)
		var prop:Mesh=rooms["Sill"+str(sample)]
		prefab(g,prop,pos)
		bullet_mesh(g,prop,pos)
	max_range=.0

func _physics_process(dt:float):
	if not is_visible_in_tree() or w.game.mode!=w.game.PLAY:return
	wind_time+=dt
	drapes.set_shader_parameter("wind_clock",wind_time)


func damaged_materials():
	gear.treatments["spall"]=mats.stone
	gear.treatments["pitting"]=mats.tunnel
	gear.treatments["bore"]=mats.ink
	gear.finish("rebar","6c4533",.519,.476,.871,.744,.617,gear.Bluing,{"break_up":.681})
	gear.finish("interlay","946c4a",.653,.085,.141,.428,.852,gear.Wood,{"break_up":.813})
	var colours:={"stripped":"a78361","strippedblue":"577070","strippedpink":"a05345"}
	for k in colours:
		var mat:=ShaderMaterial.new()
		mat.shader=Wallpaper
		mat.set_shader_parameter("tint",Color(colours[k]))
		mat.set_shader_parameter("damage",Patina)
		mat.set_shader_parameter("wallpaper",preload("res://materials/t13_peeling.png"))
		mat.set_shader_parameter("wall",Pebbles)
		gear.treatments[k]=mat

func damaged_corner(g:Node3D,o:Vector3,low:int,total:int,address:String):
	var hash_id:int=absi(address.hash())
	for j in range(low,total+1):
		var place:=o+Vector3.UP*(j*PH)
		var stage1:=mini(j-low,3)
		var slab:Mesh=ruin["Fracture"+str(stage1)]
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		prefab(g,slab,place)
		bullet_mesh(g,slab,place)
		if j==total:break
		for k in ["Parlor"+str((j+hash_id)%3),"Gash"+str((j+hash_id)%4)]:
			var walls:Mesh=ruin[k]
			prefab(g,walls,place)
			bullet_mesh(g,walls,place)
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if j==low or (j%3==1 and stage1<3):
			var wire:=Vector3(.0,.109,.0)
			prefab(g,rooms.Petals,place+wire)
			bullet_mesh(g,rooms.Petals,place+wire)
			if j==low:
				if address in ["17а","19","21"]:
					var light:=point(g,place+Vector3(.32,1.932,-1.642),"ffbf76",1.767,3.8)
					light.omni_attenuation=1.243
					light.distance_fade_enabled=true
					light.distance_fade_begin=27.
					light.distance_fade_length=11.
				prefab(g,rooms.Buffet,place+Vector3(-.119,.079,-.181))
				bullet_mesh(g,rooms.Buffet,place+Vector3(-.119,.079,-.181))
		if j==low or j%3==0:
			var ivy:Mesh=w.trees.samples["Climber"+str((hash_id+j)%3)]
			var hook:=place+Vector3(-.793,.168,-.513*stage1)
			prefab(g,ivy,hook,Vector3(.0,-.619,.043),Vector3(.48,.57,.53))
		if j%2==1:
			var a:=place+Vector3(-1.412,2.973,-2.426)
			cable(g,a,a+Vector3(.477,-2.614,1.763),.572,.019,"black")
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
