extends "res://geo.gd"
## The short covered way between the courtyard and the river.
const Arch=preload("res://art/barrel_vault.glb")
const Lantern=preload("res://lantern.gd")
const Floor=preload("res://shaders/terrazzo.gdshader")
const HEIGHT:=.072
const RUNOFF:=[
	Vector4(-.79,-4.133,1.56,1.72),Vector4(.96,-3.04,.873,1.68),
	Vector4(-.332,-.319,1.28,1.632),Vector4(.617,1.076,.956,1.429),
	Vector4(.847,4.234,1.36,1.344),Vector4(-1.269,3.126,.967,1.677)]
const MASK:=64
var t
var w
var gear
var parts:Dictionary
var paint:={}
var floor_map:ShaderMaterial
var oscillations:=PackedVector4Array()
var which:=0
var walked:=0
var strikes:=0
var lamps:=[]
var roots:=[]
var booking
var lens:ConcavePolygonShape3D
var housing:ConcavePolygonShape3D
var mirror:Camera3D
var viewport:SubViewport
var water_light:=false
var sheen:=.0

func populate(station):
	t=station
	w=t.w
	gear=t.gear
	name="Галерея касс"
	mats=w.mats
	rng.seed=66564
	crust()
	parts=gear.library(Arch,paint)
	baking=true
	cell_span=Vector3(14.,11.,16.)
	ceiling()
	tiles()
	flush()
	lens=parts.RippleGlass.create_trimesh_shape()
	lens.backface_collision=true
	housing=parts.Lantern.create_trimesh_shape()
	housing.backface_collision=true
	drop(2.289,true)
	drop(-2.289,false)
	booking=preload("res://booking.gd").new()
	add_child(booking)
	booking.populate(self)
	mirror_setup()

func crust():
	paint=t.paint.duplicate()
	paint.gatebrick=t.exterior("216461",.69,{"ceramic":true,"arch_ring":false})
	paint.ivorytile=t.exterior("ddc993",.636,{"ceramic":true,"arch_ring":false})
	paint.ochretile=t.exterior("d89b52",.619,{"ceramic":true,"arch_ring":false})
	paint.sandy=t.exterior("ba9668",.673,{"span":.819})
	paint.frosted=gear.treatments.opal
	floor_map=ShaderMaterial.new()
	floor_map.shader=Floor
	floor_map.resource_name="Мокрый терраццо"
	oscillations.resize(4)
	var props={"quartz":w.quay.Granite,"cement":w.surfaces.BASE[0],"fields":gear.Fields,
		"patina":w.surfaces.Patina,"origin":Vector2(t.HOME.x,t.HOME.z),
		"hollows":PackedVector4Array(RUNOFF),"foot":oscillations,"sunlight":w.sun.global_basis.z}
	for k in props:floor_map.set_shader_parameter(k,props[k])

func ceiling():
	for key in ["Vault","Feed"]:
		prefab(self,parts[key],Vector3.ZERO)
		bullet_mesh(self,parts[key],Vector3.ZERO)
	for z in [-4.431,-1.761,1.764,4.52]:
		var place:=Vector3(.0,.0,z)
		prefab(self,parts.Rib,place)
		bullet_mesh(self,parts.Rib,place)
	for s in [-1,1]:
		walking_block(self,Vector3(s*2.824,1.533,.0),Vector3(.647,3.223,9.757))
	for j in 22:
		var theta:=rng.randf_range(.047,PI-.057)
		if j<12:
			theta=rng.randf_range(.071,.621)
			if j%2==0:theta=PI-theta
		var z:=rng.randf_range(-4.489,4.512)
		var r:=Vector3(cos(theta),sin(theta),.0)
		var n:=-r
		var place:Vector3=Vector3(.0,t.SPRING,z)+r*(t.RADIUS+.036)
		var basis1:=Basis(Vector3.BACK,n.cross(Vector3.BACK),n)
		var length1:=rng.randf_range(.39,2.638)
		var span:=rng.randf_range(.429,1.03)
		prefab(self,parts["Blemish"+str(rng.randi_range(0,3))],place,basis1.get_euler(),Vector3(length1,span,span*span))

func tiles():
	draw_layers=2
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box(self,Vector3(.0,HEIGHT-.097,.012),Vector3(5.486,.194,11.418),floor_map,true)
	for j in [-1,1]:
		var angle:float=j*.168
		var drop_h:=.193 if j==1 else .122
		var length1:=.5*drop_h/tan(absf(angle))
		var z1:float=j*5.709+.012
		var ramp:=pivot(self,Vector3(.0,HEIGHT,z1),Vector3(angle,.0,.0))
		var center:=Vector3(.0,-.071,j*length1/cos(angle))
		box(ramp,center,Vector3(5.484,.142,2.*length1/cos(angle)),floor_map,true)
		var beampos:=Vector3(.0,HEIGHT-.003,z1-.054*j)
		box(self,beampos,Vector3(5.41,.016,.136),paint.oxidized)
	draw_layers=1
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
func inside(world_pos:Vector3)->bool:
	var p:Vector3=world_pos-t.HOME
	return absf(p.x)<2.78 and absf(p.z)<5.711 and absf(p.y-HEIGHT)<.067
func wet(world_pos:Vector3)->bool:
	if not inside(world_pos):return false
	var p:Vector3=world_pos-t.HOME
	for q in RUNOFF:
		var uv:=Vector2((p.x-q.x)/q.z,(p.z-q.y)/q.w)
		if uv.length_squared()<.776:return true
	return false
func pace(world_pos:Vector3,strength:float):
	walked+=1
	var pt:=world_pos+Vector3.UP*.021
	ripple(pt,strength)
	w.game.scatter.splash(pt,5,strength*.5)
func ripple(at:Vector3,strength:float):
	var p:Vector3=at-t.HOME
	oscillations[which]=Vector4(p.x,p.z,.0,strength)
	which=(which+1)%oscillations.size()
func strike(world_pos:Vector3,velocity:Vector3,gun:int):
	if strikes>0 and gun==1 and oscillations[posmod(which-1,4)].z<.012:return
	strikes+=1
	ripple(world_pos,.974)
	w.game.scatter.splash(world_pos-velocity*.031+Vector3.UP*.023,17,1.125)
	w.game.sfx.at("jet"+str(strikes%2),world_pos,-8.7,1.28,5.166)
func drop(z:float,charged:bool):
	var center:=Vector3(.0,t.SPRING+t.RADIUS+.014,z)
	prefab(self,parts.Rose,center)
	bullet_mesh(self,parts.Rose,center)
	var frame:=StaticBody3D.new()
	frame.position=center
	frame.collision_layer=16
	frame.collision_mask=0
	add_child(frame)
	var shape:=CollisionShape3D.new()
	shape.shape=housing
	frame.add_child(shape)
	prefab(frame,parts.Lantern,Vector3.ZERO)
	var light:=Lantern.new()
	frame.add_child(light)
	light.position.y=-1.723
	light.glass_extent=Vector2(.497,.611)
	light.floor_height=t.HOME.y+HEIGHT+.016
	light.output_energy=7.216
	light.glow=5.84
	light.install(w,parts.RippleGlass,lens,lamps.size()+16,charged)
	if charged:
		light.light.spot_range=8.251
		light.light.spot_angle=76.
		light.light.light_color=Color("ffb670")
		light.light.light_volumetric_fog_energy=.84
		light.light.spot_attenuation=1.226
		light.sheet.set_shader_parameter("tint",Color("ffac56"))
	roots.append(frame)
	lamps.append(light)

func mirror_setup():
	for obj in find_children("*","GeometryInstance3D",true,false):
		if obj.layers==1:obj.layers|=MASK|32
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--no-concourse"):return
	viewport=SubViewport.new()
	viewport.size=Vector2i(640,360)
	viewport.gui_disable_input=true
	viewport.handle_input_locally=false
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.positional_shadow_atlas_size=512
	viewport.canvas_cull_mask=0
	add_child(viewport)
	mirror=Camera3D.new()
	mirror.near=.04
	mirror.far=240.
	mirror.cull_mask=MASK
	viewport.add_child(mirror)
	mirror.current=true
	floor_map.set_shader_parameter("mirror_map",viewport.get_texture())
func keep_surface():
	# Show the exit silhouettes in the floor. No surface that samples this
	# texture is included in its own reflection pass.
	for node in [t,w.bridge,w.reeds,w.quay,w.buoy]:
		for obj in node.find_children("*","GeometryInstance3D",true,false):
			if obj.layers&1:obj.layers|=MASK
func _process(_dt:float):
	if not viewport or not w.game.player:return
	var camera:Camera3D=w.game.player.cam
	var pos:=camera.global_position
	var fade:=1.-smoothstep(8.97,16.624,pos.distance_to(t.HOME))
	var on:=fade>.0 and is_visible_in_tree()
	if water_light!=on:
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		water_light=on
		floor_map.set_shader_parameter("gain",fade)
		if on:keep_surface()
	if not on:return
	sheen=fade
	var height:float=t.HOME.y+HEIGHT
	var camera_axes:=camera.global_basis
	var m:=Vector3(1.,-1.,1.)
	var basis1:=Basis(camera_axes.x*m,-camera_axes.y*m,camera_axes.z*m)
	mirror.global_transform=Transform3D(basis1,Vector3(pos.x,2.*height-pos.y,pos.z))
	mirror.fov=camera.fov
	floor_map.set_shader_parameter("gain",fade)
func _physics_process(dt:float):
	if not is_visible_in_tree() or w.game.mode!=w.game.PLAY:return
	var time:float=w.game.elapsed
	for j in oscillations.size():
		var a:=oscillations[j]
		a.z+=dt
		if a.z>1.17:a.w=.0
		oscillations[j]=a
	floor_map.set_shader_parameter("clock",time)
	floor_map.set_shader_parameter("foot",oscillations)
	for j in roots.size():
		var phase:=float(j)*3.747+time
		roots[j].rotation=Vector3(.018*sin(phase*2.121),.17*sin(phase*.557),.036*cos(phase*2.172)+.012*sin(phase*1.178))
