extends RefCounted

const JUMPS:=[
	Vector4(.0,.053,10.,.0),Vector4(18.,.756,-18.31,.0),Vector4(43.777,7.752,-44.,.0),
	Vector4(24.064,.829,-39.,-PI*.5),Vector4(37.741,7.65,-39.,PI*.5),
	Vector4(30.62,7.754,-136.,PI), Vector4(7.561,.771,-2.,.0),Vector4(30.361,7.769,-136.,PI)]
const NAMES:=["start","gallery","yard","up","down","dock","coach","shade"]
var total_hits:=0
var lost:=0
var offset:=.0
var support:=[false,false]
var previous:=[Vector3.ZERO,Vector3.ZERO]
var samples:=0
var slide:=.0
var drift:=[]
var sum:=.0
var worst:=.0
var faults:=[]
var free:=false
var total:=0
var heights:=[]
var measure:=false

func fault(key:String):
	if not faults.has(key):faults.append(key)
func position_of_foot(f,i):
	var anchor:Vector3=f.ankles[i]-f.model.global_basis*f.rot[i]*Vector3(.0,.105,-.162)
	anchor.y=.0
	return anchor
func track(p,f,j:int,n:int):
	for i in 2:
		var s:=1. if i==0 else -1.
		var sd:String=f.captions[i]
		var leg:Vector3=f.pose["Femur"+sd].origin
		var knee:Vector3=f.pose["Knee"+sd].origin
		var foot:Vector3=f.pose["Ankle"+sd].origin
		for point in [leg,knee,foot]:
			if not point.is_finite():fault("nan")
		if knee.x*s<.023 or foot.x*s<.033 or foot.y>leg.y-.183 or knee.y>leg.y+.084:
			if "crossed" not in faults:print("CROSS ",j," frame ",n," index ",i," joint ",leg," -> ",knee," -> ",foot," ph ",f.phase[i])
			fault("crossed")
		if absf(leg.distance_to(knee)-.4108)>.006:fault("upper length")
		if absf(knee.distance_to(foot)-.4152)>.006:fault("lower length")
		var pos:Vector3=position_of_foot(f,i)
		if f.contact[i] and support[i] and n>47 and n<138:
			var d:float=pos.distance_to(previous[i])
			worst=maxf(worst,d)
			drift.append(d)
			sum+=d
			samples+=1
		support[i]=f.contact[i]
		previous[i]=pos
		if measure and n>12 and n<156 and f.ankles[i].distance_to(f.target[i])>.003:
			print("LOCK ",j," ",n," phase ",snappedf(f.phase[i],.001)," h ",snappedf(f.height,.001)," sole ",f.soles[i]," target ",f.target[i]," step ",f.contact[i]," offset ",snappedf(f.ankles[i].distance_to(f.target[i]),.0001)," speed ",snappedf(p.gait.speed,.01))
	heights.append(f.pose.Pelvis.origin.y)
	total+=1
func show(t,j:int,n:int):
	var label:String=NAMES[j]
	var stage:="fast" if free else "walk"
	if n==19:t.picture(label+"0")
	if n==163:t.picture(label+"_brake")
	if n==198:t.picture(label+"_stop")
	if (n>=48 and n<=86 and (n-48)%3==0):
		t.picture(label+"_"+stage+str(n))
func report(j:int,f):
	drift.sort()
	heights.sort()
	var q:float=drift[floori((drift.size()-1)*.95)] if drift else 0.
	if f.peak>.038:fault("reach")
	if sum/maxi(1,samples)>.006 or q>.026:fault("slide")
	print("WALK ",NAMES[j]," mean ",snappedf(sum/maxi(1,samples),.0001)," max ",snappedf(worst,.0001)," q95 ",snappedf(q,.0001)," count ",samples," reach ",snappedf(f.peak,.0001)," height ",snappedf(heights.front(),.001),"..",snappedf(heights.back(),.001)," problems ",faults)
	f.peak=.0
	drift.clear()
	heights.clear()
	sum=.0
	worst=.0
	samples=0
func tick(t):
	var p=t.p
	var i:int=t.frame
	var f=p.figure
	if p.boots.count!=total_hits:
		if total_hits+1!=p.boots.count:fault("skipped")
		total_hits=p.boots.count
		var foot:=0 if p.gait.side<.0 else 1
		var e:float=p.boots.point.distance_to(f.footprint(foot))
		if e>.001:fault("detached footprint")
		if not f.contact[foot]:lost+=1
		offset=maxf(offset,e)
	var mode:String=t.trace_preset
	var short:=mode.begins_with("one")
	var n:=(i-1)%206+1
	var index:=(i-1)/206
	if index>=JUMPS.size() or (short and index>0):
		if lost!=0 or total_hits<1:fault("contact timing")
		if f.frames==0 or not f.model.visible or f.rig.get_bone_count()!=20:fault("body")
		print("POSES ",f.frames," strikes ",total_hits," off ",lost," peak ",offset," issues ",faults)
		t.done(faults.is_empty(),"foot support and recovery")
		return
	var j:int=mode.right(1).to_int() if short else index
	if i==1:
		free="run" in mode
		measure="trace" in mode
		t.game.objective_t=.0
		for h in 5:t.game.world.gallery.illuminate(h,true)
		t.game.hud.visible=false
		if "handsfree" in mode:p.arms.visible=false
	if n==1:
		if mode=="":free=j in [1,2,4,5]
		var at:Vector4=JUMPS[j]
		p.position=Vector3(at.x,at.y,at.z)
		p.rotation.y=at.w+(PI if 'back' in mode else 0.)
		p.pitch=-1.469 if j!=7 and "upward" not in mode else -.497
		p.velocity=Vector3.ZERO
		f.started=false
		p.walk=.0
		p.last_step=0
		p.gait.left=false
		t.key(KEY_SHIFT,free)
	if n==22:
		forward(t,mode,true)
	if n==148:forward(t,mode,false)
	if n>11:
		track(p,f,j,n)
		show(t,j,n)
	if n==206:report(j,f)

func forward(t,mode:String,on:bool):
	var which:=KEY_W
	if "side" in mode:which=KEY_D
	if "diag" in mode:t.key(KEY_D,on)
	if "back" in mode:which=KEY_S
	t.key(which,on)
