extends RefCounted

var beast
var base:=Vector3(44.,7.737,-49.)
var lateral:=1.
var found:=0
var nearest:=INF
var focus:=Vector3.ZERO
var facing:=.0
var crest:=.0
var joints:={}
var foil:=.0
var lag:=.0
var recoil:=.0
var still:=PackedVector3Array()
var paused:=0
var struck:=-1
var peak:=.0
var distance:=.0
var switched:=false

func tick(t):
	var game=t.game
	var p=t.p
	var f:int=t.frame
	if f==1:
		seed(162722)
		if "under" in t.trace_preset:base=Vector3(18.,.72,-19.45)
		for j in 5:game.world.gallery.illuminate(j,true)
		lateral=-1. if "left" in t.trace_preset else 1.
		p.position=base+Vector3.BACK*(3.46 if "near" in t.trace_preset else 4.77)
		beast=game.spawn(1,base,true)
		beast.phase=1.733
		beast.rig.breath=2.118
		beast.animate(.001)
		if base.y<1.:t.tap(KEY_F)
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		if "full" in t.trace_preset:p.arms.visible=false
		t.face(base+Vector3.UP*.907)
		facing=PI+lateral*PI*.5
	var rig=beast.rig
	var fan=rig.sail
	if f<=87:beast.rotation.y=facing
	if f==28:
		var eye:Vector3=p.cam.global_position
		for i in range(-9,27):
			for j in range(16):
				var cell:=base+Vector3(-lateral*i*.032,.924+.032*j,.012)
				var h:Dictionary=p.trace(eye,eye.direction_to(cell))
				if h.get("collider")!=beast or h.get("tissue","")!=&"sail":continue
				if h.plate or h.scale>.8 or not h.rest.is_finite() or not h.part.begins_with("Fan"):continue
				joints[h.part]=1
				found+=1
				var d:float=h.rest.distance_squared_to(Vector3(.0,1.161,.34))
				if d<nearest:nearest=d;focus=h.position
		if found<15:
			t.done(false,"sail not exposed "+str(found))
			return
		t.face(focus)
	if f==32:
		t.mouse(true)
		t.mouse(false)
	if f==33:
		var damage:float=76.-beast.hp
		print("TUFT target ",beast.zones.closest.get("part","air")," tissue ",beast.zones.closest.get("tissue","air")," dmg ",damage," rays ",found," joints ",joints)
		if absf(damage-26.98)>.02 or fan.hits!=1 or fan.struck<0:
			t.done(false,"sail impulse and reduced damage")
			return
		struck=fan.struck
	if f>=33 and f<68:
		recoil=maxf(recoil,absf(fan.bends[struck].z))
		foil=maxf(foil,fan.bends[struck].distance_to(fan.bends[3-struck]))
	if f==37:
		still=fan.bends.duplicate()
		t.tap(KEY_ESCAPE)
	if f>=38 and f<=49:
		if still!=fan.bends:
			t.done(false,"dorsal motion during pause")
			return
		paused+=1
		if f==49:t.tap(KEY_ESCAPE)
	if f==88:
		switched=true
		beast.state=beast.CHASE
	if f>89:
		t.face(rig.to_global(rig.focus))
		peak=maxf(peak,rig.joint_at("Head").y)
		distance=maxf(distance,beast.position.distance_to(base))
		crest=maxf(crest,fan.strongest)
		lag=maxf(lag,fan.lag)
	if f in [17,31,34,36,51,55,61,83,91,98,104,111,118,123,128,134,141,148,151,154,157,160,169,182,214]:t.picture("ray"+str(f))
	if f==242:
		print("SAIL ",found," hits on ",joints.size()," bones, pause ",paused," impact ",recoil," delta ",foil," bend ",crest," lag ",lag," travel ",distance," leap ",peak," strikes ",beast.attack_count)
		t.done(switched and joints.size()>=2 and paused==12 and recoil>.153 and foil>.077 and lag>.13 and distance>.96 and peak>1.17 and beast.attack_count>=1 and p.hp<=82 and p.hp>0,"moving sail, gill follow-through, pause, hit, pursuit and lunge")
