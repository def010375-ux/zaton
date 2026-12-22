extends RefCounted

## Aim at one of the moving front plates, not an invisible hit proxy. In
## the closed pose compute the sheltered area using the actual posed faces.
var c
var victim:=&"ValveL0"
var stance:=Vector3(18.,.72,-23.46)
var s:=-1.
var before:=.0
var errors:=[]
var hold:=Transform3D.IDENTITY
var initial:=[]
var closed:=[]
var remainder:=[]
var after:=[]
var shutter:=.0
var events:=[]

func heard(key:String):
	if key.begins_with("clam_"):events.append([key,c.hood.fold,c.hood.age])

var cut:=true
var paused:=0
var aim:=Vector3.ZERO

func sample(t)->Array:
	var p=t.p
	var eye:Vector3=p.cam.global_position
	var rig=c.rig
	var shell:=0
	var face:=0
	var center:=0
	var all:=0
	var focus:=0
	var size:=0
	var layer:={}
	for j in range(-10,11):
		for k in range(-9,10):
			var rest:=Vector3(j*.049,1.437+k*.062,-1.318)
			var mark:Vector3=rig.to_global(rig.warped(&"Head",rest))
			var hit:Dictionary=c.zones.ray(rig,eye,eye.direction_to(mark),13.)
			all+=1
			var central:bool=abs(j)<=5 and abs(k)<=4
			if central:size+=1
			if not hit:continue
			var part:StringName=hit.part
			if hit.plate:
				shell+=1
				layer[part]=layer.get(part,0)+1
				if central:center+=1
			elif part in [&"Head",&"Jaw",&"Hyoid"]:
				face+=1
				if central:focus+=1
	print("HOOD FRAME ",t.frame," protected ",shell," exposed ",face," over ",all," central shell ",center," exposed ",focus," over ",size," layers ",layer)
	return [shell,face,center,focus]

func register_web():
	# Side shot through the space between two rigid leaves. Hitting a
	# muscle must move the head without shattering or shielding it.
	var rig=c.rig
	var counts:=[0,0]
	for k in 2:
		var sign_x:=1. if k else -1.
		var eye:Vector3=rig.to_global(rig.warped(&"Head",Vector3(sign_x*4.85,1.416,-1.45)))
		for i in 12:
			for j in 17:
				var pos:Vector3=rig.to_global(rig.warped(&"Head",Vector3(.0,1.184+.051*i,-1.712+.054*j)))
				var hit:Dictionary=c.zones.ray(rig,eye,eye.direction_to(pos),7.1)
				if hit.get("tissue",&"")==&"adductor":
					counts[k]+=1
					if hit.plate or hit.part!=&"Head" or not hit.blend or hit.scale<1.23:errors.append("wrong tissue")
	for n in counts:
		if n<6:errors.append("missing tendon")
	print("SOFT ",counts)

func setup(t):
	var game=t.game
	var p=t.p
	var words:String=t.trace_preset
	seed(9216)
	for i in 5:game.world.gallery.illuminate(i,true)
	var road:bool="road" in words
	if road:stance=Vector3(44.,7.737,-49.)
	if "right" in words:
		victim=&"ValveR0"
		s=1.
	if "still" in words:cut=false
	if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
	if "full" in words:p.arms.visible=false
	if not road:t.tap(KEY_F)
	var distance:=7.75
	p.position=stance+Vector3.BACK*distance
	p.glance_fov=22.
	c=game.spawn(0,stance,true)
	game.sfx.event.connect(heard)
	game.first=c
	c.phase=3.271
	c.rig.breath=2.12
	c.animate(.016)
	t.face(c.position+Vector3.UP*1.386)

func tick(t):
	var n:int=t.frame
	if n==1:setup(t)
	var p=t.p
	var game=t.game
	var rig=c.rig
	var hood=c.hood
	var mantle=rig.mantle
	var pane=mantle.vanes[victim]
	var turn:float=.633 if "flank" in t.trace_preset else (1.145 if "back" in t.trace_preset else .0)
	if turn>.0:
		# Keep the initial broadside for a diagnostic view of the hinge.
		c.rotation.y=PI-turn*1.188
	var f:=n-paused
	if n==7:initial=sample(t)
	if n==12:
		t.face(c.position+Vector3.UP*3.93)
		t.mouse(true)
		t.mouse(false)
	if n==13:
		if hood.signals!=1 or c.hp<205. or hood.fold>.05:errors.append("early")
		t.face(c.position+Vector3.UP*1.379)
	if n==30:
		closed=sample(t)
		register_web()
		hold=rig.pose[victim]
		shutter=hood.fold
		t.tap(KEY_ESCAPE)
	if n>30 and n<=43:
		if game.mode!=game.PAUSE or hold!=rig.pose[victim] or absf(hood.fold-shutter)>.0001:errors.append("moved on pause")
		paused+=1
		if n==43:t.tap(KEY_ESCAPE)
		return
	if f in [17,20,24,28,31,34,41,48,53,56,59,62,68,71,79,89,101,142,185,218] or f==8:
		t.picture("shell"+str(f))
	if cut:
		if f in [36,51]:
			aim=rig.to_global(rig.warped(victim,Vector3(.564*s,1.43,-.837)))
			t.face(aim)
		if f in [37,52]:
			var hit:Dictionary=p.trace(p.cam.global_position,-p.cam.global_basis.z)
			if hit.get("part",&"")!=victim:errors.append(["not in sight",f,hit.get("part","air")])
			t.mouse(true)
			t.mouse(false)
			before=c.hp
		if f in [38,53]:
			var damage:float=before-c.hp
			if damage<=.0 or damage>17.004:errors.append(["transfer",f,damage])
			if pane.broken!=(f==53):errors.append(["fracture",f])
			if f==53:remainder=sample(t)
			print("DEFENSE ",f," damage ",damage," layer ",pane.load," gone ",pane.broken," resisted ",hood.resisted," hit ",hood.blocked)
			t.face(c.position+Vector3.UP*1.367)
	if f==94:
		after=sample(t)
		if hood.open or hood.fold>.0:errors.append("did not release")
	if f==190:
		var good:bool=hood.braces==1 and hood.strongest>.999 and hood.held>.28 and paused==13
		good=good and errors.is_empty()
		good=good and events.size()==2 and events[0][0]=="clam_shut" and events[1][0]=="clam_release" and events[0][1]>.61 and events[1][1]<.88
		if turn<.1:good=good and initial[2]<21 and closed[2]>57 and after[2]<20
		else:good=good and closed[0]>25
		if cut:good=good and hood.blocked==2 and pane.broken and remainder[2]<closed[2]-12
		print("HOOD ",initial," ",closed," ",remainder," ",after," hold ",hood.held," foley ",events," problems ",errors)
		t.done(good,"threat, shell coverage, pause, deflection, fracture, release")
