extends RefCounted

## Cross paths coming on, veer as soon as the feet tuck, stop and run
## straight past. The normal motor and exact tooth contact remain in use.
var g
var p
var c
var cases:=[]
var index:=-1
var case_name:=""
var stage:=0
var lag:=.0
var last:=Vector3.ZERO
var warning:=-1.
var committed:=-1.
var damage:=-1.
var bearing:=.0
var swing:=.0
var first:=INF
var gap:=INF
var clearance:=INF
var high:=.0
var now:=.0
var evade:=0
var running:=false
var drop:=false
var wait:=false
var hit:=false
var checked:=0
var caught:=0
var misses:=0
var lunges:=0
var thrusts:=0
var surge:=0
var scored:=0
var dodged:=0
var issues:=[]
var cap:=0
var inspect:=preload("res://maul.gd").new()

func setup(t):
	g=t.game
	p=t.p
	g.wave=4
	g.set_stage(g.COURT)
	if "clean" in t.trace_preset:g.hud.visible=false
	seed(603272+int(t.trace_preset.get_slice("-",1)))
	for chase in [false,true]:
		var flank:float=.0
		for k in range(5 if "long" not in t.trace_preset else 9):
			flank=k*(.331 if "long" not in t.trace_preset else .19)
			var aim:float=-flank if "left" in t.trace_preset else flank
			for change in [0,1,-1]:
				cases.append([chase,aim,change,false])
		cases.append([chase,-.148,0,true])
	next(t)

func next(t):
	for key in [KEY_W,KEY_D,KEY_A,KEY_S,KEY_SHIFT]:t.key(key,false)
	if c:
		g.enemies.erase(c)
		c.collision_layer=0
		c.collision_mask=0
		c.queue_free()
		c=null
	index+=1
	if index>=cases.size():
		finish(t)
		return
	var row:Array=cases[index]
	stage=0
	lag=.0
	committed=-1.
	warning=-1.
	damage=-1.
	swing=.0
	first=INF
	clearance=INF
	gap=INF
	high=.0
	now=.0
	hit=false
	cap=0
	running=row[0]
	evade=row[2]
	drop=row[3]
	case_name=("chase" if running else "meet")+str(index)
	p.hp=100.
	p.hurt_cooldown=.0
	p.wound=.0
	p.stagger.clear()
	p.shake=.0
	p.kick=.0
	p.yaw_kick=.0
	p.velocity=Vector3.ZERO
	p.pitch=-.095
	p.position=Vector3(44.,7.737,-48.271 if running else -44.421)
	p.rotation=Vector3.ZERO
	last=p.position
	c=g.spawn(1,Vector3(44.+row[1],7.737,-44.651 if running else -55.102))
	c.rotation.y=.0 if running else PI
	c.phase=1.319+index*.834
	c.alert=true
	if "mirror" in t.trace_preset:
		p.rotation.y=PI if running else .0
		p.pitch=-.197
	t.key(KEY_SHIFT,true)
	t.key(KEY_S if "mirror" in t.trace_preset and running else KEY_W,true)

func finish(t):
	if not "mirror" in t.trace_preset:
		var count:=9 if "long" in t.trace_preset else 5
		if scored<count*1.6 or dodged<count*3.2:issues.append("avoidance or pursuit")
		if thrusts<2*count or lunges<2*count or surge<2*count:issues.append("missing running approach")
	print("CUT cases ",cases.size()," hits ",caught," misses ",misses," running leaps ",lunges," intercepts ",thrusts," sprints ",surge," faults ",issues.slice(0,7))
	t.done(issues.is_empty() and checked==cases.size(),"running intercept and late dodge")

func sample():
	var muzzle:Vector3=c.rig.to_local(p.cam.global_position)
	inspect.present.clear()
	inspect.radii.clear()
	inspect.teeth(c.rig)
	for i in inspect.present.size():
		clearance=minf(clearance,muzzle.distance_to(inspect.present[i])-inspect.radii[i])

func assess(t):
	var aim=c.intercept
	var arc=c.maul
	if hit:caught+=1
	else:misses+=1
	lunges+=aim.bounds
	thrusts+=aim.cuts
	surge+=aim.sprint_count
	checked+=1
	if swing>.0016:issues.append([index,"steering"])
	if high>8.748:issues.append([index,"speed"])
	if gap<.712 or lag>.183 or clearance<.036:issues.append([index,"body"])
	if p.hp<82. or (hit and (arc.contacts!=1 or arc.separation>.0)):issues.append([index,"damage"])
	if not drop:
		if evade and not hit:dodged+=1
		elif not evade and hit:scored+=1
	var result:={"index":index,"behind":running,"offset":cases[index][1],"dodge":evade,"brake":drop,"hit":hit,"start":warning,"commit":committed,"damage":damage,"turn":swing,"approach":first,"range":gap,"eye":clearance,"player_step":lag,"speed":high,"jump":aim.bounds,"cut":aim.cuts,"dash":aim.sprint_count,"length":aim.covers,"close":arc.closest,"hits":arc.contacts,"attempts":arc.attempts,"pos":str(p.position),"end":now}
	print("CUTLOG ",JSON.stringify(result))
	next(t)

func tick(t):
	if t.frame==1:
		setup(t)
		return
	stage+=1
	now=stage/60.
	var arc=c.maul
	var offset:Vector3=c.position-p.position
	lag=maxf(lag,p.position.distance_to(last))
	last=p.position
	gap=minf(gap,Vector2(offset.x,offset.z).length())
	high=maxf(high,Vector2(c.velocity.x,c.velocity.z).length())
	if arc.open and warning<.0:
		warning=now
		first=offset.length()
		if drop:t.key(KEY_W,false)
	if arc.locked and arc.open:
		if committed<.0:
			committed=now
			bearing=c.rotation.y
			if evade:
				t.key(KEY_W,false)
				t.key(KEY_S,false)
				t.key(KEY_D if evade==1 else KEY_A,true)
		swing=maxf(swing,absf(angle_difference(bearing,c.rotation.y)))
	if arc.open:sample()
	if p.hp<100. and not hit:
		hit=true
		damage=now
	if t.capture and index in [0,2,6,8,16,19,21] and warning>=.0 and now-warning<=.771:
		if cap%3==0:t.picture(case_name+"_"+str(cap))
		cap+=1
	if warning>=.0 and now-warning>.776 or stage>214:
		assess(t)
