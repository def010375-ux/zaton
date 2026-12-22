extends RefCounted

## Finite impact on the chest and wrists. Each is the sum of an initial
## compression and a slower recovery. This response never clears an input,
## cancels a reload or edits the player's chosen aim angles.
const Dynamics=preload("res://recoil.gd")
var chest=Dynamics.Spring.new()
var neck=Dynamics.Spring.new()
var hands=Dynamics.Spring.new()
var gun=Dynamics.Spring.new()
var brace=Dynamics.Spring.new()
var hits:=0
var age:=2.
var scale:=.0
var impulse:=Vector3.ZERO
var contact:=Vector3.ZERO
var threat:=Vector3.ZERO
var incoming:=Vector3.ZERO
var angle:=Vector3.ZERO
var lean:=Vector3.ZERO
var guard:=Vector3.ZERO
var thrust:=Vector3.ZERO
var horizon:=.0
var side:=.0
var key:=&""
var bite:=false
var maximum:=.0
var pitch_peak:=.0

func clear():
	age=2.
	angle=Vector3.ZERO
	lean=Vector3.ZERO
	guard=Vector3.ZERO
	thrust=Vector3.ZERO
	scale=.0
	for spring in [chest,neck,hands,gun,brace]:spring.reset()

func strike(p,amount:float,source:Vector3,arc=null):
	hits+=1
	age=.0
	threat=source
	var body:Basis=p.global_basis.inverse()
	var from:Vector3=body*(source-p.global_position)
	from.y=.0
	if from.length_squared()<.0001:from=Vector3.FORWARD
	incoming=from.normalized()
	key=&""
	contact=Vector3(.0,1.321,.0)+incoming*.317
	impulse=-incoming
	if arc!=null:
		key=arc.key
		contact=body*(arc.location-p.global_position)
		var motion:Vector3=body*arc.relative
		if motion.length_squared()>.061:impulse=motion.normalized()
	var hand:float=-1. if key==&"HandL" else (1. if key==&"HandR" else .0)
	bite=key==&"Jaw"
	horizon=clampf((contact.y-.97)*1.48,-1.,1.)
	side=clampf(impulse.x*.878+hand*.412-incoming.x*.651,-1.,1.)
	var rear:=maxf(.0,incoming.z)
	var front:=maxf(.0,-incoming.z)
	scale=clampf(sqrt(amount/30.),.354,1.24)
	var locked:float=1.-.318*p.zoom
	var compression:=1. if not bite else .847
	var hit:=scale*compression
	var lateral:=clampf(impulse.x*.691-incoming.x*.553,-1.,1.)
	var shock:=Vector3(.023*lateral,-.043+.016*impulse.y,.043*front-.023*rear)
	chest.throw_to(shock*hit,13.89,21.107)
	var rise:float=(.023*impulse.y+.044*horizon-.03 if bite else .039*impulse.y+.023*horizon-.027)
	var tilt:=Vector3(rise-.012*rear,-.059*side,-.053*side-.014*lateral)
	neck.throw_to(tilt*hit*locked,12.284,20.26)
	brace.throw_to(Vector3(.026-.018*horizon,.009*side,-.021*side)*hit,9.653,9.23)
	var knock:=Vector3(.092*side,-.093+.022*impulse.y,.084+.026*front)
	hands.throw_to(knock*hit*locked,11.115,15.913)
	var twist:=Vector3(-.278+.136*horizon,-.211*side,-.421*side+.069*lateral)
	if bite:twist+=Vector3(.184,-.063,.137)
	gun.throw_to(twist*hit*locked,10.43,18.471)

func tick(dt:float):
	if age>=1.13:return
	age+=dt
	if age>=1.13:
		clear()
		return
	chest.step(dt,13.89,21.107)
	neck.step(dt,12.284,20.26)
	brace.step(dt,9.653,9.23)
	hands.step(dt,11.115,15.913)
	gun.step(dt,10.43,18.471)
	angle=(neck.x+brace.x).limit_length(.138)
	lean=chest.x.limit_length(.087)
	guard=gun.x.limit_length(.538)
	thrust=hands.x.limit_length(.156)
	maximum=maxf(maximum,guard.length())
	pitch_peak=maxf(pitch_peak,angle.length())
