extends RefCounted

## Every sampled point down the barrel vault must still see the opposite
## bank. Switch to a full view near the station, then walk away again.
const STOPS:=[
	Vector3(43.524,7.67,-76.65),Vector3(31.341,7.762,-82.256),
	Vector3(43.73,7.747,-63.053),Vector3(30.791,7.741,-101.191),
	Vector3(23.746,7.821,-76.311),Vector3(48.541,7.767,-85.219),
	Vector3(19.628,7.717,-93.829),Vector3(36.551,7.719,-108.06),
	Vector3(29.67,7.729,-108.331),Vector3(26.846,7.736,-99.49),
	Vector3(27.27,7.758,-118.67),Vector3(30.665,7.801,-123.168),
	Vector3(31.826,7.763,-133.375),Vector3(41.173,7.732,-69.116),
	Vector3(.0,.08,10.)]
var faults:=[]
var best:=0
var checked:=0
var rays:=0
var crossings:=0
var covered:=0
var views:=0

func fault(key:String):
	if not faults.has(key):faults.append(key)

func through(eye:Vector3,box:AABB)->bool:
	for n in 9:
		var point:=box.get_endpoint(n) if n<8 else box.get_center()
		var blocked:=false
		for plane in [-120.315,-130.43]:
			if point.z>=plane:continue
			var q:Vector3=eye.lerp(point,(plane-eye.z)/(point.z-eye.z))
			if absf(q.x-30.725)>2.724 or q.y>13.65 or q.y<7.7:
				blocked=true
				break
		rays+=1
		if not blocked:
			crossings+=1
			return true
	return false

func validate(ctl,p,j:int):
	var n:int=ctl.objects.size()
	var eye:Vector3=p.cam.global_position
	if n<285:fault("bounds")
	if j==0 and not ctl.hull_hidden:fault("idle hull")
	if j in [1,3,7,8,10,11,12,14] and ctl.hull_hidden:fault("ship")
	if ctl.hull_hidden==p.game.world.ferry.visible:fault("ferry flag")
	var count:=0
	for k in n:
		var g=ctl.objects[k]
		checked+=1
		if not g.visible:count+=1
		if not ctl.active and not g.visible:fault("restore")
		if ctl.active and through(eye,ctl.areas[k]) and not g.visible:fault("loss through arch")
	if count!=ctl.hidden:fault("coherence")
	covered+=count
	best=maxi(best,count)
	views+=1

func tick(t):
	var g=t.game
	var p=t.p
	var i:int=t.frame
	var j:=(i-1)/27
	var n:=(i-1)%27
	var ctl=g.world.port_screen
	if j>=STOPS.size():
		if best<136 or checked<3900 or crossings<55:fault("insufficient coverage")
		if ctl.hull_hidden or ctl.hidden!=0:fault("departure")
		print("PORT groups ",ctl.objects.size()," peak ",best," masked ",covered," inspected ",checked," projections ",rays," open ",crossings," updates ",ctl.work," us ",ctl.measured," problems ",faults)
		t.done(faults.is_empty(),"quay visibility, both arches and unmasked return")
		return
	if i==1:
		p.arms.visible=false
		g.hud.visible=false
		g.objective_t=.0
	if n==0:
		p.position=STOPS[j]
		p.velocity=Vector3.ZERO
		var goal:=Vector3(30.725,9.189,-124.9)
		if j==0:goal=Vector3(36.32793,9.572804,-90.93734)
		if j>=10:goal=Vector3(30.431,9.967,-148.373)
		p.rotation.y=atan2(p.position.x-goal.x,p.position.z-goal.z)
		p.pitch=.037
	if n==19:
		validate(ctl,p,j)
		t.picture("archway"+str(j))
