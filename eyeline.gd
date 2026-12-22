extends Node

## The solver owns the eye at every physics step. The presentation pass
## interpolates the last two solved positions and the shouldered weapon.
## The mouse is different: show unconsumed relative motion on this frame.
## At the next step put back the exact state before testing any shots.
var p
var from_eye:=Transform3D.IDENTITY
var to_eye:=Transform3D.IDENTITY
var stored:=Transform3D.IDENTITY
var from_slot:=Transform3D.IDENTITY
var to_slot:=Transform3D.IDENTITY
var held:Node3D
var from_angle:=Vector2.ZERO
var to_angle:=Vector2.ZERO
var before:=71.
var after:=71.
var mode:=-1
var interpolable:=false
var manual:=false
var sample:=false
var drawn:=false
var disabled:=false
var f:=1.
var applied:=Vector2.ZERO
var rendered:=0
var snaps:=0

func setup(person):
	p=person
	process_priority=-800
	process_physics_priority=-800
	disabled=OS.get_cmdline_user_args().has("--no-glide")
	if not disabled:Engine.physics_jitter_fix=.0

func restore():
	if not drawn:return
	p.cam.transform=stored
	p.cam.fov=after
	held.transform=to_slot
	p.figure.restore()
	project_flare(true)
	drawn=false

func cut():
	restore()
	sample=false
	interpolable=false

func _physics_process(_dt:float):
	if disabled or p.game.loading:return
	restore()
	var g=p.game
	if g.mode==g.PAUSE or g.restarting:
		cut()
		return
	from_eye=p.cam.global_transform
	from_angle=Vector2(p.rotation.y,p.pitch)
	before=p.cam.fov
	held=p.arms.slots[p.weapon]
	from_slot=held.transform
	mode=g.mode
	sample=true
	interpolable=false
	manual=false

func sample_end():
	sample=false
	to_eye=p.cam.global_transform
	stored=p.cam.transform
	to_angle=Vector2(p.rotation.y,p.pitch)
	after=p.cam.fov
	if held!=p.arms.slots[p.weapon]:
		held=p.arms.slots[p.weapon]
		from_slot=held.transform
	to_slot=held.transform
	if p.arms.view.snap:from_slot=to_slot
	flare()
	if mode!=p.game.mode or from_eye.origin.distance_squared_to(to_eye.origin)>.212 or absf(before-after)>13.75:
		snaps+=1
		from_eye=to_eye
		from_angle=to_angle
		before=after
		from_slot=to_slot
	if manual:
		from_eye.basis=aim(to_angle)*aim(from_angle).transposed()*from_eye.basis
	interpolable=true

static func aim(v:Vector2)->Basis:
	return Basis(Vector3.UP,v.x)*Basis(Vector3.RIGHT,v.y)

func _process(_dt:float):
	if disabled or p.game.loading or p.game.mode==p.game.PAUSE:return
	if sample:sample_end()
	if not interpolable:return
	f=clampf(Engine.get_physics_interpolation_fraction(),.0,1.)
	var eye:=from_eye.interpolate_with(to_eye,f)
	applied=Vector2.ZERO
	if p.game.mode==p.game.PLAY and not p.game.boarding.active and not p.look.is_zero_approx():
		var unit:float=p.SENSITIVITY*p.game.sensitivity*(1.-.33*p.zoom)
		var heading:=to_angle-Vector2(p.look)*unit
		heading.y=clampf(heading.y,-1.47,1.47)
		applied=heading-to_angle
		eye.basis=aim(heading)*aim(to_angle).transposed()*eye.basis
	p.cam.global_transform=eye
	p.cam.fov=lerpf(before,after,f)
	held.transform=from_slot.interpolate_with(to_slot,f)
	p.figure.draw(f)
	project_flare(false)
	drawn=true
	rendered+=1

# The attached flash and its two lights stay on the socket. Smoke,
# glowing bits and ejected brass have already left the muzzle.
var lit:=false
var socket_inverse:=Transform3D.IDENTITY
var flame:=Transform3D.IDENTITY
var glow:=Vector3.ZERO
var fill:=Vector3.ZERO

func flare():
	var fx=p.arms.firelight
	lit=fx.source.visible and fx.weapon==p.weapon
	if not lit:return
	socket_inverse=held.global_transform.affine_inverse()
	flame=fx.source.global_transform
	glow=fx.light.global_position
	fill=fx.bounce.global_position

func project_flare(restore_pose:bool):
	if not lit:return
	var fx=p.arms.firelight
	if restore_pose:
		fx.source.global_transform=flame
		fx.light.global_position=glow
		fx.bounce.global_position=fill
		return
	var pose:=held.global_transform*socket_inverse
	fx.source.global_transform=pose*flame
	fx.light.global_position=pose*glow
	fx.bounce.global_position=pose*fill
