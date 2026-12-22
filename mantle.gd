extends RefCounted

## Each vane has its own rigid bind in the skinned mesh and its own copy
## of the strike response. Detached vanes inherit the world transform of
## that exact joint. Jolt then owns translation, spin and ground contact.
class Valve:
	var key:StringName
	var mesh:MeshInstance3D
	var side:float
	var layer:int
	var load:=.0
	var hp:=.0
	var tremor:=.0
	var broken:=false
	var loose:RigidBody3D
	var water:=false
	var contact:=false
	var ticks:=.0
	var release:=Transform3D.IDENTITY

var vanes:Dictionary={}
var shed:Dictionary={}
var shatters:=0
var knocks:=0
var max_open:=.0
var guarded:=0

func see(node:MeshInstance3D):
	var tag:=String(node.name)
	if not tag.begins_with("Plate"):return
	var vane:=Valve.new()
	vane.mesh=node
	vane.key=StringName(tag.replace("Plate","Valve"))
	vane.side=1. if tag[5]=="R" else -1.
	vane.layer=tag[6].to_int()
	vane.hp=41.+vane.layer*4.
	vanes[vane.key]=vane

func rotate(rig,dt:float,cycle:float,swipe:float,call:float,life:float,fall:float):
	if vanes.is_empty():return
	for key in vanes:
		var s:Valve=vanes[key]
		if s.broken:
			# The severed plate has left the skeleton, but the contracting
			# muscle still follows this joint on its return into the cheek.
			var seat:Vector3=rig.bind_points[key]-rig.bind_points.Head
			var retract:=smoothstep(.0,.136,s.ticks)
			var local:=s.release.interpolate_with(Transform3D(Basis.IDENTITY,seat),retract)
			var damp:=sin(minf(PI*2.,s.ticks*23.))*(1.-smoothstep(.0,.307,s.ticks))
			local.origin+=Vector3(-.052*s.side,.0,.074)*damp
			var current:Transform3D=rig.pose.Head*local
			rig.place(key,current.origin,current.basis)
			continue
		s.tremor=move_toward(s.tremor,.0,dt)
		var hurt:=s.tremor/.389
		var sway:=sin((1.-hurt)*10.64)*hurt*hurt
		var fatigue:=smoothstep(.0,s.hp,s.load)
		var fan:float=(.037+cycle*.023+.168*call+.096*swipe+.183*sway)*life
		fan*=1.-s.layer*.193
		max_open=maxf(max_open,fan)
		var arc:=Vector3(-.043*call+.09*fatigue+.089*sway,
			s.side*(-fan*.49-.126*fall),s.side*(fan+.112*fall+.042*fatigue))
		# With the shoulder on the floor the lower leaves of the ruff
		# fold in at their own hinges against the cheek.
		var rot:=Basis.from_euler(arc)
		if fall>.0 and rig.flank*s.side>.0:
			var ease:float=smoothstep(.259,.961,fall)
			var give:float=rig.attacker.collapse.rebound(rig.attacker.death_t-.028)
			var pressure:float=(.321+.164*s.layer)*ease+.116*give
			rot*=Basis(Vector3.BACK,-s.side*pressure)
		var guard=rig.attacker.hood
		if guard.fold>.0001:guard.clamp_plate(rig,s,rot)
		else:rig.pivot(key,&"Head",rot)

func receive(rig,hit:Dictionary,dir:Vector3):
	var s:Valve=vanes.get(hit.part)
	if not s or s.broken:return
	s.tremor=.389
	s.load+=hit.force
	guarded+=1
	if s.load>=s.hp:cut(rig,s,dir,hit.position)

func hull(s:Valve)->Shape3D:
	# Local centre of mass is close to the hinge. Rounded contact at the
	# tip and three cross-sections give both faces a stable resting pose.
	var points:=PackedVector3Array()
	var k:=float(s.layer)
	for row in [[.22,.711,-1.03,.026],[.363,.915,-1.051,.109],[.534,1.278,-.949,.197],
			[.564,1.482,-.877,.187],[.483,1.772,-.815,.149],[.312,2.067,-.659,.031]]:
		var v:float=(row[1]-.711)/1.356
		var x:float=row[0]+k*(.082+.049*sin(v*PI)-.021*v)
		var y:float=row[1]-k*(.007+.141*v)
		var z:float=row[2]+k*(.112+.049*sin(v*PI))
		for edge in [-1.,1.]:
			var trim:float=row[3]*edge
			points.append(Vector3(s.side*(x+.847*trim),y+trim*(v*1.1-.541),z+.734*trim))
		points.append(Vector3(s.side*(x+.04),y,z-.081))
	var shape:=ConvexPolygonShape3D.new()
	shape.points=points
	return shape

func cut(rig,s:Valve,dir:Vector3,at:Vector3):
	var actor=rig.attacker
	if not actor.game:return
	var game=actor.game
	var origin:Vector3=rig.bind_points[s.key]
	var tr:Transform3D=rig.global_transform*rig.pose[s.key].translated_local(-origin)
	var centre:=tr*origin
	var loose:=RigidBody3D.new()
	loose.collision_layer=32
	loose.collision_mask=1|16
	loose.mass=1.77
	loose.linear_damp=.573
	loose.angular_damp=.883
	loose.continuous_cd=true
	loose.max_contacts_reported=2
	loose.contact_monitor=true
	loose.process_mode=Node.PROCESS_MODE_PAUSABLE
	var glaze:=PhysicsMaterial.new()
	glaze.friction=.823
	glaze.bounce=.192
	loose.physics_material_override=glaze
	var shape:=CollisionShape3D.new()
	shape.shape=hull(s)
	shape.position=-origin
	loose.add_child(shape)
	game.world.add_child(loose)
	loose.global_transform=Transform3D(tr.basis,centre)
	# Carry the fracture into the debris. A later hit in a neighbouring
	# rest-space location cannot write into this piece after separation.
	for i in s.mesh.mesh.get_surface_count():
		var mat:ShaderMaterial=s.mesh.get_surface_override_material(i).duplicate()
		mat.set_shader_parameter("injuries",rig.wounds.duplicate())
		mat.set_shader_parameter("injury_count",rig.wound_count)
		s.mesh.set_surface_override_material(i,mat)
	s.mesh.skeleton=NodePath()
	s.mesh.skin=null
	s.mesh.reparent(loose,false)
	s.mesh.transform=Transform3D(Basis.IDENTITY,-origin)
	var launch:Vector3=rig.global_basis*Vector3(1.913*s.side,.914,-.586)
	loose.linear_velocity=actor.velocity.limit_length(4.)*.286+dir*1.93+launch
	loose.angular_velocity=rig.global_basis*Vector3(4.616,s.side*3.764,-s.side*5.116)
	s.release=rig.pose.Head.affine_inverse()*rig.pose[s.key]
	s.broken=true
	s.loose=loose
	shed[s.key]=true
	shatters+=1
	game.sfx.at("shellcrack1",at,-6.84,.654,9.21)

func debris(game,dt:float):
	if shed.is_empty():return
	for key in shed:
		var s:Valve=vanes[key]
		if s.ticks>3.74:continue
		s.ticks+=dt
		var body:=s.loose
		var pos:=body.global_position
		if pos.y<1.38 and pos.z< -12. and pos.x<22. and not s.water:
			s.water=true
			var pool:=Vector3(pos.x,.789,pos.z)
			game.world.water.ripple(pool,.318)
			game.scatter.splash(pool,18,.889)
		if not s.contact and body.get_contact_count()>0:
			s.contact=true
			game.sfx.at("shellcrack0",pos,-13.6,.712,4.87)
			knocks+=1
