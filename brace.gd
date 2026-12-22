extends RefCounted

## Short impulses superposed on the underlying gait. A pellet transfers
## momentum locally. A whole load cannot bend a joint beyond its limit.
class Spring:
	var offset:=Vector3.ZERO
	var velocity:=Vector3.ZERO
	var rate:float
	var damping:float
	var cutoff:float
	var gain:float
	func _init(hz:float,drag:float,maximum:float):
		rate=hz
		damping=drag
		cutoff=maximum
		var peak:=atan2(rate,damping)/rate
		gain=rate*exp(damping*peak)/sin(rate*peak)
	func push(amount:Vector3):
		velocity=(velocity+amount*gain).limit_length(cutoff*gain)
	func drift(dt:float):
		var v0:=offset
		var v1:=(velocity+offset*damping)/rate
		var slow:=exp(-damping*dt)
		var a:=cos(rate*dt)*slow
		var b:=sin(rate*dt)*slow
		offset=(v0*a+v1*b).limit_length(cutoff)
		velocity=(v1*a-v0*b)*rate-offset*damping

var trunk:=Spring.new(11.286,11.347,.241)
var ribs:=Spring.new(13.697,11.849,.298)
var skull:=Spring.new(21.026,13.314,.46)
var jaw:=Spring.new(27.632,17.264,.421)
var tail:=Spring.new(13.764,10.32,.576)
var paws:Array[Spring]=[]
var struck:=0
var remaining:=.0
var side:=-1
var most:=.0
var loudest:=.0
var active:=false

func _init():
	for i in 4:paws.append(Spring.new(14.913,12.445,.383))

func receive(rig,hit:Dictionary,direction:Vector3):
	active=true
	remaining=.767
	struck+=1
	var dir:Vector3=rig.global_basis.inverse()*direction
	var local_point:Vector3=rig.to_local(hit.position)
	var bp:String=String(hit.part)
	var heavy:bool=rig.heavy
	var leg:=-1
	for i in 4:
		if bp in rig.JOINTS[i]:
			leg=i
			break
	var is_head:bool=bp in ["Head","Jaw"] or bp.begins_with("Gill") or bp.begins_with("Tuft") or hit.plate
	var force:float=clampf(hit.force/(48. if heavy else 39.),.116,1.31)
	var strength:float=force*(.766 if hit.plate else 1.)
	var lever:Vector3=local_point-rig.joint_at("Spine")
	var bend:=lever.cross(dir)
	var torsion:=clampf(lever.x*1.35,-1.,1.)
	var push:=dir*(.081 if heavy else .12)
	if leg!=-1:
		side=leg
		var k:float=-1. if leg%2==0 else 1.
		var size:float=(.284 if heavy else .227)*force
		var claw:Vector3=dir*.91+Vector3(k*.189,.636,.112)
		paws[leg].push(claw*size)
		ribs.push((bend*.097+Vector3(-.041,-.052*k,-.152*k))*force)
		trunk.push((push*.683+Vector3(-.043*k,-.118,-.019))*force)
		skull.push(Vector3(-.068,k*.091,k*.107)*strength)
	elif bp.begins_with("Tail"):
		tail.push((bend*.31+Vector3(.191,-.213*torsion,.047))*strength)
		ribs.push(bend*.081*force)
	else:
		trunk.push((push+Vector3(.0,.034,.029))*force)
		ribs.push((bend*.156+Vector3(.063,.014,-.068*torsion))*force)
		if is_head:
			var lever_head:Vector3=local_point-rig.joint_at("Head")
			var pitch:=.083 if bp=="Jaw" else .149
			var turn:=Vector3(pitch,-torsion*.144,-torsion*.123)
			skull.push((lever_head.cross(dir)*.437+turn)*force)
			jaw.push(Vector3(.321 if bp=="Jaw" else .162,-.123*torsion,.087*torsion)*force)
		else:
			skull.push(Vector3(.115,-torsion*.139,.026)*force)
			jaw.push(Vector3(.113,.0,.0)*strength)
		if not heavy:tail.push(Vector3(-.213,torsion*.324,.0)*strength)

func tick(dt:float):
	if not active:return
	remaining-=dt
	trunk.drift(dt)
	ribs.drift(dt)
	skull.drift(dt)
	jaw.drift(dt)
	tail.drift(dt)
	for link in paws:link.drift(dt)
	most=maxf(most,skull.offset.length())
	if side>=0:loudest=maxf(loudest,paws[side].offset.length())
	if remaining<=.0:
		active=false
		for spring in [trunk,ribs,skull,jaw,tail,paws[0],paws[1],paws[2],paws[3]]:
			spring.velocity=Vector3.ZERO
			spring.offset=Vector3.ZERO
