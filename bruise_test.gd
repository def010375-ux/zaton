extends RefCounted

const LENGTH:=97
const NAMES:=["north","claw","teeth","left","right","behind","corner","spin","rapid"]
const BEARINGS:=[Vector3.FORWARD,Vector3.FORWARD,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3(1.,.0,-1.),Vector3.LEFT,Vector3.RIGHT]
var failures:=[]
var index:=-1
var hits:=0
var angle:=Vector2.ZERO
var paused:=Vector4.ZERO
var frames:=0
var locked:=0
var begin:=0
var empty:=0

func strike(p,point:Vector3,limb:StringName):
	var arc=preload("res://maul.gd").new()
	arc.key=limb
	var along:=1. if limb==&"HandL" else -1.
	arc.location=p.position+Vector3(.279*along,1.15,-.095)
	arc.relative=Vector3(-10.*along,-1.,3.)
	p.take_damage(18. if limb==&"Jaw" else 30.,p.position+point*2.,arc)
	hits+=1

func tick(t):
	var f:int=t.frame-1
	var age:=posmod(f,LENGTH)
	var p=t.p
	var game=t.game
	var rim=game.hud.rim
	if age==0:
		index+=1
		if index==NAMES.size():
			print("FILM strikes ",hits," emissive frames ",frames," cleared ",empty," tests ",failures)
			t.done(failures.is_empty() and rim.splashes==hits and empty==index and locked==8,"side, rear, bite, repeated impact, no reaction under invulnerability, pause and clear")
			return
		if index==0:
			seed(524946)
			if "meter" in t.trace_preset:
				var patch:=ColorRect.new()
				game.hud.add_child(patch)
				game.hud.move_child(patch,0)
				patch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				patch.mouse_filter=Control.MOUSE_FILTER_IGNORE
				patch.color=Color("657677")
				game.hud.ui.visible=false
			for j in 5:game.world.gallery.illuminate(j,true)
			if "under" in t.trace_preset:t.tap(KEY_F)
		p.position=Vector3(18.,.72,-15.86) if "under" in t.trace_preset else Vector3(44.,7.723,-45.745)
		p.rotation.y=.0
		p.hp=100.
		p.pitch=-.116
		p.kick=.0
		p.yaw_kick=.0
		p.hurt_cooldown=.0
		p.stagger.clear()
		p.wound=.0
		begin=rim.splashes
	var tag:String=NAMES[index]
	if age==8:
		if rim.visible:failures.append([tag,"visible before"])
		if index==0:t.picture(tag+"_idle")
	if age==14:
		var item:=&"HandR" if index%2 else &"HandL"
		if tag=="teeth":item=&"Jaw"
		strike(p,BEARINGS[index].normalized(),item)
	if age==15:
		angle=rim.at
		var b:Vector3=BEARINGS[index].normalized()
		var correct:=Vector2(b.x,b.z)
		if not rim.visible or rim.splashes-begin!=1 or rim.signal_dir.dot(correct)<.999 or angle.dot(correct)<.881 or (tag=="teeth")!=(rim.bite>.5):
			failures.append([tag,"placement",rim.at,rim.signal_dir,rim.splashes-begin])
	if age>=15 and age<39:
		if rim.visible:frames+=1
		else:failures.append([tag,"too short",age])
	if age==18:p.take_damage(19.,p.position+Vector3.LEFT)
	if age==19:
		if rim.splashes!=hits or rim.at!=angle:failures.append([tag,"duplicate"])
	if tag=="spin":
		if age>=20 and age<36:
			var e:=InputEventMouseMotion.new()
			e.screen_relative=Vector2(PI/16./p.SENSITIVITY,.0)
			e.relative=e.screen_relative
			game._input(e)
		if age==37:
			if rim.at!=angle or rim.signal_dir.x<.99:failures.append([tag,"did not stay",rim.at,rim.signal_dir])
	if tag=="left":
		if age==22:
			paused=rim.shader.get_shader_parameter("event")
			t.tap(KEY_ESCAPE)
		if age>22 and age<=30:
			if rim.shader.get_shader_parameter("event")!=paused:failures.append([tag,"pause"])
			locked+=1
			if age==30:t.tap(KEY_ESCAPE)
	if tag=="rapid":
		if age==48:strike(p,Vector3.RIGHT,&"Jaw")
		if age==50:
			if rim.splashes-begin!=2 or rim.bite<.9 or rim.age>.063:failures.append([tag,"refresh"])
		if age==86:
			if rim.visible and rim.weight>.0:empty+=1
			else:failures.append([tag,"refresh lost"])
	elif age==92:
		if not rim.visible and rim.weight<=.0:empty+=1
		else:failures.append([tag,"still on"])
	if age in [18,34] or ((index==0 or tag in ["rapid","spin"]) and age in [15,21,41,53,67,86]):t.picture(tag+str(age))
