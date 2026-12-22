extends "res://geo.gd"
## Surveyed surface of both yards. Rendering, gameplay and the plant scatter
## read one common survey in metres. The ramp is a separate fitted element.
const Base=preload("res://shaders/asphalt.gdshader")
const Survey=preload("res://materials/tarmac_field.png")
const Soil=preload("res://materials/t18_loam.png")
const LEVEL:=7.72
var paving:ShaderMaterial
var w
var game
var columns:=0
var rows:=0
var grid:=.0
var corner:=Vector2.ZERO
var reservoir:=-.0175
var terrain:=PackedFloat32Array()
var scrub:=PackedByteArray()
var tracks:=PackedByteArray()
var strokes:=0
var splashes:=0
var volley_time:=-1.
var hits_in_volley:=0

func populate(world):
	w=world
	game=w.game
	name="Улицы"
	position.y=LEVEL
	mats=world.mats
	opaque()
	var file:=FileAccess.open("res://terrain/survey.bin",FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="ZTN3":
		push_error("Missing or incomplete street survey")
		return
	columns=file.get_32()
	rows=file.get_32()
	grid=float(file.get_32())
	corner.x=file.get_float()
	corner.y=file.get_float()
	reservoir=file.get_float()
	var count:=file.get_32()
	paving.set_shader_parameter("first_point",corner)
	paving.set_shader_parameter("water_y",reservoir)
	terrain=file.get_buffer(4*rows*columns).to_float32_array()
	scrub=file.get_buffer(rows*columns)
	tracks=file.get_buffer(rows*columns)
	bulk=StaticBody3D.new()
	add_child(bulk)
	for i in count:
		patch_at(file,i)
	file.close()

func opaque():
	paving=ShaderMaterial.new()
	paving.shader=Base
	paving.resource_name="Улица после дождя"
	var s=w.surfaces
	var data={"asphalt":s.BASE[s.ROAD],"gravel":s.BASE[s.STONES],"moss":s.Moss,"fields":s.FIELDS,
		"patina":s.Patina,"soil":Soil,"survey":Survey,"ground_y":LEVEL}
	for k in data:paving.set_shader_parameter(k,data[k])

func patch_at(f:FileAccess,i:int):
	var nv:=f.get_32()
	var ni:=f.get_32()
	var nc:=f.get_32()
	var parts:=[]
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX]=f.get_buffer(nv*12).to_vector3_array()
	parts[Mesh.ARRAY_NORMAL]=f.get_buffer(nv*12).to_vector3_array()
	parts[Mesh.ARRAY_INDEX]=f.get_buffer(ni*4).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	var element:=MeshInstance3D.new()
	element.mesh=mesh
	element.name="Полотно "+str(i)
	element.layers=2
	element.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	element.material_override=paving
	add_child(element)
	var floor_piece:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(f.get_buffer(nc*12).to_vector3_array())
	floor_piece.shape=shape
	bulk.add_child(floor_piece)

func spatial(p:Vector3)->Vector2:
	return (Vector2(p.x,p.z)-corner)*grid

func vertex(p:Vector3)->int:
	var index:=spatial(p)
	return clampi(roundi(index.y),0,rows-1)*columns+clampi(roundi(index.x),0,columns-1)

func marsh(p:Vector3)->float:
	return scrub[vertex(p)]/255.

func traffic(p:Vector3)->float:
	return tracks[vertex(p)]/255.

func grade(p:Vector3)->float:
	var offset:=spatial(p)
	var x:=clampf(offset.x,.0,columns-1.0001)
	var y:=clampf(offset.y,.0,rows-1.0001)
	var k:=floori(y)*columns+floori(x)
	var u:=x-floorf(x)
	var v:=y-floorf(y)
	# Interpolate on the same diagonal used to build the street triangles.
	if u+v<=1.:
		return LEVEL+terrain[k]*(1.-u-v)+terrain[k+1]*u+terrain[k+columns]*v
	return LEVEL+terrain[k+columns+1]*(u+v-1.)+terrain[k+columns]*(1.-u)+terrain[k+1]*(1.-v)

func pool(p:Vector3)->bool:
	return p.z< -30. and p.z> -126.856 and p.y<LEVEL+.117 and p.y>LEVEL-.222 and grade(p)<LEVEL+reservoir-.0026

func wade(p:Vector3,velocity:Vector3,body_mass:=1.):
	strokes+=1
	var at:=Vector3(p.x,LEVEL+reservoir+.011,p.z)
	var force:=lerpf(.419,.918,smoothstep(.611,6.03,velocity.length()))*body_mass
	w.water.ripple(at,.153*force)
	game.scatter.splash(at,roundi(10+5.1*force),force)

func hit(pos:Vector3,direction:Vector3,gun:int):
	# A shallow puddle is a visible patch of the ground, never a wall to shots.
	if game.elapsed!=volley_time:
		volley_time=game.elapsed
		hits_in_volley=0
		game.sfx.at("jet"+str(splashes%2),pos,-6.84 if gun==1 else -9.1,rng.randf_range(.947,1.213),5.87)
	if hits_in_volley>4:return
	splashes+=1
	hits_in_volley+=1
	var at:=Vector3(pos.x,LEVEL+reservoir+.017,pos.z)
	var force:=1.284 if gun==1 else 1.091
	w.water.ripple(at,.327*force)
	game.scatter.splash(at,16 if gun==1 else 31,force)
	for i in (9 if gun==1 else 21):
		var ray:=Vector3(direction.x*rng.randf_range(.39,1.071),0,direction.z*rng.randf_range(.359,.914))
		var v:=ray+Vector3(rng.randf_range(-.37,.37),rng.randf_range(1.6,4.72),rng.randf_range(-.37,.37))
		game.scatter.spawn(game.scatter.WATER,at,v*force,rng.randf_range(.193,.53),at.y-.014,rng.randf_range(.37,.927))
