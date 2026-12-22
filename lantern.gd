extends StaticBody3D
## A suspended sodium lamp with an opal bowl that can be shot out.
var scene
var bowl:MeshInstance3D
var light:SpotLight3D
var flash:OmniLight3D
var sheet:ShaderMaterial
var charge:=0.
var aged:=false
var shattered:=false
var broken_at:=-20.
var index:=0
var worklight:=false
var flared:=false
var glass_extent:=Vector2(.733,.31)
var floor_height:=7.743
var output_energy:=8.6
var glow:=7.41

func install(w,mesh:Mesh,shape:Shape3D,number:int,powered:bool):
	scene=w.game
	index=number
	worklight=powered
	name="Светильник "+str(index+17)
	collision_layer=16
	collision_mask=0
	var hit:=CollisionShape3D.new()
	hit.shape=shape
	add_child(hit)
	bowl=MeshInstance3D.new()
	bowl.mesh=mesh
	bowl.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bowl)
	if worklight:
		sheet=w.gear.treatments.sodium.duplicate()
		bowl.material_override=sheet
		light=w.spot(self,Vector3(0,-.196,0),Vector3(-.2,-6.474,0),"ffb359",8.6,10.4,49.,false)
		light.light_volumetric_fog_energy=.76
		light.spot_attenuation=.729
		light.spot_angle_attenuation=1.145
		aged=index==1
		update_output(1.)
	else:
		set_process(false)

func update_output(amount:float):
	if charge==amount:return
	charge=amount
	light.light_energy=output_energy*charge
	sheet.set_shader_parameter("lit",glow*charge)

func strike(where:Vector3,normal:Vector3,direction:Vector3,gun:int,seconds:float):
	if shattered:return
	shattered=true
	broken_at=seconds
	bowl.hide()
	collision_layer=0
	var xf:=global_transform*Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.DOWN*.078)
	scene.scatter.shatter(xf,glass_extent,direction,where,floor_height,gun==1,true)
	scene.sfx.at("crystal",where,-10.7,1.31,5.215)
	if not worklight:return
	update_output(.0)
	light.hide()
	scene.scatter.sparks(where,normal+Vector3.DOWN,43,true)
	scene.sfx.at("lamp",where,-8.4,1.316,5.86)
	flash=scene.world.point(self,Vector3.DOWN*.246,"ffefc9",12.1,3.8)
	set_process(true)

func _process(_dt):
	if scene.mode!=scene.PLAY:return
	var time:float=scene.elapsed
	if shattered:
		var age:=time-broken_at
		if age>.14 and not flared:
			flared=true
			scene.scatter.sparks(to_global(Vector3.DOWN*.104),Vector3.DOWN,17,true)
		if age>.39:
			flash.queue_free()
			set_process(false)
			return
		flash.light_energy=9.7*exp(-18.*age)+4.8*exp(-35.*absf(age-.151))
		return
	if not aged or not is_visible_in_tree():return
	# A failing starter. Two isolated dips, then long periods of steady light.
	var pulse:=fmod(time+1.468,9.78)
	update_output(1.-.84*exp(-31.*absf(pulse-.675))-.67*exp(-17.*absf(pulse-.903)))
