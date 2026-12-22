extends "res://geo.gd"
## Landing three. The new planks sit flush with the stone work.
const Items=preload("res://art/hawser.glb")
const Structure=preload("res://art/pontoon.glb")
const Boards=preload("res://shaders/gangplank.gdshader")
const Wood=preload("res://materials/t25_wharf.png")
const BASE:=Vector3(30.,7.72,-133.63)
const LENGTH:=11.312
var w
var gear
var paint:={}
var parts:Dictionary
var glazes:=[]
var footing:CollisionShape3D
var bitts:=[]
var fall
var paces:=0
var crackles:=0
var settled:=false
var groan:=-1.
var surf:=[]

func populate(world):
	w=world
	gear=world.gear
	name="Третий причал"
	position=BASE
	mats=world.mats
	rng.seed=74319
	coat()
	parts=gear.library(Structure,paint)
	parts.merge(gear.library(Items,paint))
	adjust_faces()
	baking=true
	cell_span=Vector3(26.,14.,26.)
	footing=walking_block(self,Vector3(0,-.116,-5.616),Vector3(4.883,.222,11.413))
	for s in [-1,1]:
		walking_block(self,Vector3(2.396*s,1.1,-5.629),Vector3(.229,3.54,11.549))
	walking_block(self,Vector3(.0,1.16,-10.841),Vector3(5.322,3.523,.251))
	for key in ["Treads","Trestles","Rail","Bindings"]:
		draw_layers=2 if key=="Treads" else 1
		prefab(self,parts[key],Vector3.ZERO)
		bullet_mesh(self,parts[key],Vector3.ZERO)
	draw_layers=1
	bitt(-1.847,-10.413)
	bitt(1.874,-10.473)
	bitt(1.976,-7.737)
	bitt(-1.908,-1.784)
	for key in ["LifeBelt","LifeChest","Hauling"]:
		prefab(self,parts[key],Vector3.ZERO)
		bullet_mesh(self,parts[key],Vector3.ZERO)
	walking_block(self,Vector3(-1.998,.316,-7.732),Vector3(.442,.67,.889))
	walking_block(self,Vector3(-2.024,.588,-6.612),Vector3(.301,.829,.847),Vector3(0.,-.399,.0))
	flush()
	for row in [[0,-2.61,-4.413],[1,2.733,-8.311]]:
		var v=w.game.sfx.source("lapping"+str(row[0]),BASE+Vector3(row[1],-.486,row[2]),-16.8,5.63,46.)
		surf.append(v)
	fall=preload("res://autumn.gd").new()
	fall.name="Наносы"
	add_child(fall)
func coat():
	paint=w.breakwater.paint.duplicate()
	paint.tyre=w.wrecks.handbook.stock.tyre
	paint.locker=gear.finish("locker","63734d",.392,.432,.778,.813,.553,gear.Paint,
		{"gloss":.299,"grain":.881,"break_up":.591})
	for details in [["towline","b69c6a"],["lighttow","e3cda4"]]:
		paint[details[0]]=gear.finish(details[0],details[1],.726,.032,.141,.231,.326,gear.Fabric,
			{"gloss":.122,"grain":.479,"luma":.156,"relief":.00139})
	for details in [["rescue","f2521a"],["chalkstrap","edd3a9"]]:
		paint[details[0]]=gear.finish(details[0],details[1],.389,.034,.468,.376,.59,gear.Paint,
			{"grain":.657,"gloss":.29,"edge_metal":Color("dec695"),"relief":.00241})
	for data in [
		["wharfrust","934528",.811,.548,.78],
		["fastener","5e4d3e",.826,.687,.803],
		["berth","426755",.714,.446,.719],
		["pontoonedge","9b8064",.496,.694,.582]]:
		paint[data[0]]=gear.finish(data[0],data[1],.443,data[3],data[2],data[4],.644,gear.Paint,
			{"gloss":.471,"break_up":.864})
	for orientation in [true,false]:
		for deck in [true,false]:
			var program:=ShaderMaterial.new()
			program.shader=Boards
			var data={"fields":gear.Fields,"north":orientation,"deck":deck,"earlywood":Wood,
				"oak":gear.Wood,"sunlight":w.sun.global_basis.z}
			for key in data:program.set_shader_parameter(key,data[key])
			var name_key:="stave" if orientation else "cedar"
			if deck:glazes.append(program)
			program.resource_name=name_key+("_deck" if deck else "")
			paint[program.resource_name]=program
func adjust_faces():
	var treads:Mesh=parts.Treads
	for i in treads.get_surface_count():
		var surf:=treads.surface_get_material(i)
		if surf==paint.cedar:treads.surface_set_material(i,paint.cedar_deck)
		if surf==paint.stave:treads.surface_set_material(i,paint.stave_deck)
func shine(mirror:Texture2D):
	for pulse in glazes:
		pulse.set_shader_parameter("mirror_map",mirror)
func bitt(x:float,z:float):
	var point:=Vector3(x,.0,z)
	bitts.append(point)
	prefab(self,parts.Bitt,point)
	bullet_mesh(self,parts.Bitt,point)
	walking_block(self,point+Vector3.UP*.243,Vector3(.413,.57,.413))

func crossing(at:Vector3)->bool:
	return absf(at.x-BASE.x)<2.57 and at.z<BASE.z and at.z>BASE.z-LENGTH-.1 and at.y>BASE.y-.26

func load_board(at:Vector3,speed:Vector3):
	paces+=1
	var age:float=w.game.elapsed
	if age<groan:return
	if paces%4==2 or randf()<.218:
		groan=age+1.528
		crackles+=1
		var point:=at+Vector3(rng.randf_range(-.863,.741),-.179,rng.randf_range(-.371,.46))
		w.game.sfx.at("creak"+str(rng.randi_range(0,2)),point,-21.6+speed.length()*.761,rng.randf_range(.913,1.116),2.6)

func grade(p:Vector3)->float:
	if absf(p.x)>2.362 or p.z< -11.311:return -.648
	if p.z>.0:return .001
	if absf(p.x+1.996)<.202 and absf(p.z+7.732)<.446:return .654
	for z in [-.087,-2.015,-4.421,-6.759,-11.232]:
		if absf(p.z-z)<.065:return .012
	return .005

func landing(p:Vector3)->float:
	var space:=get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(p+BASE+Vector3.UP*.096,p+BASE-Vector3.UP*.113,16)
	var mark:=space.intersect_ray(ray)
	if not mark:return grade(p)
	return mark.position.y-BASE.y
func leaf_fall():
	fall.setup(53341,landing,Vector3(.456,.0,-.453),.176)
	fall.carpet.set_shader_parameter("vitality",.817)
	fall.carpet.set_shader_parameter("hue",.131)
	for s in [-1,1]:
		for j in 17:
			var z:=rng.randf_range(-10.875,-.27)
			var x:float=float(s)*rng.randf_range(1.435,2.096)
			var side:=rng.randf_range(.156,.454)
			var n:=rng.randi_range(2,7)
			fall.windrow(Vector3(x,.0,z),Vector2(side,.313),n,.71,-1,.182)
	for j in 81:
		var p:=Vector3(rng.randf_range(-1.672,1.72),.0,rng.randf_range(-11.106,-.179))
		p.y=landing(p)+rng.randf_range(.001,.008)
		fall.settle(p,rng.randf()*TAU,rng.randf_range(.103,.202),rng.randi_range(0,3),rng.randf_range(.29,.855),.03)
	fall.pack()
	fall.floor_height=grade
	fall.scatter(AABB(Vector3(-2.486,.144,-8.31),Vector3(2.911,1.155,8.52)),
			AABB(Vector3(-3.241,-.79,-12.),Vector3(6.72,3.4,14.31)),31,17.,1,.156)
	for obj in fall.get_children():
		obj.layers=2
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func _physics_process(dt:float):
	if not settled:
		settled=true
		leaf_fall()
	if not is_visible_in_tree() or w.game.mode!=w.game.PLAY:return
	var hero=w.game.player
	if hero.position.z< -95.:
		fall.tick(dt,hero.position-BASE,hero.velocity)
