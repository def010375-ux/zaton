extends RefCounted

## On detecting a distant shot the leading vanes slide out around the
## cheeks and overlap above the throat. There is no abstract shield. The
## original triangle of an intact valve has to be in the bullet's path.
var fold:=.0
var age:=0.
var hunger:=.0
var duration:=0.
var recovering:=.0
var open:=false
var signals:=0
var braces:=0
var blocked:=0
var resisted:=.0
var strongest:=.0
var held:=.0
var heard:=-1.
var sealed:=false
var clasp:AudioStreamPlayer3D

func warn(c,distance:float):
	if c.kind!=0 or c.state==c.DEAD or c.state==c.RECOVER or c.state==c.WINDUP:return
	if c.state==c.STAGED and c.game.first!=c:return
	if distance<5.294 or distance>32. or not c.visible:return
	if not c.rig or c.rig.mantle.shed.size()>=4:return
	signals+=1
	if open or recovering>.0:return
	open=true
	age=.0
	duration=lerpf(.614,1.147,smoothstep(6.78,19.,distance))
	hunger=.0
	braces+=1
	heard=c.game.elapsed

func signal_plate(c,clamp_shut:bool):
	sealed=clamp_shut
	var head:Vector3=c.rig.to_global(c.rig.focus)
	var loss:int=c.rig.mantle.shed.size()
	var tone:=1.+.037*loss+sin(c.phase*.473)*.031
	clasp=c.game.sfx.at("clam_shut" if sealed else "clam_release",head,(-6.19 if sealed else -8.13)-.82*loss,tone,13.711 if sealed else 11.41)

func tick(c,dt:float):
	if c.kind!=0:return
	if is_instance_valid(clasp):clasp.global_position=c.rig.to_global(c.rig.focus)
	recovering=maxf(0.,recovering-dt)
	if not open:return
	age+=dt
	var dead:bool=c.state==c.DEAD
	var lunge:bool=c.state==c.WINDUP or c.state==c.RECOVER
	var near:float=c.position.distance_to(c.game.player.position)
	if dead or lunge or near<4.693:duration=minf(duration,age)
	hunger=smoothstep(.031,.248,minf(age,duration))
	fold=hunger*(1.-smoothstep(duration,duration+.273,age))
	if not sealed and fold>.618 and age<duration:signal_plate(c,true)
	if sealed and fold<.875 and age>duration:signal_plate(c,false)
	held+=dt if fold>.88 else .0
	strongest=maxf(strongest,fold)
	if age>duration+.283:
		open=false
		fold=.0
		recovering=1.773

func deflect(hit:Dictionary)->float:
	var amount:float=hit.force
	if fold<.173 or not hit.get("plate",false):return amount
	var layer:=String(hit.part).right(1).to_int()
	if layer==2:return amount
	var absorption:float=smoothstep(.163,.823,fold)*(.647 if layer==0 else .379)
	blocked+=1
	resisted+=amount*absorption
	return amount*(1.-absorption)

func clamp_plate(rig,v,fan:Basis):
	var s:float=v.side
	var top:Transform3D=rig.pose.Head
	var hinge:Vector3=rig.bind_points[v.key]
	var alpha:float=fold if v.layer==0 else smoothstep(.034,1.,fold)
	var front:Vector3=Vector3(s*.23,1.471,-1.681-.093*s)
	var normal:=Vector3(.699,-.227*s,.678*s).normalized()
	var along:=Vector3(.06*s,.965,.258)
	along=(along-normal*normal.dot(along)).normalized()
	var seal:=Basis(normal,along,normal.cross(along)).transposed()
	var offset:=Vector3(s*.094,.031,-.209)
	if v.layer==1:
		front=Vector3(s*.576,1.482,-1.284)
		seal=Basis.from_euler(Vector3(.023,s*.384,s*.147))
		offset=Vector3(s*.103,.023,-.142)
	if v.layer==2:
		front=Vector3(s*.716,1.383,-.827)
		seal=Basis.from_euler(Vector3(.0,s*.119,-s*.164))
		offset=Vector3(s*.086,.036,-.006)
	var at:=hinge.lerp(front,alpha)+offset*sin(PI*alpha)
	var aimed:=fan.slerp(seal,alpha)
	rig.place(v.key,top*(at-rig.bind_points.Head),top.basis*aimed)
