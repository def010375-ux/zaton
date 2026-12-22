extends RefCounted

# Approximate sleeve clearance in camera space. Each glove has a row of
# circles from its wrist to its elbow. Projecting their centres into the
# camera's nearest rectangle catches a sleeve passing through the image.
var gap:=INF
var where:=""
var probes:=0

func sample(p,f:int):
	var i:int=p.weapon
	var a=p.arms
	var z:float=p.cam.near/a.rig.scale.z
	var h:float=z*tan(deg_to_rad(p.cam.fov*.5))
	var width:float=h*(16./9.)
	var hand:=0
	var root:Node3D=a.slots[i]
	for joint in [a.wrists[i],a.cuffs[i]]:
		var cuff:Transform3D=root.transform*joint.hand.transform*joint.cuff.transform
		for j in 17:
			var t:=.025*j
			var v:Vector3=cuff*(joint.from_wrist*t)
			var r:=.049 if t<.131 else (.078 if t<.281 else .093)
			if hand==1 and t>=.06 and t<=.129:r=.077
			var dist:=Vector3(maxf(.0,absf(v.x)-width),maxf(.0,absf(v.y)-h),v.z+z).length()-r
			probes+=1
			if dist<gap:
				gap=dist
				where="slot=%d frame=%d side=%d t=%.3f"%( [i,f,hand,t] )
		if hand==1 and OS.get_cmdline_user_args().has("--trace-elbow") and i!=1 and p.magazines.active and p.magazines.dry and p.magazines.motion>.664:
			print("ELBOW ",f," gun=",i," r=",snappedf(p.magazines.motion,.001)," leverage=",snappedf(a.swap_hands[i].hooked,.001)," wrist=",cuff.origin," end=",cuff*(joint.from_wrist*.375)," gap=",snappedf(gap,.001))
		hand+=1

func report()->bool:
	print("CUFF ",probes," tests. Closest margin ",snappedf(gap*1000.,.1)," near ",where)
	return gap>.0
