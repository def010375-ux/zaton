extends RefCounted

## Close-miked layer for the player, with a spatial layer at the actual
## point where an attacker caught the coat. Very low health only brings the
## pulse forward under immediate threat. A quiet trip to the boat stays quiet.
var variation:=RandomNumberGenerator.new()
var contacts:=0
var blows:=[0,0]
var breaths:=0
var beats:=0
var breath_time:=.0
var beat_time:=.0
var age:=33.
var clock:=23.
var gasping:AudioStreamPlayer
var inhaling:AudioStreamPlayer
var alarm:=.0
var pulse:=.0
var stress:=.0
var racing:=.0
var winded:=.0
var danger:=.0
var rate:=79.
var bump:=.0
var last_point:=Vector3.ZERO

func _init():
	variation.seed=7325915

func interrupt():
	for voice in [gasping,inhaling]:
		if not is_instance_valid(voice):continue
		voice.stop()
		voice.queue_free()
	gasping=null
	inhaling=null

func struck(p):
	interrupt()
	var r=p.stagger
	var sounds=p.game.sfx
	var bite:bool=r.bite
	var group:=1 if bite else 0
	var style:int=group*2+blows[group]%2
	blows[group]+=1
	var level:=linear_to_db(clampf(float(r.scale),.521,1.151))
	var pitch:=variation.randf_range(.917,1.073)
	contacts+=1
	clock=.0
	var key:=str(style)
	last_point=p.to_global(r.contact)
	sounds.play("thud"+key,-4.76+level,pitch*(1.093 if bite else .982))
	sounds.at("seam"+key,last_point,-8.771+level,1.995-pitch,.891)
	var alive:bool=p.hp>.0
	gasping=sounds.play("gasp"+key,(-9.24 if alive else -7.86)+level,
		(1. if alive else .818)*variation.randf_range(.948,1.023))
	breath_time=.764+variation.randf_range(.075,.346)
	if not alive:
		pulse=.0
		alarm=.0
		beat_time=.0
		return
	# Keep the heart in phase across multiple hits. If this is the first
	# dangerous wound the first pair of valves follows the thump of the coat.
	if alarm<.087:beat_time=.237
	stress=minf(1.,maxf(stress,.236)+(.358 if bite else .494))
	danger=1.

func near_enemy(p)->float:
	var amount:=0.
	for c in p.game.enemies:
		if c.state==c.DEAD or not c.visible:continue
		var distance:float=p.position.distance_to(c.position)
		amount=maxf(amount,1.-smoothstep(4.5,17.4,distance))
	return amount

func tick(p,dt:float):
	if p.hp<=.0:return
	clock+=dt
	age+=dt
	var recent:=1.-smoothstep(1.13,5.24,clock)
	var thin:=1.-smoothstep(13.,47.,p.hp)
	var sprint:bool=p.sprint and p.motion>1.006 and p.is_on_floor()
	racing=move_toward(racing,1. if sprint else 0.,dt*(.347 if sprint else .187))
	stress=move_toward(stress,.0,dt*.168)
	var close:float=near_enemy(p) if thin>.01 else .0
	danger=move_toward(danger,maxf(close,recent),dt*(.916 if close>danger else .527))
	var target:float=thin*danger
	alarm=lerpf(alarm,target,1.-exp(-dt*(6.116 if target>alarm else 2.27)))
	var bpm:=77.8+alarm*47.7+stress*9.114+10.*racing
	rate=move_toward(rate,bpm,dt*59.)
	beat_time-=dt
	breath_time-=dt
	if alarm>.097 and beat_time<=.0:
		beats+=1
		var beat:=str(beats%3)
		var pitch:=clampf(.61+rate/268.,.901,1.172)
		p.game.sfx.play("heart"+beat,linear_to_db(alarm)-13.04,pitch)
		age=.0
		beat_time=60./rate*variation.randf_range(.974,1.031)
		bump=.156/pitch
	var lub:=.0
	var dub:=.0
	if age<.463:
		lub=smoothstep(.0,.034,age)*(1.-smoothstep(.041,.15,age))
		dub=smoothstep(bump,bump+.029,age)*(1.-smoothstep(bump+.034,bump+.211,age))
	pulse=clampf((lub+.543*dub)*alarm,.0,1.)
	if pulse<.002:pulse=.0
	var exertion:=smoothstep(.607,1.,racing)
	var need:=maxf(maxf(exertion*.618,alarm*.898),stress)
	winded=lerpf(winded,need,1.-exp(-dt*(4.167 if need>winded else 1.341)))
	if winded>.237 and breath_time<=.0 and clock>.661 and not is_instance_valid(inhaling):
		var id:=str(breaths%3)
		var speed:=variation.randf_range(.943,1.027)+winded*.197
		inhaling=p.game.sfx.play("lungs"+id,-17.74+linear_to_db(winded),speed)
		breaths+=1
		breath_time=lerpf(2.63,1.392,winded)+variation.randf_range(.106,.387)
