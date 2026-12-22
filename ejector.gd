extends Node3D

## A small, bounded pool. Each moving hull sweeps its path once per physics
## tick. Support points include standing water even where the shallow layer
## is visual only. Settled cases no longer need a ray query.
const Spent=preload("res://art/spent.glb")
const PORT:=[Vector3(.038,.054,-.082),Vector3(.054,.009,-.126),Vector3(.061,.007,-.131)]
const RADIUS:=[.0091,.0182,.0098]
const HALF:=[.0161,.05,.0291]
const SCALE:=[.646,.691,.613]
const KEYS:=["Short","Red","Long"]
const MAX_COUNT:=42
var game
var p
var rng=RandomNumberGenerator.new()
var clock:=.0
var active:=[]
var layers:Array[MultiMesh]=[]
var fired:=[false,false,false]
var counts:=[0,0,0]
var requests:=0
var emitted:=0
var taps:=0
var wet:=0
var dry:=0
var grounded:=0
var first_contact:=0
var last_launch:=Vector3.ZERO
var last_launch_tick:=.0
var water_point:=Vector3.ZERO
var deferrals:=0
var casts:=0
var query:=PhysicsRayQueryParameters3D.new()

class Hull:
	var birth:float
	var kind:int
	var point:Vector3
	var first:Vector3
	var motion:Vector3
	var roll:Vector3
	var rotation:Basis
	var flat:Basis
	var speed:float
	var scale:=.245
	var taps:=0
	var at_rest:=false
	var flooded:=false
	var air:=.0
	var stamp:=.0
	var id:=0

func setup(person,materials):
	game=person.game
	p=person
	rng.seed=605194
	query.collision_mask=1|16
	var group=materials.instance(Spent,self)
	for k in KEYS:
		var template:MeshInstance3D=group.find_child(k,true,false)
		var data:ArrayMesh=template.mesh.duplicate()
		for j in data.get_surface_count():
			data.surface_set_material(j,template.get_active_material(j))
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=data
		batch.instance_count=MAX_COUNT
		batch.visible_instance_count=0
		batch.custom_aabb=AABB(Vector3(-28.,-8.,-217.),Vector3(144.,58.,267.))
		var draw:=MultiMeshInstance3D.new()
		draw.multimesh=batch
		draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		draw.layers=1
		add_child(draw)
		layers.append(batch)
	group.free()

func warm_up(place:Vector3,on:bool):
	for i in layers.size():
		if on:
			layers[i].set_instance_transform(0,Transform3D(Basis.IDENTITY,place+Vector3((i-1)*.233,.0,.0)))
		layers[i].visible_instance_count=1 if on else 0

func taken_out(i:int):
	# A hurried switch can leave a case behind the closed action.
	if i!=1 or not fired[1]:return
	p.shot_time=maxf(p.shot_time,.602)
	p.pump_time=.149
	p.equip_time=maxf(.391,p.equip_time)
	deferrals+=1

func signal_shot(i:int):
	fired[i]=true
	requests+=1

func eject(i:int,slot:Node3D,travel:float):
	var a:=Hull.new()
	if active.size()>=MAX_COUNT:active.pop_front()
	var axis:Basis=slot.global_basis.orthonormalized()
	var port:Vector3=PORT[i]+Vector3.BACK*travel
	a.kind=i
	a.birth=clock
	a.id=emitted
	a.point=slot.to_global(port)+axis.x*.0037
	a.first=a.point
	var lateral:=rng.randf_range(1.11,1.681)
	var velocity:=Vector3(lateral,rng.randf_range(1.127,1.837),rng.randf_range(-.683,.037))
	if i==1:velocity*=Vector3(.893,1.083,.873)
	a.motion=axis*velocity+p.velocity*.393
	a.rotation=axis*Basis.from_euler(Vector3(rng.randf_range(.017,.521),rng.randf_range(-.41,.481),.0))
	a.roll=(axis*Vector3(rng.randf_range(-1.,1.),rng.randf_range(.437,1.21),rng.randf_range(-.482,.421))).normalized()
	a.speed=rng.randf_range(18.47,44.171)*(.744 if i==1 else 1.)
	active.append(a)
	emitted+=1
	counts[i]+=1
	last_launch=a.point
	last_launch_tick=clock

func surface_at(point:Vector3)->float:
	var w=game.world
	if point.z<17.01 and point.z> -16.93 and absf(point.x)<3.35:return w.water.TRACK
	if point.z< -13.46 and point.z> -43.68 and absf(point.x-18.)<3.614:return w.water.GALLERY
	if point.z< -132.51:return w.water.RIVER
	return -40.

func splash(a:Hull,where:Vector3):
	a.flooded=true
	a.stamp=clock
	a.point=where
	a.motion*=.114
	a.motion.y=-.248
	water_point=where
	wet+=1
	game.world.water.ripple(where,.049)
	game.scatter.splash(where+Vector3.UP*.009,5,.293)
	game.sfx.at("case_pool"+str(a.kind),where,-18.54,rng.randf_range(.93,1.14),2.87)

func settle(a:Hull,at:Vector3,n:Vector3):
	a.at_rest=true
	a.stamp=clock
	a.point=at+n*(RADIUS[a.kind]*SCALE[a.kind]+.0014)
	a.motion=Vector3.ZERO
	var z:=a.rotation.z.slide(n)
	if z.length_squared()<.0001:z=n.cross(Vector3.RIGHT if absf(n.x)<.85 else Vector3.UP)
	z=z.normalized()
	a.flat=Basis(n.cross(z).normalized(),n,z)*Basis(Vector3.BACK,rng.randf_range(-2.87,2.883))
	grounded+=1

func bounce(a:Hull,hit:Dictionary):
	var at:Vector3=hit.position
	var n:Vector3=hit.normal
	if n.length_squared()<.89:
		a.flooded=true
		a.stamp=clock-.5
		return
	if a.taps==0:first_contact+=1
	var w=game.world
	if hit.collider==w.water.channel:
		splash(a,at)
		return
	if hit.collider==w.street.bulk and n.y>.814 and w.street.pool(at):
		at.y=w.street.LEVEL+w.street.reservoir
		splash(a,at)
		return
	var speed:=maxf(.0,-a.motion.dot(n))
	var loud:=a.taps<3 and speed>.58
	a.taps+=1
	taps+=1
	if a.taps==1:dry+=1
	if loud:
		var level:=lerpf(-33.,-15.6,smoothstep(.15,4.7,speed))-2.3*(a.taps-1)
		game.sfx.at("case_fall"+str(a.kind),at,level,rng.randf_range(.87,1.173),2.79)
	var friction:=rng.randf_range(.442,.761)
	var return_speed:=speed*rng.randf_range(.284,.476)*(.746 if a.kind==1 else 1.)
	var tangent:=a.motion.slide(n)*friction
	tangent+=n.cross(a.roll)*rng.randf_range(.064,.322)
	a.motion=tangent+n*return_speed
	if n.y>.577 and (a.taps>=4 or a.motion.length()<.564):
		settle(a,at,n)
		return
	a.point=at+n*(RADIUS[a.kind]*a.scale+.001)
	a.roll=(a.roll+n.cross(a.motion)*.326).normalized()
	a.speed*=.683


func flight(a:Hull,dt:float):
	a.air+=dt
	a.motion.y-=9.81*dt
	a.rotation=a.rotation.rotated(a.roll,a.speed*dt).orthonormalized()
	a.speed*=exp(-dt*.497)
	a.scale=lerpf(.245,SCALE[a.kind],smoothstep(.021,.161,a.air))
	var end:=a.point+a.motion*dt
	var radius:float=a.scale*(RADIUS[a.kind]+absf(a.rotation.z.dot(a.motion.normalized()))*(HALF[a.kind]-RADIUS[a.kind])*.531)
	query.from=a.point
	query.to=end+a.motion.normalized()*radius
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	casts+=1
	var to:Vector3=hit.position if hit else end
	var water:=surface_at(to)
	if a.point.y>=water and to.y<water and water> -10.:
		var ratio:float=clampf(inverse_lerp(a.point.y,to.y,water),.0,1.)
		if a.taps==0:first_contact+=1
		splash(a,a.point.lerp(to,ratio))
	elif hit:
		bounce(a,hit)
	else:a.point=end

func tick(dt:float,slot:Node3D,action:Node3D,push:float):
	clock+=dt
	var i:int=p.weapon
	if fired[i] and (i!=1 or push>.817):
		fired[i]=false
		eject(i,slot,action.position.z)
	if active.is_empty():return
	var n:=[0,0,0]
	for k in range(active.size()-1,-1,-1):
		var a:Hull=active[k]
		var live:=clock-a.birth
		var since:=clock-a.stamp
		if live>35. or (a.flooded and since>.211) or a.point.y< -4. or a.taps>9:
			active.remove_at(k)
			continue
		if a.flooded:
			a.point+=a.motion*dt
			a.scale*=exp(-dt*11.)
		elif a.at_rest:
			if since<.237:a.rotation=a.rotation.slerp(a.flat,1.-exp(-dt*28.726))
			else:a.rotation=a.flat
		elif live>.00001:
			flight(a,dt)
		var size:=a.scale*(1.-smoothstep(33.48,35.,live))
		layers[a.kind].set_instance_transform(n[a.kind],Transform3D(a.rotation.scaled(Vector3.ONE*maxf(.00001,size)),a.point))
		n[a.kind]+=1
	for j in 3:
		if layers[j].visible_instance_count!=n[j]:layers[j].visible_instance_count=n[j]
