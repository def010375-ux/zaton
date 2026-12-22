extends "res://geo.gd"
## Twin clocks of the river station. Relative +Z is always outwards.
const Wings=preload("res://art/courthouse.glb")
const Sculpt=preload("res://art/river_port.glb")
const Plates=preload("res://graphics/channel_labels.gd")
const Mosaic=preload("res://shaders/terminal.gdshader")
const Fresco=preload("res://materials/t27_cranes.png")
const RenderCoat=preload("res://materials/t28_plaster.png")
const HOME:=Vector3(30.725,7.72,-125.413)
const WATER_END:=5.021
const TOWN_END:=5.098
const RADIUS:=2.717
const SPRING:=3.176
const FIRST_RING:=Vector3(.0,11.187,1.197)
const LAST_HOUR:=18*3600+36*60+20.
var w
var gear
var paint:={}
var parts:Dictionary
var city:Node3D
var river:Node3D
var hands:=[]
var faces:=[]
var elapsed:=.0
var panels:=[]
var bays:=0
var hall

func populate(world):
	w=world
	gear=world.gear
	name=MetroText.t("Речной вокзал","River terminal")
	mats=world.mats
	position=HOME
	rng.seed=210763
	gear.sources.append(Plates)
	finishes()
	parts=gear.library(Sculpt,paint)
	parts.merge(gear.library(Wings,paint))
	city=pivot(self,Vector3.BACK*TOWN_END)
	city.name="На площади"
	river=pivot(self,Vector3.FORWARD*WATER_END,Vector3(.0,PI,.0))
	river.name="У пристани"
	baking=true
	cell_span=Vector3(27.,22.,24.)
	for side in [city,river]:
		arcade(side)
	wings()
	flush()
	for side in [city,river]:
		dial(side)
	hall=preload("res://concourse.gd").new()
	add_child(hall)
	hall.populate(self)
	synchronise(.0)
func exterior(colour:String,loss:float,options:={})->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Mosaic
	var data={"skin":RenderCoat,"mortar":w.surfaces.BASE[0],"tesserae":Fresco,"moss_map":w.surfaces.Moss,
		"patina":w.surfaces.Patina,"fields":gear.Fields,"tint":Color(colour),"damage":loss}
	data.merge(options,true)
	for key in data:mat.set_shader_parameter(key,data[key])
	return mat
func finishes():
	paint=w.quay.paints.duplicate()
	paint.wharftile=exterior("bc6a48",.476,{"span":.63})
	paint.dormer=exterior("aa8061",.539,{"span":.823})
	paint.warmstucco=exterior("fffbee",.816)
	paint.privet=exterior("b1a395",.821)
	paint.chalky=exterior("fffffc",.324)
	paint.cornice=exterior("fff7ec",.618,{"span":2.549})
	paint.tealbrick=exterior("257876",.52,{"ceramic":true})
	paint.west=exterior("ffffff",.751,{"icon":true,"panel":.0})
	paint.east=exterior("ffffff",.786,{"icon":true,"panel":1.})
	for row in [
		["portframe","33605f",.417,.315,.637,.681],["coasttin","776954",.471,.622,.587,.563],
		["sungilt","d7964f",.369,.648,.417,.774],["patinated","497163",.512,.566,.514,.869],
		["letters","eac171",.287,.622,.264,.571],["ironbrace","433a34",.561,.577,.722,.691],
		["oxidized","8e5637",.437,.693,.653,.644],["clockivory","eccfa4",.462,.063,.133,.557],
		["dialedge","a27351",.324,.626,.563,.761],["needles","221d19",.384,.566,.14,.466],
		["redsecond","9f301e",.362,.221,.092,.218]]:
		var brass:bool=row[0] in ["letters","sungilt"]
		var options={"break_up":.541,"gloss":.213,"grain":.423 if brass else .688,"lit":.113 if brass else .0}
		if brass:options.edge_metal=Color("f7c581")
		paint[row[0]]=gear.finish(row[0],row[1],row[2],row[3],row[4],row[5],.986,gear.Paint,options)
func element(parent:Node3D,key:String,at:=Vector3.ZERO,turn:=Vector3.ZERO,hit:=true,size3:=Vector3.ONE):
	prefab(parent,parts[key],at,turn,size3)
	if hit:bullet_mesh(parent,parts[key],at,turn,size3)
func arcade(g:Node3D):
	for part in ["Arcade","Gable","Verandah","Nameplate"]:
		element(g,part)
	element(g,"ClockCase",FIRST_RING)
	for s in [-1,1]:
		var place:=Vector3(s*5.995,5.888,.557)
		var screen:ShaderMaterial=paint.west if s<0 else paint.east
		quad(g,place,Vector2(2.31,9.247),screen)
		panels.append(g.to_global(place))
		walking_block(g,Vector3(s*5.163,3.257,.185),Vector3(4.924,6.712,1.443))
func dial(facade:Node3D,center:=FIRST_RING):
	var mark:MeshInstance3D=gear.label(facade,"portdial",center+Vector3.BACK*.012,2.461,2.461,
			Vector3.ZERO,{"patina":.377,"emission":.142,"sheen":.438})
	faces.append(mark)
	mark.layers=2
	draw_layers=2
	var set_three:=[]
	for key in ["Hours","Minutes","Seconds"]:
		var needle:MeshInstance3D=prefab(facade,parts[key],center)
		set_three.append(needle)
	hands.append(set_three)
	draw_layers=1
func synchronise(time:float):
	elapsed=time
	var seconds:=LAST_HOUR+time
	var tick:=floorf(seconds)
	var t:=clampf(8.44*(seconds-tick),.0,1.)
	var offset:=tick+sin(t*1.814)*1.031
	for trio in hands:
		trio[0].rotation.z=-TAU*fmod(seconds,43200.)/43200.
		trio[1].rotation.z=-TAU*fmod(seconds,3600.)/3600.
		trio[2].rotation.z=-TAU*fmod(offset,60.)/60.
func _physics_process(_dt:float):
	if not is_visible_in_tree() or w.game.mode!=w.game.PLAY:return
	synchronise(w.game.elapsed)

func wings():
	for s in [-1,1]:
		var pen:=7.627
		for i in 4:
			var width:=2.822 if i<3 else 3.021
			var x:float=(pen+width*.5)*s
			var depth:=.0 if i<3 else .367
			var p:=Vector3(x,.0,depth)
			var stretch:=Vector3(width/2.823,1.,1.)
			var side:=Vector3.ZERO
			for floor1 in 3:
				var at:=p+Vector3.UP*(3.186*floor1)
				element(river,"Office",at,side,true,stretch)
				var variant:=rng.randi_range(0,5)
				if i==0 and floor1==0:variant=3 if s==1 else 0
				element(river,"OfficeFrame"+str(variant),at,side,true,stretch)
				bays+=1
			element(river,"Plinth",p,side,true,stretch)
			element(river,"Frieze",p+Vector3.UP*9.558,side,true,stretch)
			if i==3:
				element(river,"EndTrim",p,side,true,stretch)
			pen+=width
		walking_block(river,Vector3(s*13.364,2.799,.258),Vector3(11.654,5.84,.846))
		element(river,"RoofDrain",Vector3(7.938*s,.0,.004))
		element(river,"RoofDrain",Vector3(18.427*s,.0,.356))
	for placement in [
			[-8.75,3.728,.538,1.141,.879],[-11.562,7.049,.541,.876,.879],
			[-14.885,3.486,.54,.814,.641],[9.016,6.902,.539,1.018,.866],
			[13.12,3.526,.539,.826,.763],[15.776,8.94,.539,.497,1.436],
			[9.256,9.862,.631,1.31,1.233],[-9.522,10.99,.379,.542,.72]]:
		var loc:=Vector3(placement[0],placement[1],placement[2])
		var factor:=Vector3(placement[3],placement[4],1.)
		element(river,"WallFall"+str(rng.randi_range(0,3)),loc,Vector3.ZERO,false,factor)
	for q in [[-8.464,10.336,.771],[-13.492,4.244,.733],[-9.193,1.139,.731],
			[7.995,10.511,.828],[9.444,7.489,.687],[12.156,4.346,.72],[16.745,1.129,1.036]]:
		var root:=Vector3(q[0],q[1],q[2])
		element(river,"OurIvy"+str(rng.randi_range(0,2)),root,Vector3.ZERO,false)
