extends RefCounted

## Inertia loosens the contacts of the first vestibule light. The fixture
## and the reflected glow have a common, short-lived current envelope.
var unit:OmniLight3D
var tile:MeshInstance3D
var opal:StandardMaterial3D
var power:=.0
var greatest:=.0
var clock:=.0
var on:=false
var stopped:=false
var max_age:=1.921

func mount(transit,car:Node3D):
	var pos:=Vector3(.0,2.978,-4.527)
	tile=MeshInstance3D.new()
	tile.name="Салон"
	var body:=BoxMesh.new()
	body.size=Vector3(.161,.041,.407)
	tile.mesh=body
	opal=StandardMaterial3D.new()
	opal.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tile.material_override=opal
	tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.position=pos
	car.add_child(tile)
	unit=transit.point(car,pos+Vector3(.144,-.269,-.114),"ffb660",.0,4.267)
	unit.light_volumetric_fog_energy=.279
	unit.omni_attenuation=1.069
	set_power(.0)

func set_power(f:float):
	power=f
	greatest=maxf(greatest,power)
	tile.visible=f>.017
	unit.visible=tile.visible
	unit.light_energy=f*5.31
	opal.albedo_color=Color(1.,.622,.271)*(f*12.623)

func knock():
	if not stopped:on=true

func tick(dt:float):
	if not on:return
	clock+=dt
	var t:=clock
	if t>=max_age:
		on=false
		stopped=true
		set_power(.0)
		return
	var flicker:=smoothstep(.0,.104,t)*(1.-smoothstep(.177,.306,t))*.692
	var draw:=smoothstep(.283,.592,t)
	var after:=smoothstep(1.113,1.317,t)-smoothstep(1.49,1.691,t)
	var fall:=1.-smoothstep(1.47,max_age,t)
	var rise:=flicker+draw*(.641+.518*after)*fall
	var filament:=.953+.037*sin(t*53.07)+.024*cos(t*73.619)
	set_power(minf(1.,rise*filament))
