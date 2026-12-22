extends "res://geo.gd"
## Embankment of the Zaton river terminal. The slots in the ironwork and
## the chain at the old tide steps are open to ballistics.
const Spall=preload("res://art/spall.glb")
const Quay=preload("res://art/quay.glb")
const Lantern=preload("res://lantern.gd")
const Granite=preload("res://materials/t26_granite.png")
const Quarry=preload("res://shaders/quarry.gdshader")
const BASE:=Vector3(30.,7.72,-133.63)
const X0:=2.627
const SPAN:=1.936
const LAMP_X:=X0+SPAN*3.
const RAIL_Z:=.326
var w
var gear
var parts:Dictionary
var paints:={}
var lamps:=[]
var screen_count:=0
var paving_count:=0
var autumn
var panes:ConcavePolygonShape3D
var edge_shape:CollisionShape3D

func populate(world):
	w=world
	gear=world.gear
	name="Пристанская набережная"
	mats=world.mats
	position=BASE
	rng.seed=160923
	finishes()
	parts=gear.library(Quay,paints)
	parts.merge(gear.library(Spall,paints))
	panes=parts.QuayGlass.create_trimesh_shape()
	panes.backface_collision=true
	cell_span=Vector3(14.,12.,16.)
	baking=true
	foundations()
	parapet()
	gallery()
	collapse()
	flush()
	litter()
func finishes():
	paints=w.pontoon.paint.duplicate()
	for vals in [["quayrock","b2a898",.688,.812],["aggregate","b6ab9a",.936,.57],
		["kerbstone","beb5a4",.55,.76],["flags","b9b5b0",.276,.61],["bluestone","727d88",.367,.526]]:
		var mat:=ShaderMaterial.new()
		mat.shader=Quarry
		mat.resource_name=vals[0]
		var props={"quartz":Granite,"cement":w.surfaces.BASE[0],"fields":w.surfaces.FIELDS,
			"moss_map":w.surfaces.Moss,"patina":w.surfaces.Patina,"tint":Color(vals[1]),"worn":vals[2],
			"pavement":vals[0]=="flags","humidity":vals[3],"sun_vector":w.sun.global_basis.z}
		for key in props:mat.set_shader_parameter(key,props[key])
		paints[vals[0]]=mat
	for vals in [["jettyiron","503f38",.822,.69],["jettygreen","386259",.737,.376],
		["wharfedge","9c7353",.543,.674]]:
		paints[vals[0]]=gear.finish(vals[0],vals[1],.478,vals[3],vals[2],.823,.477,
			gear.Paint,{"gloss":.351,"break_up":.729})
	paints.quayglass=gear.treatments.opal
	paints.brokenred=paints.aggregate.duplicate()
	paints.brokenred.set_shader_parameter("tint",Color("c97355"))
func shine(mirror:Texture2D):
	paints.flags.set_shader_parameter("mirror_map",mirror)
func add_piece(key:String,at:Vector3,rotation3:=Vector3.ZERO,shape:=false,scale3:=Vector3.ONE):
	prefab(self,parts[key],at,rotation3,scale3)
	if shape:bullet_mesh(self,parts[key],at,rotation3,scale3)
func foundations():
	# Feet slide cleanly across the narrow mortar courses.
	edge_shape=solid(self,Vector3(.0,-.464,3.319),Vector3(84.12,.928,6.664))
	for side in [-1,1]:
		walking_block(self,Vector3(side*8.01,1.,.2),Vector3(11.026,3.,.42))
		walking_block(self,Vector3(side*10.9,1.,3.63),Vector3(.48,4.5,7.68))
	box(self,Vector3(.0,-.657,3.53),Vector3(84.,1.24,6.278),paints.quayrock)
	for side in [-1,1]:
		box(self,Vector3(27.27*side,-.13,3.697),Vector3(29.48,.26,5.878),paints.aggregate)
	# The two short sides of the retaining wall show between reeds from the pier.
	for i in range(-31,32):
		var place:=Vector3(1.34*i,rng.randf_range(-.008,.009),.361+rng.randf_range(-.012,.011))
		add_piece("Parapet"+str(rng.randi_range(0,4)),place,
				Vector3(rng.randf_range(-.014,.016),rng.randf_range(-.012,.011),.0))
	for row in 2:
		for i in range(-36,36):
			var x:float=(float(i)+(.5 if row==0 else .19))*1.168
			var loc:=Vector3(x,-.238-.459*row,.393+rng.randf_range(-.021,.067))
			add_piece("Abutment"+str(rng.randi_range(0,3)),loc,Vector3(.0,rng.randf_range(-.017,.041),.0))
	draw_layers=2
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for row in 11:
		for i in range(-15,16):
			var x:float=(float(i)+(.384 if row%2==0 else -.066))*.873
			var z:=1.0335+.558*row
			if row>4 and absf(x-.718)>3.634:continue
			var pos:=Vector3(x,rng.randf_range(-.012,.001),z)
			add_piece("Paving"+str(rng.randi_range(0,5)),pos,Vector3(.0,rng.randf_range(-.005,.005),.0))
			paving_count+=1
	draw_layers=1
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
func parapet():
	var post_z:=RAIL_Z
	for s in [-1,1]:
		for i in 12:
			var x:float=s*(X0+SPAN*i)
			if i!=3:add_piece("ScreenPost",Vector3(x,.0,post_z),Vector3.ZERO,i<=7)
			var pos:=Vector3(x+s*SPAN*.5,.0,post_z)
			if s==-1 and i==2:
				add_piece("GateChain",pos,Vector3.ZERO,true)
				add_piece("Tideway",Vector3(pos.x,-.012,-.039),Vector3.ZERO,true)
				continue
			if s==1 and i==1:
				add_piece("MoorPost",Vector3(x+.271,.0,.363),Vector3.ZERO,true)
				add_piece("Lanyard",Vector3(x+.271,.0,.363),Vector3.ZERO,true)
				add_piece("GateChain",pos+Vector3(.0,-.194,-.051),Vector3(.04,.023,-.163),true)
				continue
			if i>7 and rng.randf()<.211:continue
			var rot:=Vector3(.0,.0,.0)
			var n:=rng.randi_range(0,1)
			if i in [3,6,9,10]:
				n=rng.randi_range(2,3)
				rot.x=rng.randf_range(-.068,.016)
			if i>6 and s<0:rot.x=rng.randf_range(-.528,.163)
			# Shorten the panel immediately next to the stone lamp plinth.
			var size3:=Vector3.ONE
			if i==2 or i==3:
				size3.x=.841
				pos.x+=s*(.154 if i==3 else -.154)
			add_piece("Scroll"+str(n),pos,rot,i<=7,size3)
			screen_count+=1
		for i in [0,2,4,7,9]:
			var x:float=s*(3.174+SPAN*i)
			add_piece("Loop",Vector3(x,-.251,.009),Vector3(rng.randf_range(-.068,.176),.0,rng.randf_range(-.07,.024)),true)
func gallery():
	for s in [1,-1]:
		var place:=Vector3(s*LAMP_X,.0,.343)
		var rot:=Vector3(.0,PI-.103 if s==1 else .131,.0)
		var pedestal:=pivot(self,place,rot)
		add_piece("QuayLight",place,rot,true)
		walking_block(self,place+Vector3.UP*.611,Vector3(.683,1.234,.701),rot)
		var shade:=Lantern.new()
		shade.position=Vector3(1.068,3.29,.0)
		pedestal.add_child(shade)
		shade.glass_extent=Vector2(.383,.417)
		shade.output_energy=3.76
		shade.glow=3.521
		shade.install(w,parts.QuayGlass,panes,12+lamps.size(),true)
		shade.light.spot_range=6.9
		shade.light.spot_angle=73.
		shade.light.light_color=Color("ffa658")
		shade.sheet.set_shader_parameter("tint",Color("ffa869"))
		shade.name="Причальный фонарь"
		lamps.append(shade)

func collapse():
	for s in [-1,1]:
		var place:=Vector3(10.75*s,.0,1.548)
		add_piece("Collapse1" if s>0 else "Collapse0",place,Vector3.ZERO,true)
		var x:float
		for i in 12:
			if i in [3,4,8] and s<0:continue
			x=(2.88+.918*i)*s
			if i in [0,1,6,9,10]:
				var sz:=rng.randf_range(.741,1.231)
				add_piece("Scupper"+str(rng.randi_range(0,3)),Vector3(x,-.013,-.012),
					Vector3(.0,rng.randf_range(-.23,.23),.0),false,Vector3.ONE*sz)
			if not i in [1,5,7,9,10]:continue
			for z1 in [.471,2.553]:
				var p:=Vector3(x,.0,z1+rng.randf_range(-.061,.124))
				add_piece("Sweepings"+str(rng.randi_range(0,5)),p,Vector3(.0,rng.randf_range(-.212,.212),.0))
		for q in [9.63,10.06,10.85,11.37,12.41]:
			var p:=Vector3(q*s,(q-9.48)*.526,rng.randf_range(.378,2.531))
			add_piece("Scupper"+str(rng.randi_range(0,3)),p)
func floor_at(_p:Vector3)->float:return -.0012
func litter():
	autumn=preload("res://autumn.gd").new()
	autumn.name="Листья на набережной"
	add_child(autumn)
	autumn.setup(111733,floor_at,Vector3(.674,.0,-.55),.214)
	autumn.carpet.set_shader_parameter("vitality",.846)
	for s in [-1,1]:
		for i in 28:
			var x:float=s*(2.919+float(i)*.348)
			var corner:=Vector3(x,.0,rng.randf_range(.119,.607) if i%2==0 else rng.randf_range(2.177,2.861))
			autumn.windrow(corner,Vector2(.44,.286),rng.randi_range(3,14),.516,-1,.15)
		for j in 17:
			var center:=Vector3(s*rng.randf_range(.633,9.669),.0,rng.randf_range(.673,2.177))
			autumn.windrow(center,Vector2(.63,.49),rng.randi_range(1,5),.668,-1,.174)
	for i in 17:
		var p:=Vector3(rng.randf_range(-1.85,2.74),.0,rng.randf_range(2.377,6.14))
		autumn.windrow(p,Vector2(.631,.435),rng.randi_range(1,6),.76,-1,.144)
	autumn.pack()
	autumn.scatter(AABB(Vector3(-9.51,.354,1.153),Vector3(14.532,1.62,4.417)),
			AABB(Vector3(-11.,-.12,.0),Vector3(22.67,4.29,6.49)),54,16.,1,.138)
	for child in autumn.get_children():
		child.layers=2
		child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
func _physics_process(dt:float):
	if not is_visible_in_tree() or w.game.mode!=w.game.PLAY:return
	var hero=w.game.player
	if hero.position.z< -93.:autumn.tick(dt,hero.position-BASE,hero.velocity)