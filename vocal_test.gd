extends RefCounted

const Voice=preload("res://beast_voice.gd")
const DURATION:=464
var heard:={}
var c
var channel_index:=-1
var street:=false
var held:=0
var paused_at:=.0
var held_jaw:=Transform3D.IDENTITY
var held_voice:=Vector3.ZERO
var steps:=0
var max_gap:=.0
var distance:=.0
var origin:=Vector3.ZERO
var wide:=.0
var bright:=.0
var exertion:=.0
var damaged:=0
var passed:=0

func note(k:String):
	if not Voice.LEVEL.has(StringName(k)):return
	heard[k]=heard.get(k,0)+1

func tick(t):
	var f:int=t.frame-1
	var game=t.game
	var p=t.p
	if f==0:
		seed(162119)
		for j in 5:game.world.gallery.illuminate(j,true)
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		if "full" in t.trace_preset:p.arms.visible=false
		if "torch" in t.trace_preset:t.tap(KEY_F)
		game.sfx.event.connect(note)
		channel_index=AudioServer.get_bus_index(game.sfx.VAULT_BUS)
		var limiting:=0
		for i in AudioServer.get_bus_effect_count(0):
			var e:=AudioServer.get_bus_effect(0,i)
			if e is AudioEffectHardLimiter and e.ceiling_db< -1.6:limiting+=1
		if limiting!=1:
			t.done(false,"room output guard")
			return
		if channel_index<=0 or AudioServer.get_bus_effect_count(channel_index)!=1:
			t.done(false,"room return unavailable")
			return
	var age:=posmod(f,DURATION)
	var kind:=f/DURATION
	if "swap" in t.trace_preset:kind=1-kind
	var tag:="bell" if kind==0 else "swift"
	if age==0:
		street="road" in t.trace_preset
		if c:
			game.enemies.erase(c)
			c.queue_free()
		p.position=Vector3(44.,7.753,-45.744) if street else Vector3(18.,.72,-15.86)
		p.hp=100.
		p.velocity=Vector3.ZERO
		p.hurt_cooldown=.0
		p.wound=.0
		p.ammo[0]=10
		p.ammo[1]=5
		p.stagger.clear()
		p.shake=.0
		p.kick=.0
		p.yaw_kick=.0
		t.tap(KEY_1)
		c=game.spawn(kind,p.position+Vector3.FORWARD*(7.512 if kind==0 else 8.937),true)
		c.phase=.934
		c.tilt=.408 if kind==0 else -.488
		c.voice.emit(c,&"foghorn" if kind==0 else &"trill")
		origin=c.voice.mouth
		distance=.0
		wide=.0
		bright=.0
		exertion=.0
		if not c.voice.running:
			t.done(false,"silent mouth")
			return
		var inside:bool=c.voice.running.bus==game.sfx.VAULT_BUS
		if street==inside:
			t.done(false,"incorrect room response")
			return
	var rig=c.rig
	var v=c.voice
	if age==18:
		paused_at=v.age
		held_jaw=rig.pose.Jaw
		held_voice=v.mouth
		t.tap(KEY_ESCAPE)
	if age>18 and age<=29:
		if v.age!=paused_at or rig.pose.Jaw!=held_jaw or v.mouth!=held_voice:
			t.done(false,"call advanced while paused")
			return
		held+=1
		if age==29:t.tap(KEY_ESCAPE)
	if v.active and c.state!=c.DEAD:
		var rest:=Vector3(.0,1.427,-1.185) if kind==0 else Vector3(.0,.617,-1.181)
		var upper:Vector3=rig.to_global(rig.warped(&"Head",rest))
		var lower:Vector3=rig.to_global(rig.warped(&"Jaw",rest))
		var delta:float=v.mouth.distance_to(upper.lerp(lower,.391))
		max_gap=maxf(max_gap,delta)
		distance=maxf(distance,origin.distance_to(v.mouth))
		if v.pressure>.51 and v.gape>.473:
			steps+=1
			wide=maxf(wide,upper.distance_to(lower))
			if kind==0:bright=maxf(bright,rig.resonator.heat)
			else:exertion=maxf(exertion,rig.sail.strongest)
	if c.state!=c.DEAD:t.face(rig.to_global(rig.focus))
	if age==147:c.state=c.CHASE
	if age==279 and p.hp<100.:damaged+=1
	if age==288:
		t.mouse(true)
		t.mouse(false)
	if age==299:t.tap(KEY_2)
	if age>=327 and age<386 and p.shot_time<=.0 and c.state!=c.DEAD:
		t.mouse(true)
		t.mouse(false)
	if age in [9,16,36,51,63,79,98,149,167,196,219,232,247,259,276,289,295,308,329,339,353,372,414]:
		t.picture(tag+str(age))
	if age+1==DURATION:
		print("VOCAL ",tag," calls ",v.calls," crossfades ",v.blends," distance ",distance," gap ",max_gap," jaw ",wide," throat ",bright," sail ",exertion," last ",v.key," hp ",p.hp," state ",c.state)
		var ok:bool=c.state==c.DEAD and not v.active and v.gape==.0 and v.pressure==.0 and distance>4. and v.calls>=5 and wide>.193
		if kind==0:ok=ok and bright>1.317
		else:ok=ok and exertion>.241
		if ok:passed+=1
		if f>=DURATION:
			print("CRIES ",heard," support ",steps," paused ",held," hits ",damaged)
			t.done(passed==2 and heard.size()==9 and held==22 and damaged==2 and steps>=64 and max_gap<.001,"spatial mix, animated jaws, position, pause, attack, wound and death")
