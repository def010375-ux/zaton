extends RefCounted

## The ventral organ is suspended from the skull and drawn up behind
## the mandible. All oscillators use the same local clock as the jaw.
var light:OmniLight3D
var swell:=.0
var heat:=.0
var pitch:=.0
var stretch:=.0
var root:=Vector3.ZERO

func build(rig):
	light=OmniLight3D.new()
	light.name="Подсветка складок"
	light.light_color=Color("ff682e")
	light.light_energy=.0
	light.omni_range=1.032
	light.omni_attenuation=1.14
	light.light_size=.049
	light.light_specular=.034
	light.light_volumetric_fog_energy=.19
	light.distance_fade_enabled=true
	light.distance_fade_begin=12.
	light.distance_fade_length=6.
	light.shadow_enabled=false
	rig.add_child(light)

func deform(rig,cycle:float,opening:float,gape:float,pain:float,life:float):
	var head:Transform3D=rig.pose.Head
	var breath:float=rig.breath
	var hum:=opening*(sin(breath*21.66)+.373*sin(breath*38.1))
	pitch=clampf(gape,.0,1.3)
	stretch=smoothstep(.15,.915,pitch)
	swell=(.044+.043*cycle+.108*opening+.011*hum-.011*pain)*life
	var offset:=Vector3(.003*hum,-.069*stretch-.271*swell,-swell+.061*stretch)
	root=rig.bind_points.Hyoid
	var pivot:Vector3=head*(root-rig.bind_points.Head+offset)
	rig.place(&"Hyoid",pivot,head.basis*Basis(Vector3.RIGHT,-.11*stretch+.027*hum))
	light.position=pivot+head.basis*Vector3(0.,-.127,-.556)
	heat=clampf((.856+.207*cycle+.701*opening+.073*hum+.114*pain)*life,0.,1.87)
	light.light_energy=.093*pow(heat,1.48)
	light.visible=heat>.009
	rig.materials.lure.set_shader_parameter("pulse",Vector3(life,heat,stretch))
