extends RefCounted

## Lift the actual gauge to the eye. Both hands take up the weight again
## before tipping the left side of the weapon into the light. Nothing is
## taken out of the action or added to the magazine during the gesture.
const PIVOT:=1.422
const STEADY:=2.908
const FINISH:=3.294
const LOWER:=.418
const TEMPO:=[1.046,.947,.996]
const HERO_POS:=[Vector3(.098,-.047,-.274),Vector3(.164,-.052,-.467),Vector3(.165,-.038,-.452)]
const HERO_TILT:=[Vector3(.217,1.411,.068),Vector3(.233,1.377,.004),Vector3(.238,1.317,-.013)]
const NEAR_POS:=[Vector3(.151,-.053,-.296),Vector3(.123,-.044,-.317),Vector3(.121,-.027,-.341)]
const NEAR_TILT:=[Vector3(.32,1.232,-.262),Vector3(.267,1.081,-.213),Vector3(.111,1.216,.066)]
const ANGLE:=[Vector3(.194,.817,-.613),Vector3(.233,.702,-.591),Vector3(.209,.824,-.527)]
const STILL:=[Vector3(.139,-.086,-.338),Vector3(.153,-.066,-.413),Vector3(.194,-.082,-.39)]
var requested:=false
var active:=false
var leaving:=false
var stop:=false
var snap:=false
var observed:=-1
var starts:=0
var completed:=0
var cancelled:=0
var exhibited:=0
var age:=.0
var time:=.0
var weight:=.0
var loosen:=.0
var release:=.0
var profile:=.0
var withdraw:=.0
var linger:=.0
var duration:=LOWER
var key_time:=-1.
var readout:=Transform3D.IDENTITY

func want(p):
	if active:
		stop=true
		return
	if p.hp<=.0 or p.game.loading or p.game.busy or p.game.boarding.active:return
	if p.primary or p.press or p.rifle_burst or p.shot_time>0. or p.reload_time>0. or p.equip_time>.0:return
	if p.aim or p.sprint or p.shove.moving or p.use_pressed or p.at_rest>.12:return
	requested=true

func enter(p):
	starts+=1
	active=true
	leaving=false
	observed=p.weapon
	time=.0
	age=.0
	stop=false
	weight=.0
	loosen=.0
	release=.0
	profile=.0
	withdraw=.0
	linger=.0
	duration=LOWER
	key_time=p.game.elapsed
	p.game.sfx.play("coat_pull",-17.44,1.107 if not observed else .971)

func finish(completed_gesture:bool):
	if completed_gesture:completed+=1
	else:cancelled+=1
	active=false
	weight=.0
	loosen=.0
	release=.0
	profile=.0
	observed=-1
	stop=false
	withdraw=.0
	leaving=false

func step(p,dt:float):
	snap=false
	if requested:
		requested=false
		if not active:enter(p)
	if not active:return
	if p.weapon!=observed or p.hp<=.0 or p.press or p.primary or p.shot_time>.0 or p.rifle_burst>0:
		snap=true
		finish(false)
		return
	age+=dt
	var urgent:bool=p.game.busy or p.use_pressed or p.aim or p.shove.moving or p.reload_time>.0 or p.equip_time>.0
	var clear:bool=urgent or p.wound>.358 or p.sprint or p.at_rest>.176
	if clear or stop:
		leaving=true
		duration=minf(duration,.118 if urgent else .213)
	if not leaving:
		var old:=time
		time+=dt*TEMPO[observed]
		if time>STEADY and p.keys.get(KEY_G,false):
			time=STEADY
			linger+=dt
		if old<.226 and time>=.226:p.game.sfx.play("gloveshift",-17.971,.964)
		if old<1.084 and time>=1.084:p.game.sfx.play("sleeve_rise",-19.59,1.184)
		if old<PIVOT and time>=PIVOT:p.game.sfx.play("holdfast",-19.146,.931)
		if old<1.867 and time>=1.867:p.game.sfx.play("coat_pull",-21.344,1.249)
		if old<2.291 and time>=2.291:p.game.sfx.play("gloveshift",-21.742,.849)
		if old<STEADY and time>=STEADY:exhibited+=1
		if time>=FINISH:leaving=true
	if leaving:
		if withdraw<=.0 and time>.176 and not urgent:p.game.sfx.play("coat_settle",-17.617,1.172)
		withdraw+=dt/duration
		if withdraw>=1.:
			finish(time>=FINISH)
			return
	var arm:=smoothstep(.0,.323,time)
	weight=arm*(1.-smoothstep(.0,1.,withdraw))
	loosen=smoothstep(.094,.547,time)*(1.-smoothstep(1.026,PIVOT,time))
	release=loosen*weight
	profile=smoothstep(PIVOT,1.971,time)*weight

# Release is defined at the wrist, not at the origin of the weapon.
# The port hand travels under the trigger guard before its forearm turns.
var used:=-1
var mount:=[]
var joints:=[]
var cases:=[]

func rig(a):
	for i in 3:
		var hand:Node3D=a.palms[i]
		var wrist:Vector3=a.cuffs[i].cuff.position
		var m=a.monitors[i]
		var source:Transform3D=Transform3D(Basis.IDENTITY,wrist)*m.face.get_parent().transform*m.face.transform
		mount.append(source.affine_inverse())
		joints.append(wrist)
		for obj in hand.find_children("*","MeshInstance3D",true,false):
			if obj.get_blend_shape_count()<=0:continue
			var index:int=obj.find_blend_shape_by_name("Idle")
			if index>=0:cases.append([i,obj,index])

func grip(_a,i:int,u:float):
	for item in cases:
		if item[0]!=i:continue
		var m:MeshInstance3D=item[1]
		var lag:float=.026*float(String(m.name).right(1).to_int())
		m.set_blend_shape_value(item[2],smoothstep(.059+lag,.919+lag,u))

func reset(a):
	if used<0:return
	grip(a,used,.0)
	a.palms[used].transform=Transform3D.IDENTITY
	used=-1

func show_dial(p,a:Node3D,drift:Vector3):
	var i:int=p.weapon
	var palm:Node3D=p.arms.palms[i]
	var old:Transform3D=a.transform*palm.transform
	var wrist:Vector3=joints[i]
	var cant:=.136 if i==0 else -.371
	var sweep:=sin(PI*smoothstep(.363,1.336,time))
	var roll:=.067*sin(6.638*time)+.032*sin(3.41*age)
	var target:=Vector3(-.071,-.034,-.223)
	target-=Vector3(.0,-.013,.018)*sweep
	target+=drift
	var angles:=Vector3(-.184+.131*sweep,.314-.074*sweep,cant+roll)
	readout=Transform3D(Basis.from_euler(angles),target)
	var raised:Transform3D=readout*mount[i]
	var w:Vector3=(old*wrist).lerp(raised*wrist,release)
	w+=Vector3(-.146,-.087,.012)*sin(PI*release)
	var q:=old.basis.slerp(raised.basis,release)
	palm.transform=a.transform.affine_inverse()*Transform3D(q,w-q*wrist)
	used=i
	grip(p.arms,i,release)

func display(p,a:Node3D,dt:float)->float:
	step(p,dt)
	if not active:return .0
	var i:int=p.weapon
	var k:=time
	var turn:=smoothstep(1.079,1.662,k)
	var tip:=smoothstep(1.543,2.035,k)
	var seat:=smoothstep(2.174,STEADY,k)
	var ordinary:Transform3D=a.transform
	var at:=Vector3(.289,-.123,-.394)
	var angles:=Vector3(.181 if not i else .147,.137,.102)
	var bow:=smoothstep(.449,.976,k)
	angles+=Vector3(.027,-.046,-.036)*bow
	at+=Vector3(-.008,-.022,.0)*bow
	at=at.lerp(STILL[i],turn)
	angles=angles.lerp(ANGLE[i],turn)
	at=at.lerp(NEAR_POS[i],tip)
	angles=angles.lerp(NEAR_TILT[i],tip)
	var check:=sin(PI*seat)
	at=at.lerp(HERO_POS[i],seat)+Vector3(-.011,.008,-.017)*check
	angles=angles.lerp(HERO_TILT[i],seat)+Vector3(.034,.083,.32 if i==0 else .237)*check
	var clack:=maxf(.0,k-PIVOT)
	var rake:=sin(52.73*clack)*exp(-23.74*clack)
	var dip:=sin(PI*turn)
	at+=Vector3(.017,-.052,-.028)*dip
	angles+=Vector3(-.109,.021,.0)*dip
	at.y+=.013*rake
	angles.z-=.071*rake
	var drag:=k*2.41+linger*1.73
	var wave:=Vector3(sin(1.861*drag),cos(drag*.76),sin(drag*1.146))*.00316
	var swivel:=Vector3(-p.sway.x,p.sway.y,.0)*.337
	var drift:Vector3=wave+swivel+p.gait.trail*.438
	angles+=p.gait.lean*.414+Vector3(.0061*cos(drag),.009*sin(drag),.018*cos(.817*drag))
	var present:=Transform3D(Basis.from_euler(angles),at+drift)
	a.transform=ordinary.interpolate_with(present,weight)
	a.position+=Vector3(.021,-.043,.012)*sin(weight*PI)
	if release>.00001:show_dial(p,a,drift)
	if i==0:
		# The cloth is fixed to the slide at one end only.
		var hang:=.197*sin(.873*drag+.53)+.283*dip-.173*check
		p.arms.knot.rotation.x+=weight*hang
	return weight

