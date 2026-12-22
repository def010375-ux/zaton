extends "res://geo.gd"
## Short watertight passage between the rear vestibule and the pump gallery.
const DECK:=.72
const CENTRE:=-9.85
const PostKit=preload("res://art/locks.glb")
const Lantern=preload("res://art/caged_light.glb")
const Prints=preload("res://graphics/landing_ink.gd")
const Floor=preload("res://shaders/scullery.gdshader")
const SIDE:=Vector3(0,-PI*.5,0)
var w
var gear
var parts:Dictionary
var fx
var polish:ShaderMaterial
var fans:Array[Node3D]=[]
var spin_rate:=0.
var counter:=.0
var ambient:OmniLight3D
var plaque_light:OmniLight3D
var steam
var condensing:Array[Node3D]=[]
var drain_loop:AudioStreamPlayer3D
var extractor:AudioStreamPlayer3D
var next_drip:=.81
var cutoff
var handwheel:Node3D
var blast=-1.
var drive:=0.
var burst_count:=0
var gush:GPUParticles3D

func populate(world):
	w=world
	gear=world.gear
	mats=world.mats
	mats["valvepaint"]=gear.treatments.valve
	mats["opalglass"]=gear.treatments.opal
	basic("tube","e2fef6",.28,.01,4.841)
	rng.seed=160194
	parts=gear.library(PostKit)
	if not gear.sources.has(Prints):gear.sources.append(Prints)
	fx=preload("res://atmosphere.gd").new()
	add_child(fx)
	w.surfaces.enamel("servicewall","d8caa5",{"tile":Vector2(.242,.148),"origin":Vector2(.02,-.72),"stripe":Color("772317"),"age":.876,"fracture":.665,"wet_coat":.838,"line_height":1.627,"waterline":.287})
	polish=ShaderMaterial.new()
	polish.shader=Floor
	polish.set_shader_parameter("fields",gear.Fields)
	polish.set_shader_parameter("stone",w.surfaces.BASE[0])
	polish.set_shader_parameter("grit",w.surfaces.Patina)
	baking=true
	shell()
	entrance()
	rack()
	runners()
	panel_wall()
	service_room()
	flush()
	lighting()
	add_fans()
	if not bool(w.game.get("mobile_exploration")):
		drain_loop=w.game.sfx.source("bleed",Vector3(14.989,1.14,-11.31),-19.8,1.77,10.43)
		extractor=w.game.sfx.source("shaft",Vector3(18.219,4.18,-7.123),-21.42,3.54,16.91)
		if extractor:
			extractor.volume_db=-80.
			extractor.stream_paused=true

func shell():
	draw_layers=2
	box(self,Vector3(12.05,.49,CENTRE),Vector3(5.4,.46,4.3),"slate",true)
	box(self,Vector3(12.,.732,CENTRE),Vector3(5.493,.03,4.07),polish)
	box(self,Vector3(17.91,.73,-10.07),Vector3(7.167,.034,6.527),polish)
	for s in [-1,1]:
		var z:float=CENTRE+1.949*s
		box(self,Vector3(12.04,.846,z),Vector3(5.1,.23,.118),"slate")
		box(self,Vector3(12.04,.98,z),Vector3(5.1,.049,.156),"conduit")
	# A drain, inset transverse slats and three short lengths of inspection channel.
	for j in 3:
		var x:float=10.644+1.998*j
		box(self,Vector3(x,.75,CENTRE-.323),Vector3(1.994,.009,.196),"black")
		for s in [-1,1]:
			box(self,Vector3(x,.758,CENTRE-.323+s*.092),Vector3(1.986,.024,.021),"bore")
		for i in 36:
			box(self,Vector3(x-.976+.05546*i,.757,CENTRE-.323),Vector3(.024,.022,.17),"bore" if i%7 else "conduit")
	draw_layers=1
	for z in [-12.003,-7.696]:
		box(self,Vector3(11.984,2.28,z),Vector3(5.294,3.257,.254),"servicewall",true)
	box(self,Vector3(12.056,4.03,CENTRE),Vector3(5.17,.423,4.451),"tunnel",true)
	box(self,Vector3(14.364,4.796,CENTRE),Vector3(.39,1.989,4.298),"slate",true)
	for i in 5:
		var x:=9.793+i*1.162
		box(self,Vector3(x,3.749,CENTRE),Vector3(.104,.159,4.08),"bore")
		box(self,Vector3(x,3.663,CENTRE),Vector3(.172,.033,4.08),"rust")
	box(self,Vector3(21.398,3.152,-10.534),Vector3(.122,4.85,7.236),"servicewall")
	box(self,Vector3(18,3.152,-6.84),Vector3(6.96,4.85,.158),"servicewall")
	for y in [1.01,4.61]:
		box(self,Vector3(21.302,y,-10.1),Vector3(.125,.142,6.718),"trunk")
		box(self,Vector3(18,y,-6.958),Vector3(6.73,.143,.134),"trunk")

func entrance():
	for side in [-1,1]:
		var s:=float(side)
		var z:=CENTRE+1.273*s
		var wall:=Vector3(9.743,2.259,z+.436*s)
		box(self,wall,Vector3(.41,3.036,.783),"stone",true)
		box(self,wall+Vector3(-.211,.0,-.17*s),Vector3(.122,3.092,.514),"rust")
		var post:=Vector3(9.739,.729,z+.04*s)
		prefab(self,parts.PressurePost,post,Vector3(0,-s*PI*.5,0))
		var origin:=Vector3(9.93,.731,z-.045*s)
		var angle:float=.36 if side==1 else .018
		var rot:=Vector3(PI if side==1 else 0.,angle,.0)
		if side==1:
			origin.y+=2.564
		prefab(self,parts.FloodDoor,origin,rot)
		var panel:=pivot(self,origin,rot)
		solid(panel,Vector3(.608,1.273,.011),Vector3(1.214,2.469,.239))
		solid(panel,Vector3(.487,1.172,.178),Vector3(.55,.53,.238))
		for y in [.315,1.263,2.236]:
			var pin:=Vector3(origin.x-.047,.731+y,z)
			box(self,pin+Vector3(-.028,0,s*.081),Vector3(.173,.295,.206),"bore")
		if side==1:
			gear.label(panel,"shield",Vector3(.612,.471,.0735),.683,.121,Vector3(0,0,PI),{"patina":.86,"sheen":.333})
		else:
			gear.label(panel,"inspection",Vector3(.615,2.143,.073),.681,.128,Vector3.ZERO,{"patina":.716})
	box(self,Vector3(9.742,3.634,CENTRE),Vector3(.4,.706,3.118),"tunnel",true)
	box(self,Vector3(9.738,3.392,CENTRE),Vector3(.574,.193,3.181),"bore")
	for i in 12:
		var p:=Vector3(9.45,3.393,CENTRE-1.446+i*.264)
		rod(self,p,p-Vector3.RIGHT*.035,.024,"fastener",6)
	box(self,Vector3(9.491,3.651,CENTRE),Vector3(.238,.349,2.383),"conduit")
	gear.label(self,"inspection",Vector3(9.37,3.651,CENTRE),2.286,.311,SIDE,{"patina":.742})
	box(self,Vector3(9.77,.758,CENTRE),Vector3(.29,.036,2.643),"bore")
	for i in 4:
		box(self,Vector3(9.652+.075*i,.773,CENTRE),Vector3(.016,.017,2.618),"fastener")


func rack():
	for i in 4:
		var z:float=CENTRE+[-1.458,-1.088,.831,1.403][i]
		var r:float=[.172,.095,.073,.228][i]
		var first:=Vector3(9.851,3.535,z)
		var end:=Vector3(15.426+i*.13,3.535,z)
		var key:="trunk" if i%2==1 else "conduit"
		rod(self,first,end,r,key,18)
		for j in 3:
			var p:=first+Vector3.RIGHT*(.647+1.926*j+i*.245)
			rod(self,p-Vector3.RIGHT*.041,p+Vector3.RIGHT*.071,r+.017,"bore",18)
			for dx in [-.043,.073]:
				ring(self,p+Vector3.RIGHT*dx,Vector3.RIGHT,r+.008,.012,"fastener",20,6)
		var elbow:=end+Vector3.RIGHT*.349+Vector3.UP*.349
		bend(self,end,end+Vector3.RIGHT*.349,elbow,r,key,11,16)
		rod(self,elbow,elbow+Vector3.UP*1.73,r,key,18)
		flange(self,elbow+Vector3.UP*.64,Vector3.UP,r,"bore")
	# Perforations in the return tray, two red isolators and a bundle sagging below.
	for i in 7:
		var p:=Vector3(9.91,3.536,CENTRE-.521+.096*i)
		rod(self,p,p+Vector3.RIGHT*5.264,.038,"jacket",9)
		for j in 2:
			var a:=p+Vector3.RIGHT*(2.395*j+.028)
			var b:=a+Vector3.RIGHT*2.39
			if i in [3,5]:cable(self,a-Vector3.UP*.154,b-Vector3.UP*.137,.254 if i==3 else .166,.017,"jacket")
	for i in 2:
		var z:=CENTRE-.599+.738*i
		box(self,Vector3(12.333,3.479,z),Vector3(5.028,.116,.018),"rust")
		for off in [-.06,.06]:box(self,Vector3(12.333,3.479+off,z),Vector3(5.044,.01,.054),"bore")
	for i in 44:
		box(self,Vector3(9.902+.114*i,3.43,CENTRE-.226),Vector3(.046,.018,.762),"bore")
	for i in 3:
		var x:=10.204+i*1.967
		box(self,Vector3(x,3.238,CENTRE),Vector3(.081,.073,4.12),"rust")
		for s in [-1,1]:
			var p:=Vector3(x,3.17,CENTRE+1.718*s)
			rod(self,p,p+Vector3.UP*.547,.018,"fastener",8)
			rod(self,p+Vector3.UP*.031,p+Vector3.UP*.088,.038,"bore",6)
			box(self,p+Vector3(.0,.189,-.081*s),Vector3(.099,.34,.019),"bore")
		for k in 2:
			var pos:=Vector3(x,3.342,CENTRE-.535+k*.599)
			rod(self,pos-Vector3.UP*.092,pos+Vector3.UP*.171,.046,"red",14)
			for j in 4:
				rod(self,pos-Vector3.UP*(.065-.05*j),pos-Vector3.UP*(.041-.05*j),.063,"red",14)


func runners():
	# Tangled notices on the north wall. Local origin is the finished tile face.
	var left:=pivot(self,Vector3(11.151,.72,-11.876))
	prefab(left,parts.Louver,Vector3(1.002,2.088,.0))
	for data in [["service",.314,.366,.079],["order",1.184,.412,-.034],["flood",.727,.49,-.098]]:
		var width:float=data[2]
		var height:float=width*(1.438 if data[0]=="flood" else 1.388)
		var m:Mesh=gear.leaflet_mesh(Vector2(width,height),rng.randf_range(.0,24),.036)
		var over:=.0 if data[0]!="flood" else .0194
		var axis:=Basis(Vector3.BACK,float(data[3]))*Basis(Vector3.RIGHT,PI*.5)
		var at:=Vector3(float(data[1]),1.453+rng.randf_range(-.047,.024),.007+over)
		render_mesh(left,m,at,Vector3.ONE,gear.print_material(data[0],{"tears":.81,"patina":.73,"sheen":.686}),axis.get_euler())
		for s in [-1,1]:
			var pin:=at+axis*Vector3(width*.337*s,.0,-height*.403)
			rod(left,pin-Vector3.BACK*.029,pin+Vector3.BACK*.027,.006,"fastener",8)
			oval(left,pin+Vector3.BACK*.027,Vector3(.013,.013,.004),"bronze",Vector3.ZERO,10)
	for side in [-1,1]:
		var origin:=Vector3(11.278,1.695,-11.744 if side==-1 else -7.944)
		var axis:Vector3=Vector3.BACK*side
		rod(self,origin,origin+Vector3.RIGHT*2.559,.033,"brass",16)
		for j in 4:
			var p:=origin+Vector3.RIGHT*(.853*j)
			rod(self,p-Vector3.RIGHT*.041,p+Vector3.RIGHT*.041,.043,"bronze",16)
			var q:=p-Vector3.UP*.1+axis*.119
			bend(self,p,p-Vector3.UP*.10,q,.019,"brass",7,11)
			rod(self,q-axis*.019,q+axis*.022,.069,"brass",16)
			for k in 3:
				var v:=q+Vector3(cos(TAU*k/3)*.048,sin(TAU*k/3)*.048,0)
				rod(self,v,v-axis*.028,.011,"fastener",7)
		# Conduit drops into a wet crawlway below the landing
		var end_x:=14.125 if side==-1 else 13.177
		for i in 3:
			var p:=Vector3(end_x-.06*i,3.719,-11.805 if side==-1 else -7.89)
			var end:=p-Vector3.UP*(2.473+.093*i)
			rod(self,p,end,.023 if i<2 else .013,"jacket",9)
			bend(self,end,end-Vector3.UP*.456,end-Vector3.UP*.456+Vector3(-.263,.0,-.213*side),.019,"jacket",10,8)
			var q:=Vector3(end.x-.263,world_floor(i),end.z-.213*side)
			var v:=end-Vector3.UP*.456+Vector3(-.263,.0,-.213*side)
			bend(self,v,v+Vector3(-.051,-.091,.0),q-Vector3.RIGHT*.25,.02,"jacket",10,8)
			var a:=q-Vector3.RIGHT*.25
			for j in 22:
				var b:=q+Vector3(-.25-(j+1)*.188,-.029*j/21.,.114*sin(.537*j+.21*i))
				rod(self,a,b,.0185,"jacket",9)
				a=b
			for y in [1.71,2.672,3.154]:
				box(self,Vector3(p.x,y,p.z),Vector3(.067,.041,.086),"fastener")
	var right:=pivot(self,Vector3(14.364,.72,-7.824),Vector3(0,PI,0))
	prefab(right,parts.Coupler,Vector3(1.251,1.531,.0))
	gear.label(right,"danger_small",Vector3(1.25,1.541,.143),.184,.059)
	prefab(right,parts.Louver,Vector3(.564,2.027,.0))
	prefab(right,parts.Coupler,Vector3(2.744,1.645,.0))
	for u in [-1,1]:
		var p:=Vector3(2.745+u*.088,1.881,.05)
		rod(right,p,p+Vector3.UP*.944,.023,"jacket",9)
		var q:=Vector3(2.745+u*.088,1.434,.05)
		bend(right,q,q-Vector3.UP*.321,q-Vector3.UP*.321+Vector3.RIGHT*.321,.024,"jacket")
		rod(right,q+Vector3(.321,-.321,0),q+Vector3(1.702,-.321,0),.023,"jacket")
	gear.label(right,"bolt",Vector3(2.744,1.646,.146),.17,.17,Vector3.ZERO,{"patina":.987})
	# A leaking cut-off valve rising out of the west side of the portal.
	var p:=Vector3(14.719,.734,-11.527)
	rod(self,p,p+Vector3.UP*.502,.143,"trunk",18)
	bend(self,p+Vector3.UP*.502,p+Vector3.UP*.822,p+Vector3.UP*.822+Vector3.FORWARD*.32,.136,"trunk",11,18)
	rod(self,p+Vector3.UP*.822+Vector3.FORWARD*.321,p+Vector3.UP*.822+Vector3.FORWARD*.61,.135,"trunk",18)
	flange(self,p+Vector3.UP*.22,Vector3.UP,.142,"bore")
	handwheel=pivot(self,p+Vector3(0,.545,.328))
	baking=false
	valve(handwheel,Vector3.ZERO,Vector3.BACK,.203,"valvepaint")
	baking=true
	var mount:=p+Vector3(.141,.395,.016)
	rod(self,mount,mount+Vector3.RIGHT*.153,.056,"bore",12)
	rod(self,mount+Vector3.RIGHT*.121,mount+Vector3.RIGHT*.169,.073,"fastener",7)
	cutoff=preload("res://strikable.gd").new()
	cutoff.position=p
	cutoff.lockout=1.241
	add_child(cutoff)
	cutoff.cylinder(Vector3(0,.357,.0),.151,.714)
	cutoff.cylinder(Vector3(0,.545,.328),.209,.067,Vector3(PI*.5,0,0))
	cutoff.cylinder(Vector3(0,.822,-.312),.139,.626,Vector3(PI*.5,0,0))
	cutoff.cylinder(Vector3(.19,.383,.017),.076,.221,Vector3(0,0,PI*.5))
	cutoff.struck.connect(valve_hit)

func world_floor(index:int)->float:
	return .79+.009*index


func panel_wall():
	var wall:=pivot(self,Vector3(21.33,.72,CENTRE),SIDE)
	# Lamp and enamel lightning mark centred in the sightline through the bulkhead.
	var badge:Node3D=plate(wall,Vector3(0,1.537,.044),Vector2(.886,.891),"bore",Vector3(.0,.0,-.029))
	gear.label(badge,"bolt",Vector3(.0,.0,.026),.87,.869,Vector3.ZERO,{"patina":.811,"sheen":.327})
	for x in [-.392,.392]:
		for y in [-.39,.39]:
			var p:=Vector3(x,y,.026)
			rod(badge,p,p+Vector3.BACK*.029,.021,"fastener",6)
	var lantern:Node3D=gear.install(Lantern,wall,Vector3(0,2.565,.006))
	lantern.scale=Vector3.ONE*.789
	for i in 2:
		var s:=float(i)*2.-1.
		var p:=Vector3(.067*s,2.82,.044)
		rod(wall,p,p+Vector3.UP*2.03,.024,"jacket",10)
		prefab(wall,parts.Coupler,Vector3(.889*s,1.196+i*.67,.0))
		for j in 3:
			var start:=Vector3(.881*s-.078+j*.082,0.,.062)
			var end:=start+Vector3.UP*4.838
			rod(wall,start,end,.019,"jacket",10)
			for k in 6:
				var pos:=start+Vector3.UP*(.442+.71*k)
				box(wall,pos,Vector3(.094,.042,.062),"fastener")
		var x:float=1.521*s
		var radius:=.194 if i==1 else .131
		var top:=Vector3(x,3.664,.258)
		rod(wall,Vector3(x,.0,.258),top,radius,"trunk",18)
		for y in [.571,2.331,3.419]:
			flange(wall,Vector3(x,y,.258),Vector3.UP,radius,"bore")
		bend(wall,top,top+Vector3.UP*.466,top+Vector3(.566*s,.466,0),radius,"trunk",13,18)
		rod(wall,top+Vector3(.56*s,.466,0),top+Vector3(1.776*s,.466,0),radius,"trunk",18)
		rod(wall,Vector3(x,1.297,.333),Vector3(x,1.297,.58),.059,"bore",12)
		valve(wall,Vector3(x,1.297,.675),Vector3.BACK,.209,"valvepaint")
		gear.label(wall,"carbon" if i else "hot",Vector3(x,1.841,.265+radius),.218,.078)
		solid(wall,Vector3(x,1.939,.224),Vector3(radius*2.,3.876,.597))
	var mark:=Vector3(18.177,3.349,-10.751)
	var guide:Node3D=plate(self,mark,Vector2(1.481,.623),"bore",Vector3(.0,-1.653,.029))
	gear.label(guide,"working",Vector3(.0,.0,.028),1.456,.601,Vector3.ZERO,{"patina":.471,"sheen":.53,"emission":.427})
	box(guide,Vector3(.0,.317,0),Vector3(1.54,.046,.094),"rust")
	box(guide,Vector3(.0,-.309,0),Vector3(1.531,.037,.086),"fastener")
	for side in [-1,1]:
		var start:=guide.to_global(Vector3(side*.598,.329,.0))
		var ceiling:=Vector3(start.x,5.531,start.z)
		rod(self,start,ceiling,.012,"bore",9)
		for a in [start,ceiling-Vector3.UP*.106]:
			rod(self,a,a+Vector3.UP*.161,.023,"bronze",9)
		box(self,ceiling,Vector3(.213,.093,.161),"bore")

func service_room():
	var west:=pivot(self,Vector3(18,.72,-6.932),Vector3(0,PI,0))
	# Upper access structure and a short run of cast pipe on concrete piers.
	for i in 4:
		var x:float=-3.153+i*2.087
		box(west,Vector3(x,2.4,.05),Vector3(.229,4.77,.341),"slate")
		box(west,Vector3(x,2.373,.219),Vector3(.201,4.691,.041),"bore")
		for j in 8:
			var r:=Vector3(x,.558+.511*j,.241)
			rod(west,r,r+Vector3.BACK*.024,.026,"fastener",6)
	var work:=Vector3(-1.406,.838,.837)
	box(west,work-Vector3.UP*.633,Vector3(2.957,.47,1.091),"tunnel",true)
	box(west,work-Vector3.UP*.404,Vector3(3.037,.148,1.125),"slate")
	rod(west,work-Vector3.RIGHT*1.292,work+Vector3.RIGHT*2.211,.305,"trunk",24)
	var elbow:=work-Vector3.RIGHT*1.28
	bend(west,elbow,elbow-Vector3.RIGHT*.469,elbow+Vector3(-.469,.514,0),.305,"trunk",12,20)
	rod(west,elbow+Vector3(-.469,.514,0),elbow+Vector3(-.469,4.11,0),.305,"trunk",22)
	for h in [1.764,2.426,3.535]:
		flange(west,elbow+Vector3(-.469,h,.0),Vector3.UP,.303,"bore")
	var end:=work+Vector3.RIGHT*2.211
	bend(west,end,end+Vector3.RIGHT*.662,end+Vector3(.662,.0,-.661),.305,"trunk",13,20)
	rod(west,end+Vector3(.662,.0,-.661),end+Vector3(.662,.0,-.977),.305,"trunk",20)
	for dx in [-1.109,-.323,.851,1.914]:flange(west,work+Vector3.RIGHT*dx,Vector3.RIGHT,.307,"bore")
	solid(west,work+Vector3.RIGHT*.29,Vector3(3.886,.798,.789))
	solid(west,elbow+Vector3(-.469,1.498,0),Vector3(.635,3.921,.654))
	for j in 2:
		var p:=work+Vector3(.314*j-.973,.209,.0)
		var dest:=p+Vector3.UP*(.614-j*.162)
		rod(west,p,dest,.041,"bronze",11)
		flange(west,p+Vector3.UP*.27,Vector3.UP,.058)
		rod(west,dest-Vector3.BACK*.098,dest+Vector3.BACK*.047,.147,"bore",28)
		ring(west,dest+Vector3.BACK*.049,Vector3.BACK,.138,.014,"bronze",36,7)
		gear.label(west,"pressure",dest+Vector3.BACK*.054,.259,.259)
		var theta:=.277 if j else -1.533
		rod(west,dest+Vector3.BACK*.056,dest+Vector3(.09*sin(theta),.09*cos(theta),.058),.006,"red",8,.26)
	rod(west,work+Vector3(.182,.0,.199),work+Vector3(.182,.0,.642),.076,"iron",16)
	valve(west,work+Vector3(.182,.0,.842),Vector3.BACK,.308,"valvepaint")
	var foot:=Vector3(2.194,.0,.229)
	box(west,foot+Vector3.UP*1.205,Vector3(1.474,2.41,.379),"coach",true)
	for i in 3:
		var q:=foot+Vector3(.471*(i-1),1.205,.204)
		box(west,q,Vector3(.448,2.302,.041),"trunk")
		box(west,q+Vector3.BACK*.029,Vector3(.424,2.267,.046),"coach")
		for j in 8:
			box(west,q+Vector3(.0,.691+j*.044,.069),Vector3(.276,.025,.038),"iron",false,Vector3(.362,0,0))
		rod(west,q+Vector3(.134,-.131,.099),q+Vector3(.134,.066,.099),.012,"fastener",10)
		for y in [-.127,.074]:
			rod(west,q+Vector3(.134,y,.055),q+Vector3(.134,y,.101),.012,"bronze",10)
		gear.label(west,"relay_no",q+Vector3(.0,.378,.057),.222,.087,Vector3.ZERO,{"patina":.86})
	gear.label(west,"reserve",foot+Vector3(0,2.611,.002),1.136,.281)
	for x in [-2.008,.0,2.067]:
		var p:=Vector3(x,3.641,.17)
		prefab(west,parts.FanBox,p)
		gear.label(west,"air",p-Vector3.UP*.664+Vector3.BACK*.003,.723,.11)
		solid(west,p,Vector3(.926,.931,.288))
	var bar:=Vector3(-.241,4.44,.0)
	for j in 5:
		var a:=bar+Vector3(-3.013,.071*j,.432)
		rod(west,a,a+Vector3.RIGHT*6.489,.029,"jacket",9)
		for k in 6:
			var pos:=a+Vector3.RIGHT*(.353+k*1.121)
			rod(west,pos,pos+Vector3.RIGHT*.042,.038,"fastener",8)
	for s in [-1,1]:
		var x:float=18+s*2.46
		box(self,Vector3(x,4.926,-10.07),Vector3(.227,.292,6.536),"trunk")
		box(self,Vector3(x,4.768,-10.07),Vector3(.474,.081,6.536),"bore")
		for j in 6:
			var p:=Vector3(x,5.188,-7.113-j*1.129)
			box(self,p,Vector3(.088,.877,.132),"iron")
			if s==-1:
				box(self,Vector3(18,5.311,p.z),Vector3(6.983,.443,.113),"rust")
				box(self,Vector3(18,5.062,p.z),Vector3(6.993,.071,.296),"bore")

func valve_hit(point:Vector3,normal:Vector3,_direction:Vector3,gun:int):
	blast=0.
	burst_count+=1
	drive=-6.813 if gun==1 else -4.765
	gush.emitting=true
	w.game.scatter.sparks(point,normal,18,false)
	w.game.sfx.at("escape",point,-7.7,rng.randf_range(.917,1.043),3.7)

func add_fans():
	for x in [20.008,18.,15.933]:
		var node:Node3D=pivot(self,Vector3(x,4.361,-7.102),Vector3(0,PI,0))
		var fan:MeshInstance3D=prefab(node,parts.Vanes,Vector3.ZERO)
		fan.rotation.z=rng.randf_range(-PI,PI)
		fans.append(fan)


func lighting():
	plaque_light=point(self,Vector3(20.863,3.291,CENTRE),"ffad59",3.416,4.783,true)
	plaque_light.light_volumetric_fog_energy=.643
	plaque_light.shadow_normal_bias=.21
	fx.vapor(Vector3(20.881,3.284,CENTRE),1.45,1.67,"ffa64c",.176,.037)
	var wall:=Vector3(13.266,3.372,-9.327)
	box(self,wall,Vector3(1.151,.081,.229),"bore")
	for i in [-1,1]:
		var pin:Vector3=wall+Vector3.RIGHT*.495*i
		rod(self,pin,pin+Vector3.UP*.397,.017,"fastener",8)
		box(self,pin-Vector3.UP*.069,Vector3(.074,.141,.227),"bore")
	for s in [-1,1]:
		var a:=wall-Vector3.RIGHT*.476+Vector3(0,-.077,s*.048)
		rod(self,a,a+Vector3.RIGHT*.947,.024,"tube" if s==1 else "opalglass",12)
	ambient=point(self,wall-Vector3.UP*.221,"bddfdc",1.471,4.396,true)
	ambient.light_volumetric_fog_energy=.258
	ambient.shadow_normal_bias=.33
	var p:=spot(self,Vector3(9.679,3.026,-9.717),Vector3(11.873,1.66,-11.843),"ffc884",1.861,5.654,55.8,false)
	p.light_volumetric_fog_energy=.086
	var glint:=point(self,Vector3(17.162,3.48,-9.124),"85bbc5",.748,4.996)
	glint.light_volumetric_fog_energy=.486
	var upper:=spot(self,Vector3(18,3.825,-8.892),Vector3(18,4.382,-7.12),"9dc0d1",1.362,5.347,59.42,true)
	upper.light_volumetric_fog_energy=.273
	gush=fx.spray(Vector3(15.021,1.132,-11.51),Vector3(.023,.037,.021),147,.512,"cddae3",Vector2(.242,.169),Vector2(1.622,5.206),-.863,.315,{"direction":Vector3(.981,.131,.184),"spread":15.715,"drag":3.35,"add":false})
	gush.emitting=false
	gush.preprocess=0.
	for i in 4:
		var jet:MeshInstance3D=fx.vapor(Vector3(15.437+i*.359,1.22+i*.099,-11.413+i*.04),1.186+i*.366,.783+i*.349,"bfcbce",.0,.38,{"flow":Vector2(.987,-.278),"falloff":1.74,"softness":.311})
		jet.visible=false
		condensing.append(jet)
	steam=fx.vapor(Vector3(15.137,1.192,-11.391),1.865,1.089,"b3c1c3",.39,.14,{"flow":Vector2(.761,-.217),"falloff":1.945,"softness":.221})
	fx.vapor(Vector3(15.423,1.41,-11.218),1.238,1.929,"8f9ea1",.195,.078,{"flow":Vector2(.481,-.835),"falloff":1.634})
	fx.spray(Vector3(15.022,1.133,-11.481),Vector3(.04,.023,.04),41,.84,"c1d3d5",Vector2(.167,.112),Vector2(.362,1.272),-.216,.142,{"direction":Vector3(.97,.1,.041),"spread":27.,"drag":.991,"add":false})
	fx.spray(Vector3(12.038,3.274,-10.936),Vector3(.09,.021,.064),12,.963,"c5d8da",Vector2(.008,.127),Vector2(.081,.344),8.314,.372,{"direction":Vector3.DOWN,"spread":6.2})
	fx.spray(Vector3(12.945,2.574,-9.67),Vector3(2.348,.391,1.274),38,4.92,"b6c8c0",Vector2(.013,.012),Vector2(.076,.224),.144,.353,{"direction":Vector3.RIGHT})
	
func _physics_process(dt:float):
	if not w.game.player or w.game.mode!=w.game.PLAY:return
	var p:Vector3=w.game.player.position
	visible=p.z> -23.5 and p.x<23.2
	if not visible:return
	counter+=dt
	var fed:bool=w.relay.connected
	spin_rate=move_toward(spin_rate,12.4 if fed else .0,dt*4.631)
	local_effects(dt,p)
	for j in fans.size():
		if j!=2:fans[j].rotation.z-=spin_rate*dt*(1.-.142*j)
	ambient.light_energy=1.473*(1. if fed else .89+.043*sin(counter*74.)-.038*sin(counter*31.71))
	plaque_light.light_energy=3.416+.039*sin(counter*63.1)
	steam.mesh.material.set_shader_parameter("opacity",.417+.078*sin(counter*3.1)+.057*sin(counter*2.7))


func local_effects(dt:float,p:Vector3):
	if extractor and spin_rate>.0:
		if extractor.stream_paused:extractor.stream_paused=false
		var t:=clampf(spin_rate/12.4,.001,1.)
		extractor.volume_db=-21.42+linear_to_db(t)
		extractor.pitch_scale=.41+.59*t
	next_drip-=dt
	if next_drip<0.:
		next_drip=rng.randf_range(.526,2.638)
		if p.distance_squared_to(Vector3(12.04,.73,-10.96))<81.:
			var point:=Vector3(12.+rng.randf_range(-.1,.08),.773,-10.941)
			w.game.sfx.at("drip%d"%rng.randi_range(0,2),point,-12.1,rng.randf_range(.94,1.121),2.93)
			w.game.scatter.splash(point,6,.391)
	if blast>=.0:
		blast+=dt
		drive*=exp(-dt*3.976)
		handwheel.rotation.z+=drive*dt
		if blast>.774:gush.emitting=false
		for i in condensing.size():
			var a:float=blast-.076*i
			var op:=smoothstep(.0,.148,a)*(1.-smoothstep(.39+i*.074,1.471+i*.229,a))
			var jet:MeshInstance3D=condensing[i]
			jet.visible=op>.0001
			jet.position.y=1.169+i*.111+maxf(.0,a)*(.206+i*.086)
			jet.position.x=15.437+i*.359+maxf(.0,a)*.283
			jet.mesh.material.set_shader_parameter("opacity",op*.731)
		if blast>=1.471+(.229+.076)*(condensing.size()-1):
			for jet in condensing:jet.visible=false
			blast=-1.
