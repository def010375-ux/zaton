extends StaticBody3D
## A panel pivots about the seam authored with the steel pressing. It is
## joined to one rigid collision mesh. A bullet frees a raised prop.
var scene
var axis:=Vector3.UP
var opening:=.0
var angle:=.0
var speed:=.0
var side:=1.
var load_bearing:=false
var released:=false
var at_rest:=true
var housekeeper:StaticBody3D
var last_stamp:=-50.
var impacts:=0
var clanks:=0
var settle_at:=.0
var strut:Node3D
var metal:MeshInstance3D
var marker:Vector3
var initial_phase:=.0
var movement_time:=.0

func install(game,geometry:Mesh,shape:Shape3D,pivot:Vector3,rail:Vector3,wide:float,sign1:float,heavy:bool):
	scene=game
	position=pivot
	axis=rail
	angle=wide
	opening=wide
	side=sign1
	load_bearing=heavy
	collision_layer=16
	collision_mask=0
	metal=MeshInstance3D.new()
	metal.mesh=geometry
	add_child(metal)
	var collision:=CollisionShape3D.new()
	collision.shape=shape
	add_child(collision)
	basis=Basis(axis,angle*side)
	marker=Vector3(.0,.0,-.974*side) if load_bearing else Vector3(.0,.31,.881)
	set_physics_process(false)

func walking_panel():
	housekeeper=StaticBody3D.new()
	housekeeper.collision_layer=8
	housekeeper.collision_mask=0
	var body:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(.096,.851,.903)
	body.shape=shape
	body.position=Vector3(.0,.361,.47)
	housekeeper.add_child(body)
	add_child(housekeeper)

func strike(where:Vector3,normal:Vector3,_direction:Vector3,gun:int,seconds:float):
	if seconds-last_stamp<.157:return
	last_stamp=seconds
	impacts+=1
	scene.scatter.sparks(where,normal,19 if gun==1 else 12,false)
	scene.sfx.at("tincan"+str(randi()%3),where,-7.2,randf_range(.879,1.149),3.7)
	var impulse:float=[.73,1.392,.571][gun]
	if load_bearing:
		if angle>.14 and not released:
			released=true
			if strut:strut.visible=false
			speed=-.363*impulse
		else:
			speed=.398*impulse
	else:
		if opening>.035:
			scene.sfx.at("carhinge",to_global(marker),-12.547,randf_range(.778,.984),3.61)
		var arm:float=clampf(to_local(where).z,.173,.903)
		var orientation:float=normal.dot(global_basis.x*side)
		speed=arm*impulse*(1.843 if orientation<-.01 else -1.631)
	at_rest=false
	movement_time=.0
	set_physics_process(true)

func _physics_process(dt:float):
	if at_rest or scene.mode!=scene.PLAY:return
	movement_time+=dt
	var initial:=angle
	if load_bearing:
		speed-=cos(angle)*dt*11.116
	else:
		speed+=(opening*.743-angle)*dt*7.62
		speed*=exp(-dt*2.347)
	var next:=angle+speed*dt
	if next<.0:
		if speed<-.48:
			clanks+=1
			scene.sfx.at("bonnet",to_global(marker),-6.64 if load_bearing else -10.,1.04 if load_bearing else 1.261,3.8)
		if absf(speed)<.338:speed=.0
		else:speed*=-.212
		next=.0
	elif next>1.187:
		next=1.187
		speed*=-.371
	angle=next
	basis=Basis(axis,angle*side)
	if (absf(speed)<.013 and absf(angle-initial)<.00012) or movement_time>4.5:
		if load_bearing:
			angle=.0
			basis=Basis(axis,.0)
		speed=.0
		at_rest=true
		set_physics_process(false)
