extends "res://geo.gd"
## Closed ticket office, dispatcher, left luggage, and four passenger benches.
const Seats=preload("res://art/waiting.glb")
const Counter=preload("res://art/counters.glb")
const Pane=preload("res://vehicle_pane.gd")
const Signs=preload("res://graphics/booking_labels.gd")
const SIDE:=2.673
const SEAT:=2.258
var hall
var w
var gear
var paint:={}
var parts:Dictionary
var benches:=[]
var panes:=[]
var desks:=[]
var case_root:Node3D
var desk:Node3D
var clock:Node3D
var chart:MeshInstance3D
var timetable:MeshInstance3D
var drift
var crane
var slip:MeshInstance3D
var turning:=.0
var crossed:=false

func populate(passage):
	hall=passage
	w=hall.w
	gear=hall.gear
	name="Билетные кассы"
	mats=w.mats
	position.y=hall.HEIGHT
	rng.seed=515519
	gear.sources.append(Signs)
	materials()
	parts=gear.library(Seats,paint)
	parts.merge(gear.library(Counter,paint))
	baking=true
	cell_span=Vector3(10.,10.,15.)
	for side in [-1,1]:
		var station:=pivot(self,Vector3(SIDE*side,.0,.0),Vector3(.0,-PI*.5*side,.0))
		window_bay(station,side)
		for j in [-1,1]:
			var seat:=pivot(self,Vector3(SEAT*side,.0,3.083*j),Vector3(.0,-PI*.5*side,.0))
			var damaged:bool=(side>0 and j<0) or (side<0 and j<0)
			seat.name="Скамья"+str(benches.size()+1)
			decorate(seat,"Bench1" if damaged else "Bench0")
			walking_block(seat,Vector3(.0,.459,-.068),Vector3(1.817,.971,.633))
			benches.append(seat)
	case_root=pivot(self,Vector3(-1.793,.0,3.438),Vector3(.0,1.336,.0))
	case_root.name="Багаж № 65"
	decorate(case_root,"Luggage")
	walking_block(case_root,Vector3(.0,.207,.0),Vector3(.662,.451,.238))
	gear.label(case_root,"consigned",Vector3(.169,.275,.1237),.107,.159,Vector3(.0,.0,.378),
		{"patina":.432,"emission":.118,"sheen":.67})
	posters()
	flush()
	hall.t.dial(clock,Vector3.ZERO)
	litter()
	crane=preload("res://paper_crane.gd").new()
	desk.add_child(crane)
	crane.name="Журавлик"
	crane.position=Vector3(.391,1.036,.461)
	crane.make()

func materials():
	paint=hall.paint.duplicate()
	for q in [["seatwood","705139"],["wornslat","906443"],["walnut","372b22"],["panelling","503a2e"],["nicks","6f5138"]]:
		paint[q[0]]=gear.finish(q[0],q[1],.421,.032,.088,.506,1.267,gear.Wood,
			{"grain":.732,"edge_metal":Color("bb9167"),"luma":.113,"break_up":.541,"gloss":.567})
	for q in [["cowhide","543327"],["russet","834c2c"]]:
		paint[q[0]]=gear.finish(q[0],q[1],.556,.029,.012,.648,.462,gear.Leather,
			{"grain":.751,"edge_metal":Color("ba824d"),"gloss":.421})
	for q in [["benchiron","4b4038",.472,.623,.811,.757],["tarnish","c9934b",.334,.611,.367,.753],
			["luggage","625446",.368,.562,.498,.752]]:
		var brass:bool=q[0]=="tarnish"
		paint[q[0]]=gear.finish(q[0],q[1],q[2],q[3],q[4],q[5],.864,gear.Bluing,
			{"grain":.572,"break_up":.462,"edge_metal":Color("f7c37a" if brass else "c3ab8b")})

func decorate(parent:Node3D,key:String):
	prefab(parent,parts[key],Vector3.ZERO)
	bullet_mesh(parent,parts[key],Vector3.ZERO)
func window_bay(root:Node3D,side:int):
	var left:=side<0
	root.name="Касса" if left else "Справочная"
	desks.append(root)
	decorate(root,"WindowBay0" if left else "WindowBay1")
	walking_block(root,Vector3(.0,1.22,.184),Vector3(3.21,2.562,.351))
	if left:
		desk=root
		decorate(root,"Till")
		walking_block(root,Vector3(.0,.859,.461),Vector3(1.286,.451,.179))
		clock=pivot(root,Vector3(-1.222,2.852,.274))
		clock.scale=Vector3.ONE*.148
		clock.name="Малые часы"
		var body:Mesh=hall.t.parts.ClockCase
		prefab(clock,body,Vector3.ZERO)
		bullet_mesh(root,body,clock.position,Vector3.ZERO,clock.scale)
	for index in 6:
		var x:float=(index-2.5)*.504
		for row in 2:
			if row==0 and left and index in [2,3]: continue
			var y:=1.52 if row==0 else 2.242
			var size:=Vector2(.422,.946 if row==0 else .306)
			var damage:float=rng.randf_range(.819,1.189)
			if row>0 and index in [0,4]:damage=.0
			if not left and index==3 and row==0:damage=.0
			if left and index==1 and row==0:damage=.328
			if not left and index==4 and row==0:damage=.664
			if row==0 and ((left and index==4) or (not left and index==1)):continue
			var material1:ShaderMaterial=w.wrecks.handbook.window(damage,rng.randf_range(.0,3.5))
			material1.set_shader_parameter("glass",Color("7c888b"))
			material1.set_shader_parameter("dirtiness",.377)
			material1.set_shader_parameter("frost",.592)
			var sheet:=Pane.new()
			root.add_child(sheet)
			var pts:=[]
			for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				pts.append(Vector3(x+uv.x*.5*size.x,y+uv.y*.5*size.y,.254))
			sheet.install(w.game,pts,material1,hall.t.HOME.y+hall.HEIGHT+.006,true)
			panes.append(sheet)


func enamel(root:Node3D,key:String,at:Vector3,wid:float,h:float,tilt:=.0):
	var sign:=pivot(root,at,Vector3(.0,.0,tilt))
	box(sign,Vector3.ZERO,Vector3(wid+.012,h+.011,.024),paint.benchiron,true)
	gear.label(sign,key,Vector3.BACK*.0127,wid,h,Vector3.ZERO,{"patina":.557,"emission":.087})
	for s in [-1,1]:
		for t in [-1,1]:
			var p:=Vector3(s*(wid*.5-.021),t*(h*.5-.019),.016)
			rod(sign,p-Vector3.BACK*.025,p+Vector3.BACK*.002,.0073,paint.tarnish,8)

func sheet(root:Node3D,key:String,at:Vector3,width:float,height:float,tilt:float,wear:float)->MeshInstance3D:
	var base:=pivot(root,at,Vector3(.0,.0,tilt))
	var mark:=MeshInstance3D.new()
	mark.mesh=gear.leaflet_mesh(Vector2(width,height),rng.randf()*3.28,width*.059)
	mark.material_override=gear.print_material(key,{"patina":.38,"emission":.11,"tears":wear,"sheen":.73})
	mark.rotation.x=PI*.5
	base.add_child(mark)
	for s in [-1,1]:
		for t in [-1,1]:
			var p:=Vector3(s*(width*.5-.049),t*(height*.5-.041),.029)
			rod(base,p-Vector3.BACK*.035,p+Vector3.BACK*.023,.009,paint.benchiron,8)
			rod(base,p+Vector3.BACK*.022,p+Vector3.BACK*.031,.014,paint.tarnish,9)
	return mark

func posters():
	enamel(desk,"port_arrow",Vector3(.225,2.833,.27),2.051,.339,-.003)
	enamel(desks[1],"tohome",Vector3(.019,2.852,.274),1.914,.321,.017)
	enamel(desk,"cashdesk",Vector3(.0,2.246,.331),.813,.189)
	enamel(desks[1],"controlroom",Vector3(.0,2.246,.336),1.122,.179)
	enamel(desk,"closed",Vector3(-.119,1.444,.412),.582,.145,-.143)
	var post:=Vector3(-.026,1.871,.385)
	for s in [-1,1]:
		var hang:=Vector3(-.119,1.444,.411)+Vector3(.206*s,.074,.0).rotated(Vector3.BACK,-.143)
		rod(desk,hang,post,.002,paint.benchiron,6)
	timetable=sheet(desk,"dispatch",Vector3(-2.528,1.824,.017),.735,1.056,.063,.318)
	chart=sheet(desks[1],"basin",Vector3(3.068,1.864,.013),1.177,1.451,-.079,.632)
	sheet(desks[1],"dispatch",Vector3(-2.476,1.641,.019),.454,.643,-.04,.617)


func level(_p:Vector3)->float:
	return .0
func litter():
	drift=preload("res://autumn.gd").new()
	drift.name="От сквозняка"
	add_child(drift)
	drift.setup(841745,level,Vector3(-.174,.0,.673),.048)
	drift.carpet.set_shader_parameter("vitality",.841)
	for s in [-1,1]:
		for j in 17:
			var x:float=rng.randf_range(1.663,2.614)*s
			var z:=rng.randf_range(-5.177,5.25)
			drift.windrow(Vector3(x,.0,z),Vector2(.287,.474),rng.randi_range(2,9),.684,-1,.176)
	for j in 81:
		var xyz:=Vector3(rng.randf_range(-2.083,2.183),rng.randf_range(.0015,.008),rng.randf_range(-5.526,5.526))
		drift.settle(xyz,rng.randf()*TAU,rng.randf_range(.109,.182),rng.randi_range(0,3),rng.randf_range(.313,.786),.027)
	for bench in benches:
		for j in 4:
			var x:=rng.randf_range(-.748,.71)
			var z:=rng.randf_range(-.053,.23)
			var top:=.451-.012*sin((z+.211)*PI/.422)
			drift.settle(to_local(bench.to_global(Vector3(x,top,z))),rng.randf()*TAU,rng.randf_range(.127,.207),rng.randi_range(0,3),.762,.081)
	drift.pack()
	drift.scatter(AABB(Vector3(-1.874,.253,-5.631),Vector3(3.683,.885,8.845)),AABB(Vector3(-2.643,-.172,-6.18),Vector3(5.166,2.214,12.112)),27,14.,1,.174)
	for obj in drift.get_children():
		obj.layers=2
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in range(5):
		var place:Vector3=[Vector3(-.679,.002,3.719),Vector3(-1.526,.004,3.021),Vector3(-1.388,.006,-.342),Vector3(1.593,.003,-2.636),Vector3(.456,.002,-4.41)][j]
		var notice:=MeshInstance3D.new()
		notice.position=place
		notice.rotation.y=rng.randf_range(-2.313,2.983)
		notice.mesh=gear.leaflet_mesh(Vector2(.231,.309)*(1.323 if j==0 else .884),rng.randf()*3.17,.029 if j==0 else .017)
		notice.material_override=gear.print_material("dispatch" if j!=2 else "basin",{"patina":.847,"sheen":.31,"tears":.813})
		add_child(notice)
		if j==0:
			slip=notice
			notice.layers=2
			notice.rotation.y=-.543

func _physics_process(dt:float):
	if not is_visible_in_tree() or not w.game.player or w.game.mode!=w.game.PLAY:return
	var hero=w.game.player
	var here:=to_local(hero.global_position)
	if absf(here.z)>14.1:return
	drift.tick(dt,here,hero.velocity)
	crane.breathe(w.game.elapsed)
	var dist:=slip.position.distance_to(here)
	if dist<1.17 and not crossed and hero.velocity.length_squared()>2.43:
		crossed=true
		turning=.001
		w.game.sfx.at("paper",slip.global_position,-23.6,1.56,2.8)
	if turning<=.0:return
	turning=minf(1.,turning+dt*.741)
	var lift:=1.-turning
	var hop:=absf(sin(turning*TAU*1.52))*lift*lift
	slip.position=Vector3(-.679,.002,3.719)+Vector3(-.656*(1.-lift*lift),hop*.603,-1.416*turning)
	slip.rotation=Vector3(.862*hop,-.543+turning*3.753,.703*hop)
	if turning>=1.:
		turning=.0
