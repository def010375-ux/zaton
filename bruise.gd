extends ColorRect

## The print is determined once from the contact. The notch over it carries
## the ground-plane azimuth as a separate, briefly moving indication.
const Sheet=preload("res://materials/spindrift.png")
const Mist=preload("res://materials/fields.png")
const Film=preload("res://shaders/bruise.gdshader")
var shader:=ShaderMaterial.new()
var game
var serial:=0
var splashes:=0
var at:=Vector2.UP
var signal_dir:=Vector2.UP
var attacker:=Vector3.ZERO
var roll:=Vector2.ZERO
var flip:=1.
var power:=.0
var pulse:=.0
var weight:=.0
var bite:=.0
var age:=.0

func setup(context):
	game=context
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	shader.shader=Film
	shader.set_shader_parameter("splash",Sheet)
	shader.set_shader_parameter("mist",Mist)
	material=shader
	# Draw a transparent pass behind the loading plate to prime the pipeline.
	visible=game.loading

func begin(r,p):
	serial=r.hits
	splashes+=1
	attacker=r.threat
	power=clampf(float(r.scale)*(.953+.108*(1.-p.hp*.01)),.0,1.057)
	at=Vector2(r.incoming.x,r.incoming.z).normalized()
	var angle:float=clampf((.278*r.contact.x-.252*r.side)*absf(at.y),-.372,.372)
	at=at.rotated(-signf(at.y)*angle)
	flip=-1. if r.side>.0 else 1.
	bite=1. if r.bite else .0
	# The drops are repeatable in tests and never consume gameplay entropy.
	roll=Vector2(1.712*sin(serial*21.59),cos(serial*7.143))
	shader.set_shader_parameter("print_side",at)
	shader.set_shader_parameter("spin",roll)

func step():
	var p=game.player
	var r=p.stagger
	if r.hits!=serial:begin(r,p)
	var recent:bool=p.wound>.0 and r.age<1.084 and serial>0
	age=r.age
	weight=power if recent else .0
	pulse=p.vitals.pulse
	visible=(game.mode==game.PLAY or game.mode==game.PAUSE) and (weight>.0 or pulse>.001) and not game.boarding.active
	if not visible:return
	var ray:Vector3=p.global_basis.inverse()*(attacker-p.global_position)
	var v:=Vector2(ray.x,ray.z)
	if v.length_squared()>.045:signal_dir=v.normalized()
	shader.set_shader_parameter("compass",signal_dir)
	shader.set_shader_parameter("event",Vector4(age,weight,flip,bite))
	shader.set_shader_parameter("pulse",pulse)
