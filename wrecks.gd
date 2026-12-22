extends "res://geo.gd"
## Civilian wrecks along the two streets. The shot mask follows the actual
## pressed panels, openings and hinges. Wheels and body block the walking path.
const Car=preload("res://graphics/automobile.gd")
const Pane=preload("res://vehicle_pane.gd")
const Joint=preload("res://vehicle_joint.gd")
const Target=preload("res://strikable.gd")
const LEVEL:=7.72
const Tags=preload("res://graphics/registration.gd")
const Cavity=preload("res://shaders/contact_patch.gdshader")
var w
var game
var handbook
var fleet:=[]
var hero:Node3D
var shutters:={}
var panes:={}
var lamps:={}
var breaks:=0
var mirror_cords:=[]
var underbody:ShaderMaterial
var litter
var sown:=false

func populate(world):
	w=world
	game=w.game
	mats=w.mats
	w.gear.sources.append(Tags)
	underbody=ShaderMaterial.new()
	underbody.shader=Cavity
	underbody.set_shader_parameter("fields",w.gear.Fields)
	litter=preload("res://autumn.gd").new()
	add_child(litter)
	litter.setup(180713,ground,Vector3(-1.168,.0,.271),.34)
	handbook=preload("res://motorpool.gd").new(w.gear)
	baking=true
	cell_span=Vector3(32,32,32)
	rng.seed=430599
	car(Vector3(48.37,.0,-47.54),PI+.463,"sand",.0,.084,.0,1)
	hero=car(Vector3(41.173,.0,-56.983),PI-.161,"azur",.431,.609,.014,0)
	car(Vector3(53.791,.0,-66.482),.312,"maroon",.0,.057,.52,3)
	car(Vector3(55.57,.0,-56.229),-.667,"smoke",.222,.0,.0,2)
	car(Vector3(26.321,.0,-88.936),PI-.127,"olive",.045,.394,.0,1)
	car(Vector3(34.918,.0,-95.835),-2.216,"maroon",.219,.0,.0,0)
	car(Vector3(26.857,.0,-109.393),-2.891,"azur",.0,.016,.43,3)
	car(Vector3(40.544,.0,-113.711),-.931,"sand",.0,.0,.0,1)
	flush()
	litter.pack()
	sown=true

func car(where:Vector3,yaw:float,skin:String,raised:float,door:float,boot:float,damage:int):
	var g:=pivot(self,where+Vector3.UP*(LEVEL-.007),Vector3(.0,yaw,.0))
	g.name="ЗТ "+str(41+fleet.size())
	fleet.append(g)
	shutters[g]={}
	panes[g]={}
	lamps[g]={}
	var body:Dictionary=handbook.bodies[skin]
	walking_block(g,Vector3(.0,.484,-.011),Vector3(1.69,.783,4.157))
	walking_block(g,Vector3(.0,1.083,.113),Vector3(1.486,.567,1.713))
	for key in ["Skirts","Nose","Stern","Greenhouse","Bumper","Tailbar"]:
		piece(g,body[key])
	piece(g,handbook.parts.Axles)
	# Body and rim are the main shadow casters. The cabin is in the shade.
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for key in ["Vinyl","DriverPanel"]:
		piece(g,handbook.cabin[key])
	var charm:=pivot(g,Vector3(.0,1.276,-.506))
	var toy:=MeshInstance3D.new()
	toy.mesh=handbook.cabin.LifeRing
	toy.position=-charm.position
	toy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	toy.visibility_range_end=19.
	charm.add_child(toy)
	mirror_cords.append(charm)
	if raised>.01:
		piece(g,handbook.parts.BonnetSpace,Vector3(.0,-.076,.0))
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if skin=="azur":
		for side in [-1,1]:
			var p:=Vector3(.714*side,.0,-1.826)
			box(g,p+Vector3.UP*.647,Vector3(.171,.211,.237),"conduit")
	var cover=joint(g,body.HoodBent if raised>.0 else body.Hood,Car.HOOD,Vector3.RIGHT,raised,1.,true)
	shutters[g]["hood"]=cover
	if raised>.14:
		cover.strut=MeshInstance3D.new()
		var end:Vector3=Car.HOOD+cover.basis*Vector3(.599,-.108,-.941)
		var a:=Vector3(.533,.741,-1.929)
		var pin:=CylinderMesh.new()
		pin.top_radius=.009
		pin.bottom_radius=.009
		pin.height=a.distance_to(end)
		pin.radial_segments=7
		cover.strut.mesh=pin
		cover.strut.material_override=mats.rust
		g.add_child(cover.strut)
		cover.strut.position=a.lerp(end,.5)
		cover.strut.basis=axial(a,end)
	shutters[g]["boot"]=joint(g,body.BootBent if boot>.18 else body.Boot,Car.BOOT,Vector3.RIGHT,boot,-1.,true)
	if boot>.16:
		box(g,Vector3(-.263,.479,1.513),Vector3(.621,.301,.451),"wood",false,Vector3(.031,-.331,.012))
		box(g,Vector3(.317,.459,1.666),Vector3(.426,.226,.416),"iron",false,Vector3(.0,.126,.041))
	for side in [-1,1]:
		var tag:="Left" if side<0 else "Right"
		var spread:float=door if side<0 else (.237 if damage==2 else .0)
		var wing=joint(g,body.Driver if side<0 else body.Passenger,Car.LEFT if side<0 else Car.RIGHT,Vector3.UP,spread,float(side),false)
		wing.walking_panel()
		shutters[g][tag]=wing
		front_lamp(g,body,side,side==1 if skin=="azur" else damage>1 or skin=="smoke")
		for i in 2:
			var flat:bool=(side<0 and i==0) or (i+damage==3)
			var pos:=Vector3(side*.723,.246 if flat else .276,Car.AXLES[i])
			var rot:=Vector3(.0,(PI if side<0 else .0)+(-.132 if i==0 else .0),.0)
			piece(g,handbook.parts.Flat if flat else handbook.parts.Wheel,pos,rot)
	var damage_set:Array=[
		[.49,.0,.882,.213,.982,.433],
		[.0,.0,.412,.0,.36,.0],
		[.92,.563,.9,.381,.96,.186],
		[.0,.381,.0,.923,.0,.563]
	][damage]
	var count:=0
	for key in Car.WINDOWS:
		var parent=g
		if key=="FrontLeft":parent=shutters[g].Left
		elif key=="FrontRight":parent=shutters[g].Right
		var glass=Pane.new()
		parent.add_child(glass)
		glass.install(game,Car.WINDOWS[key],handbook.window(damage_set[count],rng.randf_range(-.21,1.114)),LEVEL+.016)
		panes[g][key]=glass
		count+=1
	age_vehicle(g,raised)
	return g

func piece(g:Node3D,mesh:Mesh,at:=Vector3.ZERO,turn:=Vector3.ZERO):
	prefab(g,mesh,at,turn)
	bullet_mesh(g,mesh,at,turn)

func joint(g:Node3D,mesh:Mesh,where:Vector3,axis:Vector3,angle:float,dir:float,heavy:bool):
	var hinge=Joint.new()
	g.add_child(hinge)
	if not detailed_shapes.has(mesh):
		var bound:ConcavePolygonShape3D=mesh.create_trimesh_shape()
		bound.backface_collision=true
		detailed_shapes[mesh]=bound
	hinge.install(game,mesh,detailed_shapes[mesh],where,axis,angle,dir,heavy)
	return hinge

func front_lamp(g:Node3D,body:Dictionary,side:int,broken:bool):
	var target=Target.new()
	g.add_child(target)
	target.position=Vector3(Car.EYE.x*side,Car.EYE.y,Car.EYE.z)
	target.collision_layer=0 if broken else 16
	target.collision_mask=0
	var obj:=MeshInstance3D.new()
	obj.mesh=body.Chipped if broken else body.Eye
	target.add_child(obj)
	if not broken:
		target.cylinder(Vector3(0,0,-.068),.113,.028,Vector3(PI*.5,0,0))
		target.struck.connect(lens_hit.bind(target,obj,body.Chipped))
	lamps[g][side]=target

func lens_hit(at:Vector3,_normal:Vector3,direction:Vector3,gun:int,target:StaticBody3D,glass:MeshInstance3D,rim:Mesh):
	if target.collision_layer==0:return
	breaks+=1
	target.collision_layer=0
	glass.mesh=rim
	game.sfx.at("crystal",at,-13.7,1.518,2.7)
	game.scatter.shatter(target.global_transform,Vector2(.146,.146),direction,at,LEVEL+.021,gun==1,true)

var time:=.0
func _physics_process(dt:float):
	if not is_visible_in_tree() or game.mode!=game.PLAY:return
	time+=dt
	if sown:litter.tick(dt,game.player.position,game.player.velocity)
	for i in mirror_cords.size():
		var node:Node3D=mirror_cords[i]
		var phase:=time*2.458+i*3.89
		node.rotation.x=.021*sin(phase)+.013*sin(1.767*phase)
		node.rotation.z=.034*cos(phase*1.117)


func ground(where:Vector3)->float:
	return w.street.grade(where)+.008

func age_vehicle(g:Node3D,raised:float):
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw_layers=2
	quad(g,Vector3(.0,.018,.0),Vector2(2.84,5.78),underbody,Vector3(-PI*.5,.0,.0))
	draw_layers=1
	max_range=31.
	var ink:Material=w.gear.print_material("reg"+str(fleet.size()),{"patina":.543,"tears":.38,"sheen":.51})
	quad(g,Vector3(.0,.453,-2.211),Vector2(.426,.106),ink,Vector3(.0,PI,.0))
	quad(g,Vector3(.0,.589,2.202),Vector2(.423,.104),ink)
	if fleet.size()%3==2:
		var permit:Material=w.gear.print_material("lot_card",{"tears":.431,"patina":.319})
		quad(g,Vector3(.598,.903,-.849),Vector2(.119,.081),permit,Vector3(-1.164,.211,.0))
	if raised>.09:
		var volts:Material=w.gear.print_material("dangerbat",{"tears":.316,"patina":.577})
		quad(g,Vector3(-.518,.725,-1.64),Vector2(.201,.054),volts,Vector3(-PI*.5,.0,PI))
	max_range=.0
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var r:RandomNumberGenerator=litter.rng
	for wheel in Car.AXLES:
		for side in [-1,1]:
			var foot:=g.to_global(Vector3(side*.892,.0,wheel-.162))
			litter.windrow(foot,Vector2(.368,.511),r.randi_range(27,59),.351,2,.119)
	for j in 17:
		var foot:=g.to_global(Vector3(r.randf_range(-.971,.936),.0,r.randf_range(-2.127,2.016)))
		litter.windrow(foot,Vector2(.447,.483),r.randi_range(3,14),.397,1,.144)
	for j in range(43):
		var place:=Vector3(r.randf_range(-.714,.711),r.randf_range(.913,.928),r.randf_range(-.974,-.891))
		var beneath:=g.to_global(place)
		litter.settle(beneath,r.randf()*TAU,r.randf_range(.054,.133),r.randi_range(0,3),
			r.randf_range(.236,.824),r.randf_range(-.27,.231),r.randf_range(-.34,.317))
	for j in 19:
		var x:float=r.randf_range(-.642,.641)
		var z:float=r.randf_range(-.431,.674)
		var y:float=1.347+.083*pow(maxf(.0,1.-x*x/.451),.49)*pow(maxf(.0,1.-pow((z-.134)/.609,2)),.34)
		var place:=g.to_global(Vector3(x,y+.005,z))
		litter.settle(place,r.randf()*TAU,r.randf_range(.058,.136),r.randi_range(0,3),
			r.randf_range(.317,.821),r.randf_range(-.054,.062),r.randf_range(-.07,.116))
