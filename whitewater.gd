extends RefCounted
## Transient sheets of displaced water. The emitter is fixed at the actual
## print until the last ligament falls back into the pool. Reusing the
## same surface for each landing costs one instanced draw.
const Crown=preload("res://shaders/whitewater.gdshader")
const Fields=preload("res://materials/fields.png")
const CAPACITY:=14
const SIDES:=152
const ROWS:=10
const BEADS:=396
const LAST:=.903
var rng:=RandomNumberGenerator.new()
var mesh:=MultiMesh.new()
var pending:=[]
var total:=0
var peak:=0
var active:=false
var last:=Vector3.ZERO
var layer:MultiMeshInstance3D
var mat:=ShaderMaterial.new()

class Impact:
	var transform:=Transform3D.IDENTITY
	var t:=.0
	var impulse:=.0
	var radius:=.0
	var phase:=.0

func make_mesh()->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	var xy:=PackedVector3Array()
	var tex:=PackedVector2Array()
	var tris:=PackedInt32Array()
	for i in SIDES+1:
		var u:=float(i)/SIDES
		for j in ROWS+1:
			var v:=float(j)/ROWS
			var index:=xy.size()
			xy.append(Vector3(cos(u*TAU),v,sin(u*TAU)))
			tex.append(Vector2(u,v))
			if i>0 and j>0:
				var p:=index-ROWS-1
				tris.append_array(PackedInt32Array([p-1,p,index,index,index-1,p-1]))
	for j in BEADS:
		var a0:=float(j)/BEADS
		var b0:=2.+fposmod(float(j)*.61803398875,1.)
		var corner:=xy.size()
		for q in [Vector3(-1.,1.,.0),Vector3(-1.,-1.,.0),Vector3(1.,-1.,.0),Vector3(1.,1.,.0)]:
			xy.append(q)
			tex.append(Vector2(a0,b0))
		tris.append_array(PackedInt32Array([corner,corner+1,corner+2,corner,corner+2,corner+3]))
	a[Mesh.ARRAY_VERTEX]=xy
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_INDEX]=tris
	var water:=ArrayMesh.new()
	water.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return water

func prepare(parent:Node3D):
	rng.seed=562177
	mat.shader=Crown
	mat.set_shader_parameter("fields",Fields)
	mat.render_priority=3
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=make_mesh()
	mesh.instance_count=CAPACITY
	mesh.visible_instance_count=0
	mesh.custom_aabb=AABB(Vector3(-5.41,-.04,-46.17),Vector3(29.37,4.35,65.41))
	layer=MultiMeshInstance3D.new()
	layer.name="Всплески на мелководье"
	layer.multimesh=mesh
	layer.material_override=mat
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.layers=1|32
	parent.add_child(layer)

func preview(enabled:bool):
	if enabled:
		mesh.set_instance_transform(0,Transform3D(Basis.IDENTITY,Vector3(17.026,.766,-14.761)))
		mesh.set_instance_custom_data(0,Color(.165,.99,.202,3.47))
	mesh.visible_instance_count=1 if enabled else 0

func launch(point:Vector3,direction:Vector3,impulse:float,radius:float):
	if pending.size()==CAPACITY:pending.pop_front()
	var fleck:=Impact.new()
	fleck.transform=Transform3D(Basis.looking_at(direction,Vector3.UP),point)
	fleck.impulse=clampf(impulse,.29,1.271)
	fleck.radius=radius
	fleck.phase=rng.randf()*TAU
	pending.append(fleck)
	peak=maxi(peak,pending.size())
	total+=1
	last=point
	active=true

func paw(c,point:Vector3,front:bool,pressure:float):
	var out:=Vector3.RIGHT*signf(point.x-18.)
	var contact:=point
	var edge:=absf(point.x-18.)
	contact.x=18.+out.x*maxf(.886,edge)
	contact.y=.765
	var toward:Vector3=-c.basis.z
	var drive:Vector3=c.rig.footing.drive
	toward=toward.lerp(drive.normalized(),.611) if drive.length_squared()>.072 else toward
	var drift:Vector3=(toward*.757+out*.974).normalized()
	var weight:float=pressure*(1. if c.kind==0 else .798)*(.701+.299*smoothstep(.647,.978,edge))
	var radius:=.246 if c.kind==0 else .131
	launch(contact,drift,weight,radius*(1. if front else .73))

func tick(dt:float):
	if not active:return
	var n:=0
	for i in range(pending.size()-1,-1,-1):
		var a:Impact=pending[i]
		a.t+=dt
		if a.t>LAST or (a.radius>.072 and a.t>.103+.769*a.impulse):
			pending.remove_at(i)
			continue
		mesh.set_instance_transform(n,a.transform)
		mesh.set_instance_custom_data(n,Color(a.t,a.impulse,a.radius,a.phase))
		n+=1
	if mesh.visible_instance_count!=n:mesh.visible_instance_count=n
	active=n>0
