extends CharacterBody3D

const Anatomy=preload("res://anatomy.gd")
enum {STAGED, CHASE, WINDUP, RECOVER, DEAD, RETREAT}

var game
var kind:=0
var state:=CHASE
var hp:=180.0
var phase:=0.0
var timer:=0.0
var wound_t:=0.0
var last_noise:=0.0
var stiff:=0.0
var target:Vector3
var last_hit:=Vector3.ZERO
var pace:=0.0
var rush:=.0
var dip:=.0
var rig
var voice=preload("res://beast_voice.gd").new()
var tilt:=0.0
var attack_count:=0
var track_index:=0
var hurt_collider:CollisionShape3D
var zones=preload("res://damage_zones.gd").new()
var progress:=0.0
var death_t:=0.0
var alert:=false
var entrance
var den
var fright
var marker:=0
var intercept=preload("res://intercept.gd").new()
var spacing=preload("res://spacing.gd").new()
var pursuit_t:=.0
var detour:=Vector2.ZERO
var previous_goal:=Vector2.ZERO
var detouring:=false
var reroutes:=0
var prowling:=false
var paw:=PhysicsShapeQueryParameters3D.new()
var hood=preload("res://hood.gd").new()
var maul=preload("res://maul.gd").new()
var collapse=preload("res://collapse.gd").new()

## New rigs are built before play. They do not participate in queries until
## deploy() puts them in the encounter.
func prepare(context,type:int,start:Vector3):
	game=context
	kind=type
	global_position=start
	hp=205 if kind==0 else 76
	collision_layer=0
	collision_mask=0
	floor_snap_length=.4
	var b:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	var size:Vector2=game.world.hunt.SIZE[kind]
	shape.height=size.y
	shape.radius=size.x
	b.disabled=true
	b.shape=shape
	b.position.y=shape.height*.5+.02
	add_child(b)
	hurt_collider=b
	var claw:=SphereShape3D.new()
	claw.radius=.227 if kind==0 else .151
	paw.shape=claw
	paw.collision_mask=1|4|8
	paw.exclude=[get_rid()]
	rotation.y=PI
	rig=Anatomy.new()
	add_child(rig)
	rig.init(self)
	for skin in rig.find_children("*","GeometryInstance3D",true,false):
		if skin.layers & 1:skin.layers|=8
	zones.build(rig)

func deploy(start:Vector3,stage:bool):
	global_position=start
	prowling=start.y>6.9
	state=STAGED if stage else CHASE
	phase=randf_range(0,TAU)
	tilt=randf_range(-1,1)
	rig.breath=phase*1.52
	collision_layer=4
	collision_mask=1|2|4|8
	hurt_collider.disabled=false
	visible=true
	rig.spittle.wake=true
	animate(.01)

func wound(hit:Dictionary,direction:Vector3):
	var amount:float=hood.deflect(hit) if kind==0 else hit.force
	var point:Vector3=hit.position
	rig.stain(hit,direction)
	collapse.impulse_at(self,point,direction,amount)
	if state==DEAD:return
	hp-=amount
	wound_t=.235
	tilt=clampf(to_local(point).x*2,-1,1)
	last_hit=direction
	if hp<=0.0:
		state=DEAD
		maul.open=false
		collision_layer=0
		hurt_collider.set_deferred("disabled",true)
		voice.emit(self,&"sink" if kind==0 else &"flounder",1.+.042*tilt)
		game.kills+=1
	elif last_noise<=0:
		voice.emit(self,&"grunt" if kind==0 else &"squall",randf_range(.94,1.12))
		last_noise=.5
		if amount>49: stiff=.12
	if entrance:entrance.struck_inside()
	if den:den.wake("wound")

func clear_attack()->bool:
	var shoulder:=position+Vector3.UP*(1.171 if kind==0 else .667)
	var centre:Vector3=game.player.position+Vector3.UP*.891
	paw.transform=Transform3D(Basis.IDENTITY,shoulder)
	paw.motion=centre-shoulder
	var space:=get_world_3d().direct_space_state
	var trace:=space.cast_motion(paw)
	return trace.size()==2 and trace[0]>=.999

func chase_direction(dt:float,dir:Vector3)->Vector3:
	if not prowling:return dir
	var here:=Vector2(position.x,position.z)
	var goal:=Vector2(game.player.position.x,game.player.position.z)
	# The shoulders of the larger animal cannot squeeze between seats.
	# Hold the service entrance instead of driving it through the coach.
	if kind==0 and goal.x<10.41:
		goal=Vector2(10.49,-9.769)
		if here.distance_squared_to(goal)<.286:
			pace=.0
			return dir
	pursuit_t-=dt
	if pursuit_t<=.0 or goal.distance_squared_to(previous_goal)>1.265 or (detouring and here.distance_squared_to(detour)<.055):
		pursuit_t=.223 if kind==0 else .17
		previous_goal=goal
		detour=game.world.hunt.corner(here,goal,kind)
		detouring=detour.distance_squared_to(goal)>.01
		if detouring:reroutes+=1
	var point:=detour if detouring else goal
	var move:=Vector3(point.x-here.x,.0,point.y-here.y)
	return move.normalized() if move.length_squared()>.0004 else dir

func tick(dt:float):
	if prowling:rig.distance_detail(position.distance_squared_to(game.player.position))
	if den and den.tick(dt):return
	if entrance:
		if entrance.active:
			last_noise=maxf(.0,last_noise-dt)
			wound_t=maxf(.0,wound_t-dt)
			stiff=maxf(.0,stiff-dt)
			if entrance.advance(dt):return
		elif entrance.fell_in:entrance.drop(dt)
	if kind==0:
		hood.tick(self,dt)
		rig.mantle.debris(game,dt)
	if fright and fright.advance(dt):return
	if state==DEAD:
		intercept.settle(self)
		death_t+=dt
		if death_t<1.81:
			collapse.advance(self,dt)
			pace=.0
			rig.move(dt)
			collapse.land(self)
			collapse.brace(self)
		return
	timer=maxf(0,timer-dt)
	stiff=maxf(0,stiff-dt)
	last_noise=maxf(0,last_noise-dt)
	wound_t=maxf(0,wound_t-dt)
	var delta:Vector3=game.player.global_position-global_position
	var gap:=Vector2(delta.x,delta.z).length()
	var hunter:bool=kind==1 and prowling
	if hunter:intercept.observe(self,dt)
	var dir:=Vector3(delta.x,0,delta.z).normalized()
	if state!=STAGED: pace=0.
	var reach:=2.417 if kind==0 else 1.941
	if state==CHASE and stiff<=0:
		if not alert:
			alert=true
			voice.emit(self,&"chase_bell" if kind==0 else &"trill",1.+.071*tilt)
		var ready:bool=intercept.can_reach(self,gap,dir) if hunter else gap<reach
		if ready and absf(delta.y)<1.9 and clear_attack():
			if -basis.z.dot(dir)>.817:
				state=WINDUP
				timer=.68 if kind==0 else .42
				maul.begin(self)
				if hunter:intercept.begin(self)
				voice.emit(self,&"swipe" if kind==0 else &"bite",1.-.039*tilt)
		else:
			pace=4.18 if kind==0 else 5.94
			var towards:=dir
			dir=chase_direction(dt,dir)
			if hunter:pace=intercept.running_speed(self,gap,towards,dir)
			dir=spacing.choose(self,dt,dir)
	elif state==WINDUP and timer<=0:
		attack_count+=1
		state=RECOVER
		timer=1.05 if kind==0 else .96
	elif state==RECOVER and timer<=0:
		state=CHASE
	var goal:=atan2(-dir.x,-dir.z)
	if state==WINDUP or (state==RECOVER and maul.open):
		if hunter and state==WINDUP:goal=intercept.face(self,goal)
		rotation.y=maul.follow(self,goal) if state==WINDUP else maul.heading
	else:
		rotation.y=lerp_angle(rotation.y,goal,minf(dt*(9.5 if kind==0 else 14),1.0))
	if state!=STAGED:
		if hunter and state==WINDUP and intercept.committed and intercept.lunge:
			dir=-basis.z
			intercept.push(self,dt,delta)
		velocity=dir*pace
		velocity.y=-.4 if is_on_floor() else -8.0
		move_and_slide()
	animate(dt)
	if maul.open:maul.tick(self)

func animate(dt:float):
	rig.move(dt)
	if state==DEAD or game.loading:return
	for i in 4:
		if rig.footing.paws[i].entered:game.spoor.contact(self,i)
