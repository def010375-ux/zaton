extends RefCounted

## Actual strikes at the character from both sides with each weapon, plus
## an incoming bite. Keep the look stick, trigger and reload live.
const LENGTH:=182
var c
var trial:=-1
var injured:=-1
var event:=0
var paused:=0
var held:=Transform3D.IDENTITY
var held_arm:=Transform3D.IDENTITY
var pitch_max:=.0
var hand_max:=.0
var rear_max:=.0
var spin_max:=.0
var sides:=[]
var failures:=[]
var loaded:=false
var firing:=false
var start_hits:=0
var yaw:=.0
var pitch:=.0
var sensitivity:=.0
var first:=0
var trials:=9

func setup(t):
	var p=t.p
	var game=t.game
	var under:bool="under" in t.trace_preset
	if trial==0:
		seed(737142)
		for j in 5:game.world.gallery.illuminate(j,true)
		if under:t.tap(KEY_F)
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		if "one" in t.trace_preset:trials=3
	if c:
		game.enemies.erase(c)
		c.queue_free()
	var slot:=trial/3
	var move:=trial%3
	p.position=Vector3(18.,.72,-15.86) if under else Vector3(44.,7.723,-45.745)
	p.velocity=Vector3.ZERO
	p.hp=100.
	p.stagger.clear()
	p.hurt_cooldown=.0
	p.wound=.0
	p.shake=.0
	p.pitch=.0
	p.yaw_kick=.0
	p.kick=.0
	p.zoom=.0
	p.aim=false
	t.tap(KEY_1+slot)
	p.ammo[slot]=p.CAPACITY[slot]-1
	p.reserve[slot]=29
	p.rotation.y=.0
	p.clean_input()
	start_hits=p.stagger.hits
	var k:=1 if move==2 else 0
	var distance:=1.921 if k else 2.37
	c=game.spawn(k,p.position+Vector3.FORWARD*distance,true)
	c.phase=2.69
	c.tilt=.53
	c.attack_count=1 if move==1 else 0
	injured=-1
	hand_max=.0
	pitch_max=.0
	rear_max=.0
	spin_max=.0
	loaded=false
	firing=false
	yaw=.0
	pitch=.0
	first=p.total_shots

func tick(t):
	var f:int=t.frame-1
	var age:=posmod(f,LENGTH)
	var p=t.p
	var r=p.stagger
	var game=t.game
	if age==0:
		trial+=1
		if trial>=trials:
			t.done(failures.is_empty() and paused==trials*9 and event==trials,"directional blow, pause, controls, recoil, aim, recovery. failed "+str(failures))
			return
		setup(t)
	var slot:=trial/3
	var move:=trial%3
	var tag:="slot"+str(slot)+"_"+str(move)+"_"
	if age==12 and slot==1:t.tap(KEY_R)
	if age==23 and slot==2:t.sight(true)
	if age==28:
		c.state=c.CHASE
		c.alert=true
	if age<28:t.face(c.rig.to_global(c.rig.focus))
	if age==28:
		pitch=p.pitch
		yaw=p.rotation.y
	if injured<0 and r.hits>start_hits:
		injured=age
		event+=1
		sides.append(r.side)
		var hp:float=70. if move<2 else 82.
		if absf(p.hp-hp)>.01 or c.maul.contacts!=1 or r.key!=c.maul.key:
			failures.append([trial,"health",p.hp,r.key])
		# The second collision cannot restart the response under invulnerability.
		p.take_damage(30.,p.position+Vector3.RIGHT)
		if r.hits>start_hits+1:failures.append([trial,"duplicate hit"])
		t.picture(tag+"hit")
	if injured>=0:
		var dt:=age-injured
		if dt==3:
			held=p.cam.global_transform
			held_arm=p.arms.slots[slot].global_transform
			t.tap(KEY_ESCAPE)
		if dt>=4 and dt<=12:
			if p.cam.global_transform!=held or p.arms.slots[slot].global_transform!=held_arm or game.mode!=game.PAUSE:
				failures.append([trial,"advanced on pause"])
			paused+=1
			if dt==12:
				t.tap(KEY_ESCAPE)
				if p.aim!=(slot==2):failures.append([trial,"lost aim on resume"])
		elif dt<17:
			if absf(p.rotation.y-yaw)>.00001 or absf(p.pitch-pitch)>.00001:
				failures.append([trial,"lost mouse orientation"])
			pitch_max=maxf(pitch_max,r.angle.length())
			rear_max=maxf(rear_max,r.lean.length())
			hand_max=maxf(hand_max,r.thrust.length())
			spin_max=maxf(spin_max,r.guard.length())
		if dt==17:
			sensitivity=p.SENSITIVITY*game.sensitivity*(1.-.33*p.zoom)
			var e:=InputEventMouseMotion.new()
			e.screen_relative=Vector2(114.,-39.)
			e.relative=e.screen_relative
			game._input(e)
		if dt==18:
			if absf(p.rotation.y-yaw+114.*sensitivity)>.0001 or absf(p.pitch-pitch-39.*sensitivity)>.0001:failures.append([trial,"mouse under impact"])
			if slot!=1:
				t.mouse(true)
				t.mouse(false)
		if dt==23:
			if slot==1:
				loaded=p.loader.active or p.ammo[slot]==p.CAPACITY[slot]
			else:firing=p.total_shots>first
			t.sight(false)
		if dt==37 and c.state!=c.DEAD:c.state=c.STAGED
		if dt in [1,2,13,14,16,19,23,29,39,52,77]:t.picture(tag+str(dt))
	if age==LENGTH-1:
		var sign_ok:bool=move==2 or (sides.size()>0 and ((sides.back()<-.12) if move==0 else (sides.back()>.12)))
		var possible:bool=(loaded and p.ammo[slot]==p.CAPACITY[slot] and p.reserve[slot]==28) if slot==1 else (firing and p.total_shots-first==(1 if slot==0 else 3))
		var ok:bool=injured>0 and sign_ok and possible and r.hits==start_hits+1
		ok=ok and pitch_max<.141 and pitch_max>.017 and spin_max>.074 and spin_max<=.541
		ok=ok and rear_max<.089 and rear_max>.018 and hand_max>.039 and hand_max<.16 and r.lean.length()<.001
		if not ok:failures.append([trial,injured,"sign",sign_ok,"input",possible])
		print("REEL ",trial," slot ",slot," action ",move," hit ",injured," side ",snappedf(r.side,.001)," tilt ",snappedf(pitch_max,.001)," eye ",snappedf(rear_max,.001)," wrist ",snappedf(spin_max,.001)," thrust ",snappedf(hand_max,.001)," input ",possible," issues ",failures)
