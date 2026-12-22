extends "res://geo.gd"
## Car 03-017. Metres relative to the centre line of the carriage.
const Parts=preload("res://art/saloon.glb")
const Items=preload("res://art/infirmary.glb")
const Manifest=preload("res://graphics/manifest.png")
const Poster=preload("res://graphics/river_poster.png")
const Varnish=preload("res://shaders/varnish.gdshader")
const Pane=preload("res://pane.gd")
const Crystal=preload("res://shaders/broken_window.gdshader")
const Paper=preload("res://graphics/transport.gd")
const S:=1.56
const CENTRE:=7.51
const ENTRY:=-1.99
const EXIT:=-9.79
const FRONT:=-12.13
const REAR:=8.15
const DECK:=.72
var world
var game
var gear
var parts:={}
var floor_polish:ShaderMaterial
var dust
var loops:=[]
var lamps:=[]
var timer:=.0
var roll:=.0
var glass:=[]
var windows:={}
var shock:=.0
var passed:=false
var caps:=[]
var decorations:Node3D
var internal:=false
var record:MeshInstance3D

func populate(w):
	world=w
	game=w.game
	mats=w.mats
	gear=w.gear
	name="Санитарный поезд 03-017"
	rng.seed=304197
	position=Vector3(CENTRE,DECK,0)
	baking=true
	surfaces()
	parts=gear.library(Parts)
	carriage()
	flush()
	dust=preload("res://atmosphere.gd").new()
	add_child(dust)
	lighting()

func surfaces():
	if not gear.sources.has(Paper):gear.sources.append(Paper)
	gear.finish("carpaint","235657",.386,.286,.756,.78,1.148,gear.Paint,{"world_space":true,"gloss":.31,"edge_metal":Color("9d8168")})
	gear.finish("carwall","d8be8d",.46,.094,.473,.571,1.468,gear.Paint,{"world_space":true,"gloss":.196,"edge_metal":Color("806044")})
	gear.finish("carpipe","bbb3a5",.233,.79,.379,.633,.712,gear.Bluing,{"break_up":.84,"gloss":.362,"edge_metal":Color("f2e7d3")})
	gear.finish("cargold","efb84c",.397,.292,.406,.543,.594,gear.Paint,{"world_space":true})
	gear.finish("cardull","d0b694",.451,.102,.339,.748,.416,gear.Paint)
	gear.finish("carlight","ffbb5a",.284,.018,.036,.172,.457,gear.Paint,{"lit":1.51,"grain":.158})
	gear.finish("carseat","7b4934",.41,.03,.046,.456,.751,gear.Leather,{"world_space":true,"luma":.038,"gloss":.527,"grain":1.091,"edge_metal":Color("ba9974")})
	gear.finish("carseam","482b19",.498,.031,.064,.11,.286,gear.Leather,{"luma":.038,"gloss":.341})
	gear.finish("carbrim","ba8853",.352,.381,.181,.644,.641,gear.Bluing)
	gear.finish("carband","503221",.458,.082,.14,.427,.437,gear.Leather,{"luma":.035})
	gear.finish("carcase","50331f",.379,.071,.061,.551,.656,gear.Leather,{"luma":.039,"grain":.874,"edge_metal":Color("ae7747")})
	gear.finish("carcloth","8f8876",.669,.01,.063,.133,.672,gear.Fabric,{"luma":.06,"relief":.003})
	gear.finish("carwool","bf5632",.714,.01,.146,.091,.497,gear.Fabric,{"luma":.063})
	gear.finish("carcanvas","6a684d",.723,.01,.13,.265,.548,gear.Fabric,{"luma":.056})
	floor_polish=ShaderMaterial.new()
	floor_polish.shader=Varnish
	floor_polish.set_shader_parameter("fields",gear.Fields)
	floor_polish.set_shader_parameter("grain_map",gear.Wood)
	for i in 6:
		var pane:=ShaderMaterial.new()
		pane.shader=Crystal
		pane.set_shader_parameter("fields",gear.Fields)
		pane.set_shader_parameter("damage",[.0,.0,.0,.341,.647,.97][i])
		pane.set_shader_parameter("dirtiness",.364+.075*i)
		pane.set_shader_parameter("seed",.127+.37*i)
		glass.append(pane)

func carriage():
	draw_layers=2
	var centre:=(FRONT+REAR)*.5
	box(self,Vector3(0,-.106,centre),Vector3(2.801,.209,REAR-FRONT),"iron")
	box(self,Vector3(0,-.014,centre),Vector3(2.613,.05,REAR-FRONT),floor_polish)
	draw_layers=1
	solid(self,Vector3(.0,-.099,centre),Vector3(2.778,.218,REAR-FRONT)).set_meta(&"finish","wood")
	for side in [-1,1]:
		for off in [1.272,1.315]:
			box(self,Vector3(side*off,.029,centre),Vector3(.032,.074,REAR-FRONT),"conduit")
		for off in [1.363,1.42]:
			box(self,Vector3(side*off,.016,centre),Vector3(.069,.038,REAR-FRONT),"steel")
		box(self,Vector3(.0,1.255,FRONT if side<0 else REAR),Vector3(2.833,2.52,.1),"coach",true)
		box(self,Vector3(.0,2.527,FRONT if side<0 else REAR),Vector3(1.751,.131,.147),"coach")
	for i in range(-6,7):
		var z:float=ENTRY+i*S
		prefab(self,parts.CoachVault,Vector3(0,0,z))
		for side in [-1,1]:
			bay(i,side,z)
		if i in [-6,-4,-1,1,5]:
			prefab(self,parts.CoachLight,Vector3(0,2.494,z))
		if i in [-3,-2,3]:
			rod(self,Vector3(0,2.467,z),Vector3(0,2.501,z),.168,"iron",16)
			for k in 3:
				cable(self,Vector3(-.14+.044*k,2.466,z),Vector3(-.641+.12*k,2.408,z+.671+.26*k),.206+.083*k,.01,"black",9)
	front_bulkhead()
	rear_bulkhead()
	trim()
	decorations=pivot(self)
	accessories()

func bay(i:int,side:int,z:float):
	var turn:=Vector3(0.,PI if side<0 else 0.,0.)
	var at:=Vector3(0,0,z)
	var opened:bool=(i==0 and side==-1) or (i==-5 and side==1)
	if opened or i==5:
		prefab(self,parts.Vestibule,at,turn)
		for j in [-1,1]:
			var dz:float=(.374 if not opened else .996)*j
			prefab(self,parts.SlidingDoor,at+Vector3(.086*side if opened else .0,0,dz),turn)
			var z1:float=z+j*.72
			if opened:
				solid(self,Vector3(1.322*side,1.028,z1),Vector3(.271,2.076,.251))
		if not opened: solid(self,Vector3(1.343*side,1.04,z),Vector3(.118,2.073,S))
		return
	var boarded:bool=(side>0 and i in [-4,-3,-2,0,2,4,6]) or (side<0 and i in [-6,2])
	var wall:Mesh=parts.CoachPanel if boarded else parts.CoachBay
	prefab(self,wall,at,turn)
	if not boarded:
		var kind:int=([1,4,5,0,3,5,0,2,4,0,0,2,0][i+6] if side<0 else (3 if i==-2 else 1))
		var pane:=Pane.new()
		add_child(pane)
		pane.install(game,Vector3(side*1.341,1.426,z),Vector3(0,-side*PI/2,0),Vector2(1.19,.957),glass[kind],DECK+.026)
		windows[Vector2i(i,side)]=pane
		solid(self,Vector3(side*1.341,.477,z),Vector3(.148,.954,S))
		solid(self,Vector3(side*1.341,2.073,z),Vector3(.148,.352,S))
		solid(self,Vector3(side*1.341,1.645,z),Vector3(.148,.043,1.236))
		for s in [-1,1]:
			solid(self,Vector3(side*1.341,1.416,z+s*.687),Vector3(.148,.963,.182))
	else:
		solid(self,Vector3(side*1.341,1.11,z),Vector3(.148,2.212,S))
	if i<2 or i==4:
		prefab(self,parts.Seating,at,turn)
		solid(self,Vector3(side*1.01,.227,z),Vector3(.575,.489,S-.022)).set_meta(&"finish","wood")
		if (side<0 and i in [-6,1]) or (side>0 and i in [-6,-4,1]) or i==4:
			prefab(self,parts.BenchEnd,at+Vector3.FORWARD*.752,turn)
		if (side<0 and i in [-1,1]) or (side>0 and i in [-6,0]) or i==4:
			prefab(self,parts.BenchEnd,at+Vector3.BACK*.753,turn)
	if i<2:
		for j in range(3):
			if rng.randf()<.49 or (side<0 and rng.randf()<.71): continue
			var q:=Vector3(side*.752,2.175,z+(.485*j-.459))
			var angle:=rng.randf_range(-.68,.74)
			var strand:=MeshInstance3D.new()
			strand.mesh=parts.GrabLoop
			add_child(strand)
			strand.position=q
			strand.rotation.y=angle
			loops.append([strand,rng.randf()*6,rng.randf_range(.017,.085),angle])


func front_bulkhead():
	var p:=pivot(self,Vector3(0,0,FRONT+.055))
	for i in 12:
		var x:=float(i-6)*.213+.063
		box(p,Vector3(x,1.115,0),Vector3(.208,2.218,.026),"coach")
		for y in [.11,1.053,1.885,2.164]:
			rod(p,Vector3(x-.078,y,.014),Vector3(x-.078,y,.026),.009,"steel",7)
	for y in [.063,.119,2.134,2.216]:
		box(p,Vector3(0,y,.031),Vector3(2.612,.031,.042),"conduit")
	var door:=pivot(p,Vector3(.574,.0,.061))
	box(door,Vector3(0,1.047,0),Vector3(.881,2.067,.078),"iron")
	box(door,Vector3(0,1.037,.041),Vector3(.815,1.976,.037),"coach")
	box(door,Vector3(0,1.336,.061),Vector3(.658,1.128,.01),"black")
	box(door,Vector3(0,1.342,.073),Vector3(.597,1.06,.029),"slate")
	gear.label(door,"arrow_r",Vector3(.0,1.41,.092),.522,.247,Vector3(.0,.0,.058),{"emission":.174,"tears":.38})
	for x in [-.416,.416]:
		box(door,Vector3(x,1.053,.052),Vector3(.038,2.051,.039),"rust")
		for y in [.242,1.84]:
			rod(door,Vector3(x,y-.05,.091),Vector3(x,y+.05,.091),.024,"steel")
	for y in [.063,.641,2.012]: box(door,Vector3(0,y,.052),Vector3(.855,.036,.034),"steel")
	rod(door,Vector3(.29,.93,.061),Vector3(.29,.93,.148),.037,"brass")
	rod(door,Vector3(.29,.93,.148),Vector3(.12,.93,.148),.0165,"steel")
	plate(p,Vector3(-.564,1.839,.024),Vector2(1.052,.447),"brass",Vector3.ZERO,false,.036)
	gear.label(p,"diagram",Vector3(-.564,1.839,.047),1.019,.404,Vector3.ZERO,{"patina":.48})
	var print_mat:Material=gear.loose_print(Poster,{"patina":.78,"emission":.024,"tears":.941,"sheen":.73})
	quad(p,Vector3(-.558,1.087,.047),Vector2(1.184,.907),print_mat,Vector3(0,0,-.013))
	for x in [-1.125,.009]:
		rod(p,Vector3(x,.66,.041),Vector3(x,.66,.056),.012,"brass")
		rod(p,Vector3(x,1.513,.041),Vector3(x,1.513,.056),.012,"brass")
	gear.label(p,"train_no",Vector3(.573,2.135,.059),.48,.117)
	for n in 3:
		cable(p,Vector3(-1.09,2.316,.088),Vector3(1.07,2.283,.072),.163+.043*n,.01,"black",18)

func rear_bulkhead():
	var p:=pivot(self,Vector3(0,0,.581),Vector3(0,PI,0))
	for side in [-1,1]:
		var x:float=1.074*side
		box(p,Vector3(x,1.007,.0),Vector3(.374,2.014,.098),"coach")
		box(p,Vector3(.91*side,1.146,.035),Vector3(.056,2.292,.12),"conduit")
	for y in [.682,1.318,2.08]:
		box(p,Vector3(0,y,.044),Vector3(2.14,.074,.107),"conduit")
	box(p,Vector3(0,.35,0),Vector3(2.029,.712,.09),"coach")
	grill(p,Vector3(0,1.388,.0),Vector2(1.864,1.36),Vector3.ZERO,.121,.113,.006,"rust")
	solid(p,Vector3(.0,1.161,.0),Vector3(2.618,2.323,.201))
	plate(p,Vector3(.0,1.406,.115),Vector2(.782,.183),"iron",Vector3(0,0,.026),false,.028)
	gear.label(p,"close",Vector3(.0,1.407,.137),.761,.168,Vector3(0,0,.026))
	for x in [-.526,.574]:
		box(p,Vector3(x,1.231,-.096),Vector3(.121,1.757,.06),"wood",false,Vector3(0,0,-.49))
	for i in 16:
		var centre:=Vector3(rng.randf_range(-.71,.742),.206+(i%3)*.361,rng.randf_range(-4.83,-.616))
		box(p,centre,Vector3(.48,.376,.502),["wood","rust","iron"][i%3],false,Vector3(0,rng.randf(),.09))

func trim():
	# Destination and service notices are bolted to the coach.
	plate(self,Vector3(1.222,1.556,ENTRY),Vector2(1.27,.327),"iron",Vector3(.0,-PI/2.,0),false,.042)
	gear.label(self,"substationL",Vector3(1.195,1.559,ENTRY),1.251,.303,Vector3(0,-PI/2,0),{"emission":.19})
	gear.label(self,"train_title",Vector3(1.247,1.88,ENTRY),1.099,.16,Vector3(0,-PI/2,0))
	gear.label(self,"train_no",Vector3(-1.42,.707,ENTRY+S),.646,.146,Vector3(0,-PI/2,0))
	gear.label(self,"train_no",Vector3(-1.42,.714,ENTRY-4*S),.631,.149,Vector3(0,-PI/2,0))
	gear.label(self,"car_tag",Vector3(-1.209,2.011,ENTRY-1.6*S),1.451,.124,Vector3(0,PI/2,0))
	gear.label(self,"car_tag",Vector3(-1.209,2.011,ENTRY-4.9*S),1.331,.119,Vector3(0,PI/2,0))
	gear.label(self,"last_call",Vector3(1.251,1.328,ENTRY+S*2),.462,.328,Vector3(.0,-PI/2.,.02),{"tears":.61})
	for side in [-1,1]:
		for z in [-6.87,1.36]:
			var x:float=side*1.117
			for i in 4:
				var p:=Vector3(x,2.038,z+.322*i)
				rod(self,p,p+Vector3(-side*.321,.0,0),.01,"steel",7)
				rod(self,p,p+Vector3(side*.118,.167,0),.011,"iron",8)
			for i in range(5):
				var t:=Vector3(x-.079*i*side,2.04,z)
				rod(self,t,t+Vector3.BACK*.97,.014,"steel",7)
	# Entry marker suspended across the outside of the open sliding door.
	plate(self,Vector3(-1.563,2.32,ENTRY),Vector2(1.918,.455),"iron",Vector3(.0,-PI/2,0),false,.087)
	gear.label(self,"train_title",Vector3(-1.612,2.32,ENTRY),1.848,.333,Vector3(.0,-PI/2.,0),{"emission":.274})
	for z in [ENTRY-.822,ENTRY+.822]:
		rod(self,Vector3(-1.504,2.126,z),Vector3(-1.282,2.563,z),.045,"rust")
	for z in [ENTRY,EXIT]:
		rod(self,Vector3(-1.212 if z==ENTRY else 1.271,2.173,z-.693),Vector3(-1.212 if z==ENTRY else 1.271,2.173,z+.726),.017,"conduit")

func accessories():
	var items:Dictionary=gear.library(Items)
	var d:=decorations
	prefab(d,items.Stretcher,Vector3(1.25,1.473,-6.633),Vector3(.0,-PI/2,-.019))
	prefab(d,items.FirstAid,Vector3(1.246,1.554,-5.492),Vector3(.0,-PI/2,.017))
	for j in [-1,1]:
		var z:float=-5.493+j*.109
		var v:=pivot(d,Vector3(1.194,1.331,z),Vector3(0,-PI/2,-.138*j))
		gear.label(v,"boarding" if j==1 else "boarding2",Vector3(0,-.116,0),.179,.257,Vector3(.047,0,0),{"patina":.697,"tears":.731})
		rod(v,Vector3(.0,-.012,-.008),Vector3(.0,-.012,.013),.008,"brass",8)
	gear.label(d,"firstaid",Vector3(1.242,1.866,-5.499),.484,.117,Vector3(0,-PI/2,0))
	gear.label(d,"last_call",Vector3(1.218,1.567,-7.156),.381,.305,Vector3(0,-PI/2,.012),{"patina":.77,"tears":.712})
	prefab(d,items.OvernightCase,Vector3(.885,.489,-5.694),Vector3(-.013,-PI/2+.088,.015))
	prefab(d,items.CanvasBag,Vector3(-.886,.493,-8.367),Vector3(.012,1.761,.0))
	prefab(d,items.OvernightCase,Vector3(-.861,.502,-1.014),Vector3(.063,1.541,.03))
	prefab(d,items.WoolThrow,Vector3(0,0,-6.251))
	prefab(d,items.CanvasBag,Vector3(.923,.477,-3.025),Vector3(.0,-1.619,.0))
	prefab(d,items.OvernightCase,Vector3(.03,.191,-11.621),Vector3(1.563,.21,.016))
	prefab(d,items.CanvasBag,Vector3(-.426,.034,-11.34),Vector3(.076,-.155,.082))
	prefab(d,items.CanvasBag,Vector3(-.973,2.067,-6.332),Vector3(.02,1.67,.07),Vector3.ONE*.726)
	prefab(d,items.WoolThrow,Vector3(0,0,-.337))
	record=MeshInstance3D.new()
	record.mesh=gear.leaflet_mesh(Vector2(.242,.307),2.29,.013)
	record.material_override=gear.loose_print(Manifest,{"patina":.48,"emission":.042,"sheen":.694})
	d.add_child(record)
	record.position=Vector3(.864,.498,-6.273)
	record.rotation=Vector3(-.024,-1.523,.026)
	var paper_mat:ShaderMaterial=gear.print_material("last_call",{"tears":.374,"patina":.687})
	var sheet:Mesh=gear.leaflet_mesh(Vector2(.207,.179),1.85,.012)
	render_mesh(d,sheet,Vector3(.853,.494,-6.719),Vector3.ONE,paper_mat,Vector3(-.025,-1.181,.026))
	var pages:=[]
	for i in 7:
		var mesh:Mesh=gear.leaflet_mesh(Vector2(.164,.209)*rng.randf_range(.66,1.24),rng.randf()*6,rng.randf_range(.004,.023))
		pages.append(mesh)
	for i in 17:
		var mat:ShaderMaterial=gear.print_material(["boarding","manifest","boarding2","last_call"][i%4],{"patina":.854,"tears":.884,"sheen":.73})
		var p:=Vector3(rng.randf_range(-.776,.777),.014+(i%3)*.0004,rng.randf_range(-11.511,.146))
		if i<4:p=Vector3(-.863,.494+i*.0007,-5.37+i*.065)
		render_mesh(d,pages[i%7],p,Vector3.ONE,mat,Vector3(0,.92+i*2.319,0))
	for i in 2:
		var p:=Vector3(-1.16,1.924,-2.61-i*5.829)
		var q:=p+Vector3(.0,.0,-.866)
		cable(d,p,q,.247,.009,"black",12)
		cable(d,p,q-Vector3.UP*.13,.373,.006,"conduit",13)

func lighting():
	for i in [-6,-4,-1,1,5]:
		var q:=Vector3(0,2.239,ENTRY+i*S)
		var om:=point(self,q,"ffb65c",.628 if i in [-1,-6] else .385,3.546)
		om.light_volumetric_fog_energy=.29
		om.light_size=.19
		om.light_specular=.231
		lamps.append([om,om.light_energy,i])
	for i in [-5,-3,-2,-1]:
		var z:float=ENTRY+i*S
		var p:=Vector3(-1.873,1.79,z+.068)
		var target:=Vector3(.046,.261,z-.153)
		var shaft:=spot(self,p,target,"a1defd",11.92 if i==-3 else 7.68,4.73,29.3,i in [-3,-1])
		shaft.light_volumetric_fog_energy=2.017
		shaft.light_specular=.48
		shaft.shadow_bias=.013
		shaft.light_size=.131
		dust.beam(p.lerp(target,.213),target+Vector3(.44,-.386,-.021),.438,.639,"c9e6f4",.496,.694)
		for j in 3:
			var a:=p+Vector3(.574,-.278,rng.randf_range(-.523,.291))
			dust.beam(a,a+Vector3(1.938,-1.837,-.245),.033,.136,"bbe4f3",.627,.618)
		dust.spray(target+Vector3(-.493,.71,.0),Vector3(.96,.91,.75),72,3.12,"d6f5f8",Vector2(.009,.015),Vector2(.016,.09),.014,.49)
	var side_bounce:=point(self,Vector3(-1.77,1.302,-6.434),"aed4df",1.44,4.92)
	side_bounce.light_specular=.25
	var threshold_light:=Vector3(-1.86,2.024,ENTRY)
	bulb(self,threshold_light,"amber",.67)
	rod(self,threshold_light+Vector3.UP*.164,threshold_light+Vector3(.374,.162,0),.021,"iron")
	var om:=point(self,threshold_light+Vector3.LEFT*.04,"ffae5d",2.38,4.103)
	om.light_size=.18
	om.light_specular=.416
	om.light_volumetric_fog_energy=.553
	var lamp_pos:=Vector3(1.121,2.069,EXIT)
	prefab(self,parts.CoachLight,lamp_pos,Vector3(0,0,-1.234),Vector3.ONE*.746)
	var warmth:=point(self,Vector3(.928,1.968,EXIT),"ffa648",1.695,3.41)
	warmth.light_size=.165
	warmth.light_specular=.318
	warmth.light_volumetric_fog_energy=.84
	dust.vapor(Vector3(.0,.493,-8.8),3.49,1.57,"899999",.231,.043)
	dust.vapor(Vector3(-.9,1.468,-4.027),3.96,2.17,"87bcd1",.18,.023)
	dust.spray(Vector3(.1,1.286,-5.27),Vector3(.95,.765,4.94),108,4.264,"eee0b2",Vector2(.011,.013),Vector2(.031,.084),.028,.413)

func _process(dt):
	if not is_visible_in_tree() or not is_instance_valid(game.player): return
	timer+=dt
	var p:Vector3=to_local(game.player.global_position)
	var inside:bool=absf(p.x)<1.9 and p.z>FRONT and p.z<1.53
	if inside!=internal:
		internal=inside
		floor_polish.set_shader_parameter("mirror_strength",.97 if inside else .0)
	if not inside and shock<=0.:return
	if not passed and inside and p.z< -3.12 and p.z> -7. and not (game.is_qa and game.qa.mode=="views"):
		passed=true
		shock=2.7
		game.sfx.at("roof",to_global(Vector3(-.263,2.697,-5.27)),-8.8,.963,5.)
	var t:=timer
	var rattle:=.0
	if shock>.0:
		shock=maxf(0.,shock-dt)
		var pulse:=2.7-shock
		rattle=clampf(exp(-pulse*1.65)*1.23,.0,1.)*smoothstep(.069,.2,pulse)
		var cut:=.0
		for h in [.146,.318,.632,1.327]:
			cut=maxf(cut,(1.-smoothstep(.011,.084,absf(pulse-h))))
		var power:=1.-minf(1.,cut*.72+(smoothstep(.38,.56,pulse)-smoothstep(1.51,1.97,pulse))*.815)
		gear.treatments.carlight.set_shader_parameter("lit",1.51*power)
		for lamp in lamps:
			lamp[0].light_energy=lamp[1]*power
	for a in loops:
		var q:MeshInstance3D=a[0]
		q.rotation.x=.021+sin(a[1]+t*5.61)*a[2]+rattle*.336*sin(shock*7.11+q.position.z*.126)
		q.rotation.z=cos(a[1]+t*4.29)*.032+.21*rattle*cos(a[1]*.13+shock*7.52)
