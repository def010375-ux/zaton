extends RefCounted

# A moving hand and its paper shadow share one angle, local to the case.
const Paper=preload("res://shaders/manometer.gdshader")
const Crystal=preload("res://shaders/crystal.gdshader")
const Dial=preload("res://graphics/lifeline.png")
const Rain=preload("res://materials/beads.png")
const Wear=preload("res://materials/patina.png")
const Fields=preload("res://materials/fields.png")
const RADIUS=.0324
const STEPS=64
const RINGS=12
var pointer:Node3D
var normal:Vector3
var face:MeshInstance3D
var glass:MeshInstance3D
var paper:=ShaderMaterial.new()
var angle:float
var socket:Node3D
var spring:Node3D
var check_at:Vector3

func _init(needle:Node3D):
	pointer=needle
	normal=pointer.position.normalized()
	var u:Vector3=(Vector3.RIGHT-normal*normal.x).normalized()
	var axes:=Basis(u,normal.cross(u),normal)
	paper.shader=Paper
	paper.set_shader_parameter("face",Dial)
	var disc:=QuadMesh.new()
	disc.size=Vector2.ONE*RADIUS*2.
	face=fasten("Шкала",axes,disc,paper,.01206)
	var lens:=ShaderMaterial.new()
	lens.shader=Crystal
	lens.set_shader_parameter("rain",Rain)
	lens.set_shader_parameter("scratches",Wear)
	lens.set_shader_parameter("fields",Fields)
	glass=fasten("Стекло",axes,cap(),lens,.01766)
	point_to(100.)

func fasten(label:String,axes:Basis,shape:Mesh,finish:Material,distance:float)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name=label
	piece.transform=Transform3D(axes,normal*distance)
	piece.mesh=shape
	piece.material_override=finish
	piece.layers=4
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.ignore_occlusion_culling=true
	pointer.get_parent().add_child(piece)
	return piece

func inlet(gear,along:Vector3):
	var shell:=pointer.get_parent()
	socket=gear.instance(preload("res://art/shunt.glb"),shell)
	spring=socket.find_child("Check",true,false)
	check_at=spring.position
	var rise:=normal.cross(-along).normalized()
	var n:=(normal*.623+rise*.722-.191*along).normalized()
	var back:=(-along).cross(n).normalized()
	socket.basis=Basis(n.cross(back),n,back)
	socket.position=-along*.0616+normal*.00913+rise*.013

func push(distance:float):
	spring.position=check_at-Vector3.UP*clampf(distance,.0,.00874)

func point_to(hp:float):
	angle=lerpf(1.27*PI,-.27*PI,clampf(hp*.01,.0,1.))
	pointer.quaternion=Quaternion(normal,angle)
	paper.set_shader_parameter("direction",Vector2.from_angle(angle))

func cap()->ArrayMesh:
	var verts:=PackedVector3Array([Vector3(0,0,.00371)])
	var normals:=PackedVector3Array([Vector3.BACK])
	var uv:=PackedVector2Array([Vector2(.5,.5)])
	var triangles:=PackedInt32Array()
	for i in RINGS:
		var r:float=float(i+1)/RINGS
		for j in STEPS:
			var q:=Vector2.from_angle(j*TAU/STEPS)*r
			verts.append(Vector3(q.x*RADIUS,q.y*RADIUS,.00371*(1.-r*r)))
			normals.append(Vector3(q.x*.229,q.y*.229,1.).normalized())
			uv.append(Vector2(q.x,-q.y)*.5+Vector2(.5,.5))
			var a:=1+i*STEPS+j
			var b:=1+i*STEPS+(j+1)%STEPS
			if i==0:triangles.append_array([0,b,a])
			else:triangles.append_array([a-STEPS,b,a,a-STEPS,b-STEPS,b])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=triangles
	var shape:=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return shape
