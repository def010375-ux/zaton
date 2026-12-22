extends RefCounted

## Diffuse pressure over the district, plus sounds anchored to two kinds of
## moving objects. Keep the suspense of the first attack free of street noise.
var rng:=RandomNumberGenerator.new()
var shelter:=.0
var strength:=.0
var interval:=.41
var timer:=.23
var old_wire:=-1
var old_leaf:=-1
var leaf_no:=0
var wire_no:=0
var swing:=0
var hinge:=Vector3.ZERO
var leaf_at:=Vector3.ZERO
var hinge_angle:=.0
var speed:=.0
var selected
var origin_leaf

func _init():
	rng.seed=4019856

func tick(sfx,outside:float):
	var game=sfx.get_parent()
	if not game or game.loading or not game.player or game.mode!=game.PLAY:return
	if outside<.0001:
		shelter=.0
		strength=.0
		return
	var w=game.world
	var p:Vector3=game.player.global_position
	var dt:float=game.get_physics_process_delta_time()
	var block:float=w.skylight.shelter(p)
	var inland:=smoothstep(-133.,-123.,p.z)
	shelter=lerpf(shelter,block,1.-exp(-dt*5.31))
	# Only a hint of air under a roof. Leave space for the wash at the pier.
	strength=outside*(1.-shelter*.753)*(.677+.323*inland)
	var lengthwise:float=game.elapsed
	var swell:=.913+.096*sin(lengthwise*.631)+.076*sin(lengthwise*1.193)
	sfx.wind.volume_db=linear_to_db(maxf(.00012,.16*strength*swell))
	if outside<.328 or inland<=.223:return
	interval-=dt
	timer-=dt
	if strength<.53:return
	if interval<.0:wires(sfx,w,p,lengthwise,dt)
	if timer<.0 and w.sward.active:foliage(sfx,w,p)
	if is_instance_valid(selected) and timer>1.91:
		if origin_leaf and selected.global_position.distance_squared_to(origin_leaf.location)<.138:
			selected.global_position=origin_leaf.location
		else:origin_leaf=null

func wires(sfx,w,p:Vector3,time:float,dt:float):
	for row in w.overhead.drops:
		var hanger:Node3D=row[0]
		var at:=hanger.global_position
		if p.distance_squared_to(at)>199.:continue
		# A dry ring rubs against the link at the reversal of its swing.
		var freq:=sqrt(9.81/float(row[1]))*.966
		var now:=time*freq-float(row[2])
		if floori(now/PI)==floori((now-dt*freq)/PI):continue
		swing+=1
		if rng.randf()>.784:continue
		interval=rng.randf_range(5.41,12.27)
		var n:=rng.randi_range(0,3)
		if old_wire==n:n=(n+1+rng.randi_range(0,2))%4
		old_wire=n
		hinge=at
		hinge_angle=now
		wire_no+=1
		sfx.at("hawser"+str(n),at,rng.randf_range(-15.437,-12.616),rng.randf_range(.814,1.012),6.74)
		return

func foliage(sfx,w,p:Vector3):
	# A single rustle follows a passing cluster. Skip isolated falling leaves
	# far above the ground. Their motion is nearly silent.
	var close:=82.43
	var where:=Vector3.ZERO
	var drift:=.0
	var chosen=null
	for pair in w.sward.leaves.airborne:
		if p.distance_squared_to(pair[0])>179.:continue
		var fly=pair[1]
		if fly.gust<.932:continue
		for a in fly.seeds:
			if a.resting or a.location.y>9.44 or -a.velocity.x<.776:continue
			var d:float=p.distance_squared_to(a.location)
			if d<close:
				where=a.location
				chosen=a
				drift=-a.velocity.x
				close=d
	if where==Vector3.ZERO:return
	timer=rng.randf_range(2.818,6.237)
	origin_leaf=chosen
	speed=drift
	var n:=rng.randi_range(0,4)
	if old_leaf==n:n=(n+1+rng.randi_range(0,3))%5
	old_leaf=n
	leaf_at=where
	leaf_no+=1
	selected=sfx.at("leafbuzz"+str(n),where,rng.randf_range(-21.41,-18.281),rng.randf_range(.792,1.023),3.12)
