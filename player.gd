extends CharacterBody3D

const Arms=preload("res://arms.gd")
const CAPACITY=[10,5,27]
const RATE=[0.21,0.84,0.096]
const RELOAD=[1.24,2.01,1.66]
const SOUND=["pistol","shotgun","rifle"]
const RECOIL=[0.039,0.083,0.022]
const DAMAGE=[38.0,16.0,24.0]
const PELLETS=[1,11,1]
var NAMES=[MetroText.t("ЛОЦМАН","PILOT"),MetroText.t("БУРУН","BREAKER"),MetroText.t("БОЦМАН","BOSUN")]
const SENSITIVITY=0.00225

var game
var shove=preload("res://shove.gd").new()
var eye=preload("res://eyeline.gd").new()
var figure=preload("res://keeper.gd").new()
var boots=preload("res://boots.gd").new()
var gait=preload("res://stride_load.gd").new()
var vitals=preload("res://vitals.gd").new()
var stagger=preload("res://stagger.gd").new()
var head:Node3D
var cam:Camera3D
var torch:SpotLight3D
var arms
var keys:={}
var primary:=false
var press:=false
var use_pressed:=false
var rifle_burst:=0
var hp:=100.0
var weapon:=0
var ammo:=[10,5,27]
var reserve:=[40,25,108]
var magazines=preload("res://magazine.gd").new()
var loader=preload("res://bandolier.gd").new()
var reload_time:=0.0
var shot_time:=0.0
var pump_time:=0.0
var equip_time:=0.0
var pitch:=-0.02
var kick:=0.0
var shake:=0.0
var yaw_kick:=0.0
var walk:=0.0
var sway:=Vector2.ZERO
var motion:=0.0
var look:=Vector2.ZERO
var wound:=0.0
var hurt_cooldown:=0.0
var last_step:=0
var total_shots:=0
var hits:=0
var dry:=false
var headshots:=0
var sprint:=false
var aim:=false
var zoom:=0.0
var safe_time:=.0
var at_rest:=.0
var glance_fov:=71.
var speed_scale:=1.0

func setup(owner_game):
	game=owner_game
	name="Смотритель"
	position=Vector3(0,0.08,10)
	floor_snap_length=.45
	floor_max_angle=deg_to_rad(50)
	# A shallow diagonal against a support should still carry us sideways.
	# Hold still only when the input is almost perpendicular to the wall.
	wall_min_slide_angle=.078
	collision_layer=2
	collision_mask=1|4|8|128
	var cs:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	shape.height=1.81
	shape.radius=.32
	cs.shape=shape
	cs.position.y=.915
	add_child(cs)
	head=Node3D.new()
	head.position.y=1.63
	add_child(head)
	cam=Camera3D.new()
	cam.current=true
	cam.cull_mask=7
	cam.fov=71
	cam.near=.023
	cam.far=760
	head.add_child(cam)
	torch=SpotLight3D.new()
	torch.light_color=Color("f9f2d8")
	torch.spot_angle=28.5
	torch.spot_angle_attenuation=2.2
	torch.light_energy=10.4
	torch.spot_range=34.0
	torch.spot_attenuation=0.55
	torch.shadow_enabled=true
	torch.light_volumetric_fog_energy=.104
	torch.position=Vector3(-.14,-.12,-.06)
	torch.visible=false
	cam.add_child(torch)
	arms=Arms.new()
	cam.add_child(arms)
	arms.setup(self)
	add_child(eye)
	eye.setup(self)
	figure.setup(self)

func clean_input():
	eye.cut()
	if hp<=.0 or game.boarding.active or game.mode in [game.DEATH,game.END]:figure.retire()
	keys.clear()
	arms.view.requested=false
	shove.requested=false
	loader.requested=false
	press=false
	primary=false
	aim=false
	rifle_burst=0
	use_pressed=false
	look=Vector2.ZERO

## Sample continuous controls after resuming. Never synthesize a press,
## a trigger, a reload or an interaction from a held menu button.
func resume_motion():
	if game.boarding.active:return
	for code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SHIFT,KEY_TAB,KEY_G]:
		if (game.qa.down.get(code,false) if game.is_qa else Input.is_physical_key_pressed(code)):
			keys[code]=true
	if not (arms.letter.active or arms.promise.active or arms.fare.active or arms.medicine.active):
		aim=game.qa.sight_held if game.is_qa else Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)

func input(e:InputEvent):
	if e is InputEventMouseMotion:
		look+=e.screen_relative
	elif e is InputEventKey:
		if e.echo: return
		var code=e.physical_keycode if e.physical_keycode!=0 else e.keycode
		keys[code]=e.pressed
		if not e.pressed: return
		if arms.medicine.active:
			if code in [KEY_1,KEY_2,KEY_3]:arms.medicine.pending=code-KEY_1
			if code!=KEY_F:return
		if arms.promise.active and code in [KEY_1,KEY_2,KEY_3,KEY_R]:
			arms.promise.close()
			return
		if arms.fare.active and code in [KEY_1,KEY_2,KEY_3,KEY_R]:
			arms.fare.close()
			return
		if arms.letter.active and code in [KEY_1,KEY_2,KEY_3,KEY_R]:
			arms.letter.close()
			return
		match code:
			KEY_1,KEY_2,KEY_3: select_weapon(code-KEY_1)
			KEY_R: reload()
			KEY_V: shove.want(self)
			KEY_G: arms.view.want(self)
			KEY_F: # Flashlight / Фонарь
				torch.visible=not torch.visible
				game.sfx.play("click",-16.0,1.5 if torch.visible else 1.15)
			KEY_E:
				if not shove.moving:use_pressed=true
	elif e is InputEventMouseButton:
		if arms.medicine.active:return
		if arms.promise.active and e.pressed:
			arms.promise.close()
			return
		if arms.fare.active and e.pressed:
			arms.fare.close()
			return
		if arms.letter.active and e.pressed:
			arms.letter.close()
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			primary=e.pressed
			if primary: press=true
			else: dry=false
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			aim=e.pressed
		elif e.button_index==MOUSE_BUTTON_MIDDLE and e.pressed:shove.want(self)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			select_weapon(posmod(weapon+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),3))

func select_weapon(slot:int):
	if shove.moving:
		shove.waiting=slot
		return
	if slot==weapon: return
	game.sfx.interrupt()
	loader.cancel()
	magazines.cancel()
	weapon=slot
	equip_time=.29
	reload_time=0
	rifle_burst=0
	pump_time=0
	shot_time=minf(shot_time,.18)
	game.sfx.play("switch",-13.5,.9+.08*slot)
	arms.show_weapon(weapon)
	if weapon==1:loader.bring_back(self)
	else:magazines.bring_back(self)

func reload_fraction()->float:
	return loader.portion() if weapon==1 else magazines.fraction()

func reload():
	if shove.moving:return
	if ammo[weapon]>=CAPACITY[weapon] or reserve[weapon]<=0 or reload_time>0.0: return
	if weapon==1:
		loader.start(self)
		return
	rifle_burst=0
	pump_time=0.0
	magazines.start(self)

func take_damage(amount:float,source:Vector3,arc=null):
	if hurt_cooldown>0.0 or hp<=0.0 or game.boarding.active: return
	hp=maxf(0.0,hp-amount)
	hurt_cooldown=.52
	wound=.86
	stagger.strike(self,amount,source,arc)
	vitals.struck(self)
	if hp<=0.0: game.die()

func tick(dt:float):
	if hp<=0: return
	shove.step(self,dt)
	var moving_mouse:=look.length_squared()>4.
	eye.manual=not look.is_zero_approx()
	if game.stage==game.RESCUE:game.world.dispenser.glance(self,game.stage_t)
	var sensitivity:float=SENSITIVITY*game.sensitivity*(1.0-.33*zoom)
	rotation.y-=look.x*sensitivity
	pitch=clampf(pitch-look.y*sensitivity,-1.47,1.47)
	sway=sway.lerp(look.limit_length(64.0)*.00057,minf(1,dt*12.0))
	look=Vector2.ZERO
	var input_dir:=Vector2(float(keys.get(KEY_D,false))-float(keys.get(KEY_A,false)),float(keys.get(KEY_S,false))-float(keys.get(KEY_W,false))).normalized()
	var wish:=basis*Vector3(input_dir.x,0,input_dir.y)
	sprint=keys.get(KEY_SHIFT,false) and input_dir.y<0 and not aim and not primary and shot_time<=0 and not shove.moving
	if torch.visible:
		var ray=PhysicsRayQueryParameters3D.create(cam.global_position,cam.global_position-cam.global_basis.z*6.92,1)
		var aim_at=get_world_3d().direct_space_state.intersect_ray(ray)
		var dist:=cam.global_position.distance_to(aim_at.position) if aim_at else 7.
		var brightness:=lerpf(1.3,10.4,smoothstep(.35,5.25,dist))
		torch.light_energy=lerpf(torch.light_energy,brightness,1.-exp(-dt*13.4))
	zoom=move_toward(zoom,1.0 if aim and reload_time<=0 and not shove.moving else 0.0,dt*6.8)
	if game.stage==game.RESCUE:
		hold_fire(dt,input_dir,moving_mouse)
	cam.fov=lerpf(glance_fov,53.,zoom)
	var speed:=lerpf(5.8 if sprint else 3.75,2.3,zoom)*speed_scale
	var planar:=Vector3(velocity.x,0,velocity.z)
	var along:=planar.normalized().dot(wish)
	var accel:=lerpf(62.,33.,smoothstep(.42,.951,along)) if is_on_floor() else 17.4
	if input_dir.is_zero_approx(): accel=68. if is_on_floor() else 11.
	var horiz:=planar.move_toward(wish*speed,dt*accel)
	velocity.x=horiz.x
	velocity.z=horiz.z
	velocity.y=-.3 if is_on_floor() else velocity.y-16.0*dt
	preload("res://maul.gd").separate(self,dt)
	var origin:=position
	move_and_slide()
	var travelled:=Vector2(position.x-origin.x,position.z-origin.z).length()
	gait.sample(self,dt,position-origin)
	motion=lerpf(motion,clampf(travelled/dt/4,0,1.45),minf(dt*10.0,1.0))
	var planted:=false
	if is_on_floor():
		walk+=travelled*gait.cadence()
		if floori(walk/PI)!=last_step:
			last_step=floori(walk/PI)
			gait.plant(self)
			planted=true
	vitals.tick(self,dt)
	stagger.tick(dt)
	shake=move_toward(shake,0,dt*.22)
	wound=move_toward(wound,0,dt*.82)
	hurt_cooldown=maxf(0,hurt_cooldown-dt)
	shot_time=maxf(0,shot_time-dt)
	equip_time=maxf(0,equip_time-dt)
	yaw_kick*=exp(-dt*12)
	kick*=exp(-dt*9.5)
	var bob:float=game.panel.sway
	head.position=Vector3.UP*(1.63+sin(walk*2)*.025*motion*bob)+stagger.lean
	head.rotation.x=pitch+kick+shake*cos(game.elapsed*27)+stagger.angle.x
	cam.rotation.y=yaw_kick+arms.action.yaw+stagger.angle.y
	if game.stage==game.RESCUE:game.world.dispenser.lean(self,game.stage_t)
	arms.medicine.lean(dt)
	cam.rotation.z=arms.action.roll+(-input_dir.x*motion*.013+sin(walk)*motion*.004)*bob+shake*sin(game.elapsed*31)+stagger.angle.z
	shove.view(self)
	if pump_time>0.0:
		pump_time-=dt
		if pump_time<=0.0: game.sfx.play("pump",-9.5)
	if weapon==1 and loader.active:
		if loader.advance(self,dt):fire()
	elif magazines.active:
		magazines.update(self,dt)
	elif equip_time<=0.0 and shot_time<=0.0 and not game.busy and not shove.moving:
		if weapon==2 and (primary or press) and rifle_burst==0:
			rifle_burst=3
		if press or rifle_burst>0:
			if ammo[weapon]>0: fire()
			else:
				if not dry: game.sfx.play("click",-10.0)
				dry=true
				rifle_burst=0
				reload()
	press=false
	arms.tick(dt)
	figure.tick(dt)
	if planted:boots.plant(self)

func trace(origin:Vector3,direction:Vector3)->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(origin,origin+direction*160.0,1|16|64)
	var result:=get_world_3d().direct_space_state.intersect_ray(query)
	var limit:=origin.distance_to(result.position) if result else 160.
	for c in game.enemies:
		if c.state==c.DEAD and c.death_t>0.: continue
		var candidate:Dictionary=c.zones.ray(c.rig,origin,direction,limit)
		if candidate:
			limit=origin.distance_to(candidate.position)
			result=candidate
	return result

func fire():
	ammo[weapon]-=1
	total_shots+=1
	shot_time=RATE[weapon]
	if weapon==2:
		# A partially spent magazine can run dry within a burst. Do not
		# manufacture one more trigger pull after the player lets go.
		rifle_burst=0 if ammo[2]==0 else rifle_burst-1
		if rifle_burst==0: shot_time+=.12
	if weapon==1: pump_time=.30
	game.sfx.play(SOUND[weapon],-4 if weapon!=2 else -7,randf_range(.96,1.035))
	arms.fire()
	var from:=cam.global_position
	game.charge.hear(game)
	game.pack.report(game,from)
	for c in game.enemies:
		if c.kind==0:c.hood.warn(c,position.distance_to(c.position))
	if game.world.migration:game.world.migration.gunshot(from)
	var did_hit:=false
	for i in PELLETS[weapon]:
		var radius:=([0.0,.068,.015][weapon] as float)*(1.0-.44*zoom)
		var offset:=Vector2.from_angle(randf()*TAU)*sqrt(randf())*radius
		if i==0 and weapon!=2: offset=Vector2.ZERO
		var direction:Vector3=cam.global_basis*Vector3(offset.x,offset.y,-1).normalized()
		var result:=trace(from,direction)
		for j in 3:
			if not result or not result.collider.has_method("fracture"):break
			if game.qa and game.qa.trace_fire:print("GLASS ",game.qa.frame," t=",snappedf(game.elapsed,.001)," id=",total_shots," target=",result.collider.get_path())
			result.collider.fracture(result.position,direction,weapon==1)
			result=trace(result.position+direction*.046,direction)
		var distance:=from.distance_to(result.position) if result else 160.
		arms.medicine.pennant.pierce(from,direction,distance,weapon,game.elapsed)
		game.pack.near_miss(from,direction,distance)
		if result:
			var body=result.collider
			if game.qa and game.qa.trace_fire:print("SHOT ",game.qa.frame," t=",snappedf(game.elapsed,.001)," id=",total_shots," gun=",weapon," into ",body.get_path()," at=",result.position)
			var organic:bool=body.has_method("wound")
			if organic:
				var falloff:=1.0 if weapon!=1 else clampf(1.48-from.distance_to(result.position)/20.0,.28,1)
				if result.scale>=1.5: headshots+=1
				result.force=DAMAGE[weapon]*falloff*result.scale
				if game.qa and game.qa.trace_fire:print("TISSUE ",game.qa.frame," ",result.part," / ",result.tissue," rest ",result.rest," plate ",result.plate," strength ",result.force," health ",body.hp)
				body.wound(result,direction)
				did_hit=true
			elif body==game.world.terminal.hall.bulk and game.world.terminal.hall.wet(result.position):
				game.world.terminal.hall.strike(result.position,direction,weapon)
				continue
			elif body==game.world.street.bulk and game.world.street.pool(result.position):
				game.world.street.hit(result.position,direction,weapon)
				continue
			elif body.has_method("strike"):
				body.strike(result.position,result.normal,direction,weapon,game.elapsed)
				continue
			var anchor:Node3D=null
			if body==game.world.ferry.details:anchor=game.world.ferry.door.mark_target(result.shape)
			game.impact(result,direction,organic,i==0,anchor)
	if did_hit:
		hits+=1
		game.hit_time=.135
		game.sfx.play("hit",-11.0,randf_range(.92,1.08))
	kick+=RECOIL[weapon]*(1.0-.36*zoom)
	yaw_kick+=randf_range(-.24,.24)*RECOIL[weapon]


func hold_fire(dt:float,movement:Vector2,moving_mouse:bool):
	var post=game.world.dispenser
	var safe:=true
	for c in game.enemies:
		if c.state!=c.DEAD and not c.fright:
			safe=false
			break
	var engaged:bool=arms.view.active or arms.view.requested or aim or primary or press or rifle_burst>0 or shot_time>0 or reload_time>0 or equip_time>0
	if not safe or engaged:
		safe_time=.0
		if engaged or post.launched:post.auto_look=false
	elif movement.is_zero_approx() and (post.auto_look or not moving_mouse):safe_time+=dt
	else:safe_time=.0
	var rest:=smoothstep(.76,1.66,safe_time)*smoothstep(2.169,3.407,game.stage_t)
	# Once the gangway is open, keep the weapon slung during the walk.
	# Explicit handling and any surviving threats take precedence.
	if safe and not engaged and game.boarding.invited:
		rest=maxf(rest,1.-smoothstep(-139.611,-137.812,position.z))
	at_rest=move_toward(at_rest,rest,dt*(5.2 if rest<at_rest else 1.94))
	if press or primary or rifle_burst>0:at_rest=.0
	var lens:=71.
	if post.auto_look and safe:
		var door:Vector3=game.world.ferry.to_global(Vector3(-2.258,2.819,-5.104))
		var dist:=cam.global_position.distance_to(door)
		var portrait:=clampf(rad_to_deg(2.*atan2(.909,dist)),17.78,49.)
		lens=lerpf(71.,portrait,smoothstep(16.481,22.047,game.stage_t))
		var full:float=post.landing_fov
		lens=lerpf(lens,full,smoothstep(24.613,27.587,game.stage_t))
		lens=lerpf(lens,61.,smoothstep(30.113,32.71,game.stage_t))
	glance_fov=lerpf(glance_fov,lens,1.-exp(-dt*(6.61 if lens<glance_fov else 11.74)))
