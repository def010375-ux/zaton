extends RefCounted
## Timings in seconds since the launch of the flare. The handle is on the
## inside of the leaf, 14 cm from it. Its spindle and the hinge pin are
## separate centres of rotation.
const PIN:=Vector3(.0,.0,.038)
const AXLE:=Vector3(.792,.90,.0)
const INSIDE:=Vector3(-.083,.0,-.146)
const CATCH:=24.814
const PRESS:=24.921
const UNLOCK:=25.179
const LET_GO:=25.584
const STOP:=26.502
const OPENED:=1.706
var boat
var leaf:Node3D
var handle:Node3D
var lever_hit:CollisionShape3D
var closed:Transform3D
var leaf_hits:Array
var swing:=.0
var press:=.0
var unlatched:=false
var stopped:=false

func install(ferry):
	boat=ferry
	leaf=boat.portals[0]
	handle=boat.latches[0]
	closed=leaf.transform
	leaf_hits=boat.portals_hit[0]
	lever_hit=boat.latch_hits[0]

static func free_swing(t:float)->float:
	var f:=clampf((t-UNLOCK)/(STOP-UNLOCK),.0,1.)
	# A push followed by a coast against the closer.
	var opened:=OPENED*(f*f*(3.-2.*f)+f*f*(1.-f)*(.485-.832*f))
	if t>STOP:
		var age:=t-STOP
		opened-=.052*sin(age*15.3)*exp(-age*5.31)
	return opened

static func pressed(t:float)->float:
	var amount:=smoothstep(PRESS,UNLOCK-.012,t)
	var time:=maxf(.0,t-LET_GO)
	if time>.0:amount*=cos(time*20.17)*exp(-time*12.911)
	return .356*amount

func move(t:float):
	if t<PRESS:return
	swing=free_swing(t)
	press=pressed(t)
	var hinge:=Basis(Vector3.UP,-swing)
	leaf.transform=closed*Transform3D(hinge,PIN-hinge*PIN)
	handle.rotation.z=press
	for hit in leaf_hits:hit.transform=leaf.transform
	lever_hit.transform=leaf.transform*handle.transform
	if not unlatched and t>=UNLOCK-.096:
		unlatched=true
		boat.w.game.sfx.at("cabincatch",handle.global_position,-6.474,1.016,6.17)
	if not stopped and t>=STOP-.018:
		stopped=true
		boat.w.game.sfx.at("cabinstop",leaf.to_global(Vector3(.873,1.12,-.033)),-7.42,.938,5.81)

func palm_transform(actor:Node3D)->Transform3D:
	return actor.transform.affine_inverse()*(leaf.transform*handle.transform)*Transform3D(
		Basis(Vector3.RIGHT,-PI*.5),INSIDE)

func mark_target(id:int)->Node3D:
	var index:int=boat.details.shape_find_owner(id)
	var node:Node=boat.details.shape_owner_get_owner(index)
	if boat.steps.contacts.has(node):return boat.steps.contacts[node]
	if node==lever_hit:return handle
	if node in leaf_hits:return leaf
	if node==boat.pivot_hit:return boat.lamp
	var i:int=boat.wheels.find(node)
	return boat.tyres[i] if i>=0 else boat
