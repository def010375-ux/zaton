extends RefCounted

## Aim through the normal mouse input. Observe the target at intervals and
## allow imperfect tracking, hesitation, overeager fire and real recovery
## from a miss. The result is a reproducible scenario, not a population model.
# gun, detection delay, aim lag, trigger delay, error at 10 m, range, speed
const CASES:={
	"careful":[0,.42,.172,.31,.272,14.,4.82],
	"rush":[2,.33,.111,.144,.244,23.,5.73],
	"shot":[1,.591,.154,.715,.296,7.764,4.92],
	"snap":[0,.257,.069,.243,.092,24.,6.76],
	"saw":[2,.639,.271,.233,.519,16.,3.71],
	"drift":[0,.949,.314,.415,.619,16.,3.29],
	"wait":[1,1.67,.315,.957,.649,5.17,3.94],
	"late":[0,1.613,.317,.563,.633,11.56,2.994],
	"back":[0,.816,.241,.358,.49,18.,4.72],
	"catch":[1,.867,.24,.907,.522,12.,3.89],
	"empty":[2,.787,.318,.261,.637,19.65,4.21],
	"retreat":[1,1.15,.283,.986,.667,7.06,3.168],
	"crew":[3,.593,.203,.387,.362,13.4,4.73],
	"blanks":[3,1.119,.309,.59,.757,14.7,3.31],
	"ignore":[0,1.154,.288,.42,.542,14.,3.37]
}
var rng:=RandomNumberGenerator.new()
var selection:=[]
var style:=""
var seed_key:=0
var quick:=false
var first_started:=-1.
var shotframe:=-1
var seen_pools:=0
var idling:=0
var start_shot:=0
var first_fired:=-1.
var first_dead:=-1.
var first_range:=999.
var first_count:=0
var first_light:=0
var first_contact:=0
var first_hits:=0
var first_damage:=.0
var first_seen:=-1.
var gap_after:=INF
var encounters:=0
var response:=.0
var gun:=0
var selected:=-1
var sample_time:=.0
var next_tap:=.0
var loss:=.0
var marked:={}
var looking:=Vector3.ZERO
var motion:=Vector2.ZERO
var bias:=Vector2.ZERO
var sway:=Vector2.ZERO
var next_bias:=.0
var last_shot:=0
var pairs:=[]
var rounds:=0
var current
var moment:=-1.
var moving:=false
var reported:=false
var errors:=[]
var last_kills:=0
var previous_health:=100.
var kill_times:=[]
var reloads:=0
var healing:=false
var visiting:=-1
var return_to:=Vector3.ZERO
var visit_start:=-1.
var recovered:=.0
var taken:=0

func setup(t):
	var words:String=t.trace_preset
	quick="short" in words
	healing="aid" in words
	style=words.get_slice("-",0)
	if not style in CASES:style="crew"
	seed_key=words.get_slice("-",1).to_int()
	if not seed_key:seed_key=4316
	seed(seed_key)
	rng.seed=seed_key+4151931
	selection=CASES[style]
	gun=selection[0]
	selected=0 if gun==3 else gun
	if "lamp" in words:t.tap(KEY_F)
	if selected!=t.p.weapon:t.tap(KEY_1+selected)
	if quick:
		t.p.position=Vector3(17.968,.72,-11.364)
		t.p.rotation.y=.0
		t.p.pitch=-.02
		t.index=6
		t.ftab=true
		t.progress_t=t.frame
	print("STYLE ",style," seed ",seed_key," short ",quick)

func release(t):
	if not moving:return
	t.key(KEY_S,false)
	t.key(KEY_D,false)
	t.key(KEY_A,false)
	t.key(KEY_W,false)
	t.key(KEY_SHIFT,false)
	moving=false

func encounter(t,c):
	var game=t.game
	var p=t.p
	release(t)
	current=c
	encounters+=1
	response=selection[1]*rng.randf_range(.783,1.263)
	if marked.has(c):response*=.39
	else:marked[c]=game.elapsed
	moment=game.elapsed
	rounds=0
	loss=.0
	next_tap=.0
	next_bias=.0
	sample_time=.0
	motion=Vector2.ZERO
	bias=Vector2.ZERO
	sway=Vector2.ZERO
	looking=Vector3.ZERO
	if gun==3:selected=[0,1,2,2,1,0][mini(5,game.kills)]
	var d:float=p.position.distance_to(c.position)
	if c==game.first and first_seen<0:first_seen=game.elapsed-first_started
	print("NOTICE ",encounters," ",c.kind," t ",snappedf(game.elapsed,.01)," dist ",snappedf(d,.01)," gun ",selected," reaction ",snappedf(response,.001))

# Only a known actor can be tracked behind a near prop. Sight uses the
# horizontal and vertical field of view and unobstructed rays to body points.
func visible(p,c,limit:float)->bool:
	var v:Vector3=c.position-p.position
	if v.length_squared()>limit*limit:return false
	var eye:Vector3=p.cam.global_position
	for point in [c.rig.focus,c.rig.joint_at(&"Spine")]:
		var aim:Vector3=c.rig.to_global(point)
		var offset:Vector3=p.cam.to_local(aim)
		var w:float=-offset.z*tan(deg_to_rad(p.cam.fov)*.5)
		if absf(offset.y)>w+.11 or absf(offset.x)>w*1.778+.21:continue
		var line:=PhysicsRayQueryParameters3D.create(eye,aim,1|8|16)
		if p.get_world_3d().direct_space_state.intersect_ray(line).is_empty():return true
	return false

func find(t):
	var game=t.game
	var p=t.p
	var nearby
	var closest:=43.
	for c in game.enemies:
		if c.state==c.DEAD or (c.entrance and c.entrance.concealed) or (c.den and c.den.underneath()):continue
		if game.stage==game.POWER and game.world.lit_count==0:continue
		var dist:float=c.global_position.distance_to(p.global_position)
		if c==current:dist*=.818
		if dist>=closest:continue
		if dist>5.174 and not visible(p,c,30.812):continue
		nearby=c
		closest=dist
	return nearby


func watch(t,c):
	var game=t.game
	var p=t.p
	var eye:Vector3=p.cam.global_position
	var spine:Vector3=c.rig.joint_at(&"Spine")
	var skull:Vector3=c.rig.focus
	var head:=.683 if style in ["snap","rush","careful"] else (.157 if style=="empty" else .42)
	if c.kind:head+=.146
	if style=="drift":head=.24
	var anatomical:Vector3=spine.lerp(skull,head)
	var target:Vector3=c.rig.to_global(anatomical)
	var dist:=eye.distance_to(target)
	var scale:float=selection[4]
	var lag:float=selection[2]
	var r:float=maxf(dist*.093,.246)
	if next_bias<=game.elapsed:
		var s:=scale*(.47 if style=="snap" else .617)
		bias=Vector2(rng.randfn(.0,s),rng.randfn(.0,s))
		next_bias=game.elapsed+rng.randf_range(.211,.49)
	var error:=Vector2(rng.randfn(.0,scale*.76),rng.randfn(.0,scale*.86))
	sway=sway.lerp(error,.526)
	if (style=="blanks" or style=="empty") and rounds<3 and encounters==1:
		bias.x=2.25
	if style=="ignore":bias.y=2.1
	var offset:Vector2=(sway+bias)*r
	var sampled:Vector3=target+p.global_basis.x*offset.x+Vector3.UP*offset.y
	pairs.append([game.elapsed+lag,sampled])
	sample_time=game.elapsed+clampf(lag*rng.randf_range(.341,.694),.045,.17)
	if looking==Vector3.ZERO:looking=sampled

func track(t,dt:float)->float:
	var p=t.p
	var game=t.game
	if sample_time<=game.elapsed:watch(t,current)
	while not pairs.is_empty() and pairs.front()[0]<=game.elapsed:
		looking=pairs.pop_front()[1]
	var aim:Vector3=looking-p.cam.global_position
	var yaw:=atan2(-aim.x,-aim.z)
	var pitch:=atan2(aim.y,Vector2(aim.x,aim.z).length())
	var diff:=Vector2(angle_difference(p.rotation.y,yaw),pitch-p.pitch)
	var speed:float=selection[6]
	var want:Vector2=(diff*(7.946+speed*2.091)).limit_length(speed)
	motion=motion.lerp(want,1.-exp(-dt*(19.41+speed*1.692)))
	var step:=motion*dt
	var e:=InputEventMouseMotion.new()
	e.screen_relative=-step/p.SENSITIVITY
	e.relative=e.screen_relative
	game._input(e)
	return diff.length()

func aim_and_fire(t,dt:float):
	var game=t.game
	var p=t.p
	var c=current
	var distance:float=c.global_position.distance_to(p.global_position)
	var age:float=game.elapsed-moment
	var since:float=age-response
	t.key(KEY_W,false)
	if c==game.first:
		first_range=minf(first_range,distance)
		if game.stage==game.POWER and game.stage_t>1.174:t.picture("lights")
	else:gap_after=minf(gap_after,distance)
	if since<.0:return
	var error:=track(t,dt)
	var limit:float=selection[5]
	if gun==3:limit=[13.,7.14,18.5][selected]
	if p.weapon!=selected:t.tap(KEY_1+selected)
	if p.ammo[p.weapon]==0 and p.reload_time<=.0:
		t.tap(KEY_R)
		reloads+=1
		next_tap=maxf(next_tap,game.elapsed+.212)
	var fallback:=style in ["back","retreat"]
	if fallback:
		var back:bool=distance<9.46 and not (c==game.first and game.stage==game.POWER)
		t.key(KEY_S,back)
		moving=true
	var allow:bool=distance<limit and style!="ignore" and game.elapsed>=next_tap
	allow=allow and not game.busy and p.equip_time<=.0 and p.shot_time<=.0 and p.ammo[p.weapon]>0
	allow=allow and (p.reload_time<=.0 or (selected==1 and distance<4.2))
	if not allow:return
	if error>.257 or (error>.053 and since<.273):return
	var delay:float=selection[3]
	if selected==1:delay=maxf(delay,.835)
	if selected==2:delay=maxf(delay,.363)
	t.mouse(true)
	t.mouse(false)
	rounds+=1
	next_tap=game.elapsed+delay*rng.randf_range(.891,1.272)
	if c==game.first and first_fired<0:first_fired=game.elapsed-first_started
	if rounds==1:t.picture("contact"+str(encounters))
	if distance<3.5:t.picture("close"+str(encounters))


func sample(t):
	var game=t.game
	var p=t.p
	if first_started<0 and game.stage==game.POWER:
		first_started=game.elapsed
		start_shot=p.total_shots
	if game.stage==game.POWER and game.first:
		var drive=game.charge
		if game.world.lit_count>seen_pools:
			seen_pools=game.world.lit_count
			t.picture("pool"+str(seen_pools))
		if t.capture:
			var sid:=floori((game.stage_t-.804)*5.)
			if sid!=shotframe:
				shotframe=sid
				t.picture("at%02d"%sid)
		if game.first.state==game.first.DEAD:idling+=1
		if drive.clock>1.3 and game.first.position.z> -15.989:errors.append("overshoot")
	if game.first and first_dead<.0:
		first_light=game.world.lit_count
		first_count=p.total_shots-start_shot
		first_damage=100.-p.hp
		first_hits=p.hits
		first_contact=game.first.maul.contacts
		if game.first.state==game.first.DEAD:
			first_dead=game.elapsed-first_started
			t.picture("last")
	if game.kills>last_kills:
		last_kills=game.kills
		kill_times.append(snappedf(game.elapsed,.01))
	if p.hp<previous_health:
		print("HURT at ",snappedf(game.elapsed,.001)," wp ",t.index," hp ",p.hp," kills ",game.kills)
		t.picture("wound"+str(p.stagger.hits))
	if p.hp>previous_health:recovered+=p.hp-previous_health
	previous_health=p.hp
	if p.total_shots>last_shot:
		last_shot=p.total_shots
		if t.trace_fire:print("ATTEMPT ",last_shot," at ",snappedf(game.elapsed-first_started,.01)," elapsed ",snappedf(game.elapsed,.01)," hits ",p.hits)

func results(t,outcome:String):
	if reported:return
	reported=true
	var p=t.p
	var game=t.game
	var data:={"style":style,"seed":seed_key,"outcome":outcome,"won":game.mode==game.END,"quick":quick,
		"first_seen":first_seen,"ramp":game.charge.speed_max,"shift":game.charge.spread,
		"idle":idling/60.,"lights":game.charge.passed,"report":game.charge.report,"blocked":game.first.hood.blocked if game.first else 0,
		"armor":game.first.hood.resisted if game.first else .0,"shed":game.first.rig.mantle.shatters if game.first else 0,"first_fire":first_fired,"died_at":first_dead,"lamps":first_light,
		"min_first":first_range,"shots_first":first_count,"hits_first":first_hits,"hp_lost":first_damage,
		"assisted":healing,"doses":taken,"healed":snappedf(recovered,.001),
		"received":first_contact,"elapsed":game.elapsed,"encounters":encounters,"wp":t.index,"shots":p.total_shots,
		"hits":p.hits,"reloads":reloads,"headshots":p.headshots,"stagger":p.stagger.hits,"health":p.hp,
		"kills":game.kills,"times":kill_times,"point":str(p.position),"gap":minf(999.,gap_after)}
	print("PLAYER ",JSON.stringify(data))
	var goal:bool=outcome=="victory" or outcome=="gallery"
	if style=="ignore":goal=outcome=="killed" and game.kills==0 and first_contact>0
	if game.stage>=game.ASCENT:
		var lights:Array=game.charge.passed
		if lights.size()!=5 or game.world.gallery.open_level<.999 or not game.world.latch.disabled:errors.append("incomplete switch")
		for j in range(1,lights.size()):
			if lights[j]-lights[j-1]<.5:errors.append("unreadable interval")
	if healing and (taken!=p.arms.medicine.count or recovered>54.*taken+.01):errors.append("invalid treatment")
	if not errors.is_empty():print("ISSUES ",errors)
	t.done(goal and errors.is_empty(),"approach "+style+" outcome "+outcome)

func visit(t)->bool:
	var p=t.p
	var game=t.game
	var med=p.arms.medicine
	if visiting==-1:
		if p.hp>=99.999:return false
		if t.index==9 and not med.units[0].used:visiting=0
		if t.index==13 and p.position.z< -61.879 and not med.units[1].used:visiting=1
		if visiting<0:return false
		visit_start=game.elapsed
		return_to=p.position
		print("VISIT ",visiting," from ",return_to," hp ",p.hp)
	if game.elapsed-visit_start>8.:
		errors.append("missed cabinet "+str(visiting))
		results(t,"blocked")
		return true
	var unit=med.units[visiting]
	if med.active:
		t.key(KEY_W,false)
		if med.t>1.63:t.picture("injection"+str(visiting))
		return true
	var at:Vector3=unit.frame*Vector3(.0,.0,1.062)
	var aim:Vector3=unit.frame*Vector3(-.052,-.079,.106)
	var destination:Vector3=return_to if unit.used else at
	var offset:Vector3=destination-p.position
	offset.y=.0
	if offset.length()>.185:
		t.face(p.cam.global_position+offset)
		t.key(KEY_W,true)
		return true
	t.key(KEY_W,false)
	if unit.used:
		print("TREATED ",visiting," hp ",p.hp," duration ",snappedf(game.elapsed-visit_start,.01)," at ",p.position)
		taken+=1
		visiting=-1
		return true
	t.face(aim)
	if "аптечкой" in game.prompt:
		t.picture("cabinet"+str(visiting))
		t.tap(KEY_E)
	return true

func tick(t)->bool:
	var dt:=1./60.
	var f:int=t.frame
	var p=t.p
	var game=t.game
	if f==1:setup(t)
	sample(t)
	if game.mode==game.DEATH:
		if game.state_t>.73:results(t,"killed")
		return true
	if game.mode==game.END:
		if game.state_t>.81:results(t,"victory")
		return true
	if f>11670 or (quick and f>1680):
		results(t,"timeout")
		return true
	if game.stage==game.FIND:return false
	if quick and game.stage==game.ASCENT:
		if game.stage_t>.32:results(t,"gallery")
		return true
	if game.stage==game.RESCUE and game.boarding.active:return false
	var seen=find(t)
	if current!=null and current.state==current.DEAD:
		release(t)
		current=null
		pairs.clear()
	if seen!=current and seen:
		pairs.clear()
		encounter(t,seen)
	if current:
		loss=loss+dt if not seen else .0
		if loss>1.17:
			current=null
			release(t)
			pairs.clear()
		else:
			aim_and_fire(t,dt)
			return true
	if healing and visit(t):return true
	if game.stage==game.POWER:
		t.key(KEY_W,false)
		return true
	return false
