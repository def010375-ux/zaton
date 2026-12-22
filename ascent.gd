extends "res://masonry.gd"

const DECK:=.72
const TOP:=7.72
const MID:=-39.
const STEPS:=40
const RISE:=.175
const TREAD:=.35
const GRADE:=.463647609
const RIBS:=[24.287,27.75,31.445,34.641,37.889]
const Unit=preload("res://art/ascent.glb")
const Lantern=preload("res://art/caged_light.glb")
const StoneShader=preload("res://shaders/caststone.gdshader")
const Crown=preload("res://autumn.gd")

var w
var gear
var parts:Dictionary
var locks:Dictionary
var fx
var leaf
var beams:=[]
var work_lights:=[]
var top_light:SpotLight3D
var bounce:OmniLight3D
var sun_portal:Node3D
var daylight:Node3D
var time:=.0
var lamps:=[]
var stone:ShaderMaterial

static func grade(x:float)->float:
	return DECK+clampf(x-24.,.0,14.)*.5

static func ground(p:Vector3)->float:
	return DECK+clampi(ceili((p.x-24.)/TREAD),0,40)*RISE

static func corridor(p:Vector3)->Vector3:
	var d:=.0
	if p.x>36.18 and p.x<38.36:
		d=smoothstep(36.18,36.64,p.x)*.46
	p.z=clampf(p.z,MID-1.812+d,MID+1.812-d)
	p.y=minf(p.y,grade(p.x)+3.314-absf(MID-p.z)*.341)
	return p

func populate(world):
	w=world
	gear=world.gear
	mats=world.mats
	rng.seed=8643912
	locks=w.passage.parts
	stone=ShaderMaterial.new()
	stone.shader=StoneShader
	stone.set_shader_parameter("base_map",w.surfaces.BASE[0])
	stone.set_shader_parameter("fields",gear.Fields)
	stone.set_shader_parameter("patina",w.surfaces.Patina)
	parts=gear.library(Unit,{"marble":stone})
	w.surfaces.enamel("stairwall","245961",{"tile":Vector2(.205,.194),"origin":Vector2(.0,-DECK),"stripe":Color("264441"),"age":.936,"graded":true,"fracture":.772,"wet_coat":.926,"line_height":1.139,"waterline":.077})
	w.surfaces.limewash("milk","d9d4c7",{"slope":true,"base_y":DECK+1.26,"age":.862,"span":3.117})
	fx=preload("res://atmosphere.gd").new()
	add_child(fx)
	baking=true
	foundations()
	sidewalls()
	frames()
	rails()
	ducts()
	door()
	kerb()
	plant()
	finish_blocks(self)
	flush()
	season()
	illumination()

func foundations():
	box(self,Vector3(22.834,.427,MID),Vector3(2.878,.583,4.146),"slate",true)
	solid(self,Vector3(31,4.066,MID),Vector3(15.936,.28,4.151),Vector3(0,0,GRADE))
	box(self,Vector3(31,3.911,MID),Vector3(15.921,.456,4.124),"tunnel",false,Vector3(0,0,GRADE))
	draw_layers=2
	for i in STEPS:
		var step:=Vector3(24.+i*TREAD,DECK+RISE*(i+1),MID)
		var unit:Mesh=parts["Riser%d"%((i*3+floori(i/5.))%4)]
		prefab(self,unit,step)
		if i==0 or i==39:
			for j in 17:
				box(self,step+Vector3(.058,-.0048,-1.755+.222*j),Vector3(.064,.013,.162),"yellow")
	draw_layers=1
	# The yard floor starts at x=38. Keep the ramp clear up to the exact crest.
	box(self,Vector3(38.411,7.679,MID),Vector3(.811,.086,4.147),"tilefloor")
	for side in [-1,1]:
		var z:float=MID+side*2.013
		solid(self,Vector3(30,5.25,z),Vector3(16.671,11.632,.317))
		box(self,Vector3(22.809,2.77,z),Vector3(2.683,4.274,.365),"milk")
		box(self,Vector3(22.809,1.293,z-side*.198),Vector3(2.693,1.339,.066),"stairwall")
		box(self,Vector3(22.815,1.997,z-side*.197),Vector3(2.707,.088,.113),"bore")
		box(self,Vector3(22.817,.83,z-side*.207),Vector3(2.728,.242,.118),"slate")
	# Upper service vestibule floor and box above the shutter.
	box(self,Vector3(22.889,4.78,MID),Vector3(2.881,.327,4.503),"tunnel",true)
	box(self,Vector3(21.782,4.296,MID),Vector3(.41,.977,4.462),"tunnel")
	box(self,Vector3(21.962,4.096,MID),Vector3(.154,.226,3.979),"trunk")


func wall_band(begin:float,end:float,sign1:float,lo:Vector2,hi:Vector2,key:String,offset:=1.921,thick:=.294):
	var z:=MID+offset*sign1
	block([Vector3(begin,lo.x,z),Vector3(begin,hi.x,z),Vector3(end,hi.y,z),Vector3(end,lo.y,z)],Vector3.BACK*sign1*thick,key)

func sidewalls():
	for s in [-1.,1.]:
		var a:=24.
		for x in [33.179,35.919]:
			var left:float=x-.961
			var right:float=x+.961
			var origin:=Vector2(grade(a),grade(left))
			wall_band(a,left,s,origin-.36*Vector2.ONE,origin+4.62*Vector2.ONE,"milk")
			var c:float=grade(x)+2.871
			var base:=Vector2(grade(left),grade(right))
			wall_band(left,right,s,base-.412*Vector2.ONE,Vector2.ONE*(c-.689),"milk")
			wall_band(left,right,s,Vector2.ONE*(c+.689),base+Vector2.ONE*4.62,"milk")
			var pos:=Vector3(x,c,MID+1.984*s)
			prefab(self,parts.Lightwell,pos,Vector3(0,0 if s<0 else PI,0))
			for j in [-1,1]:
				box(self,pos+Vector3(.961*j,0,0),Vector3(.084,1.538,.381),"stone")
				box(self,pos+Vector3(0,.749*j,0),Vector3(2.093,.138,.414),"stone")
				box(self,pos+Vector3(0,.714*j,-.225*s),Vector3(2.161,.066,.132),"slate")
			a=right
		var ending:=Vector2(grade(a),TOP)
		wall_band(a,38.309,s,ending-.412*Vector2.ONE,ending+4.62*Vector2.ONE,"milk")
		var run:=Vector2(DECK,TOP)
		wall_band(24.,38.,s,run-Vector2.ONE*.059,run+Vector2.ONE*1.358,"stairwall",1.877,.086)
		wall_band(24.,38.,s,run-Vector2.ONE*.099,run+Vector2.ONE*.213,"slate",1.853,.071)
		wall_band(24.,38.,s,run+Vector2.ONE*1.351,run+Vector2.ONE*1.409,"bore",1.838,.127)
		wall_band(24.,38.,s,run+Vector2.ONE*1.409,run+Vector2.ONE*1.437,"stone",1.825,.151)
		for j in 17:
			var x:=24.072+.849*j
			var v:=Vector3(x,grade(x)+1.377,MID+1.845*s)
			rod(self,v,v-Vector3.BACK*.029*s,.014,"fastener",7)
	# Straight concrete roof. Inner arches and conduits carry its horizontal joints.
	block([Vector3(23.958,DECK+4.08,MID-2.27),Vector3(38.187,TOP+4.18,MID-2.27),
		Vector3(38.187,TOP+4.531,MID-2.27),Vector3(23.958,DECK+4.431,MID-2.27)],Vector3.BACK*4.54,"tunnel")
	solid(self,Vector3(31,8.52,MID),Vector3(15.924,.439,4.612),Vector3(0,0,GRADE))
	for i in 12:
		var x:=24.172+i*1.211
		box(self,Vector3(x,grade(x)+4.077,MID),Vector3(.094,.071,4.233),"conduit",false,Vector3(0,0,GRADE))
	for i in 4:
		var z:=MID-1.446+i*.977
		box(self,Vector3(31.073,8.242,z),Vector3(15.841,.116,.14),"slate",false,Vector3(0,0,GRADE))

func arch_point(x:float,ang:float,rise:float,delta:float)->Vector3:
	return Vector3(x,grade(x)+rise+(.87+delta)*sin(ang),MID+(1.841+delta)*cos(ang))

func frames():
	for idx in RIBS.size():
		var x:float=RIBS[idx]
		var y:=grade(x)
		var rise:=2.693 if idx!=4 else 2.787
		var depth:=.32 if idx<4 else .554
		var x0:=x-.5*depth
		var profile:="stone" if idx!=4 else "milk"
		var count:=22
		for k in count:
			var a:=PI*float(k)/count
			var b:=PI*float(k+1)/count
			var p:=arch_point(x,a,rise,.0)
			var q:=arch_point(x,b,rise,.0)
			p.x=x0
			q.x=x0
			var ca:=Vector3(x0,y+4.125,p.z)
			var cb:=Vector3(x0,y+4.125,q.z)
			block([p,q,cb,ca],Vector3.RIGHT*depth,profile)
			var pad:=.006 if idx==4 else .003
			var p1:=arch_point(x,a+pad,rise,-.027)
			var q1:=arch_point(x,b-pad,rise,-.027)
			var p2:=arch_point(x,a+pad,rise,.201)
			var q2:=arch_point(x,b-pad,rise,.201)
			for s in [-1.,1.]:
				var side:Vector3=Vector3.RIGHT*s*(depth*.5-.031)
				block([p1+side,q1+side,q2+side,p2+side],Vector3.RIGHT*s*.084,"slate" if idx!=4 else "stone")
		box(self,Vector3(x,y+4.158,MID),Vector3(depth+.028,.267,4.111),"stone")
		for s in [-1.,1.]:
			var z:float=MID+1.847*s
			var mid:=Vector3(x,y+rise*.5,z)
			box(self,mid,Vector3(depth,rise,.16),profile)
			box(self,Vector3(x,y+rise,z),Vector3(depth+.162,.153,.361),"stone")
			box(self,Vector3(x,y+rise-.09,z),Vector3(depth+.103,.04,.268),"slate")
			box(self,Vector3(x,y+.166,z),Vector3(depth+.097,.323,.198),"slate")
			for k in [-1.,1.]:
				rod(self,Vector3(x+.124*k,y+rise-.056,z-.173*s),Vector3(x+.124*k,y+rise-.056,z-.194*s),.029,"bore",6)
	if gear.sources.has(w.passage.Prints):
		var sign_at:=Vector3(23.627,4.196,MID)
		box(self,sign_at,Vector3(.106,.416,2.38),"bore")
		for dir in [-1,1]:
			var hanger:=sign_at+Vector3(0,.168,.987*dir)
			rod(self,hanger,hanger+Vector3.UP*.286,.016,"fastener",8)
			box(self,hanger+Vector3.UP*.251,Vector3(.171,.084,.144),"bore")
		gear.label(self,"shield",sign_at-Vector3.RIGHT*.054,2.284,.371,Vector3(0,-PI*.5,0),{"emission":.408,"patina":.527})
		gear.label(self,"depth",Vector3(22.874,2.756,-40.824),.81,.215,Vector3.ZERO,{"patina":.871})


func rails():
	for s in [-1.,1.]:
		var z:float=MID+1.702*s
		var beg:=Vector3(24.,DECK+1.038,z)
		var end:=Vector3(37.525,grade(37.525)+1.038,z)
		var rise:=(end-beg).normalized()
		var control:=beg-Vector3.RIGHT*.213
		var run:=control-Vector3.RIGHT*1.217
		rod(self,run,control,.04,"rust",16)
		rod(self,run-Vector3.RIGHT*.028,run+Vector3.RIGHT*.033,.053,"fastener",15)
		bend(self,run,run-Vector3.RIGHT*.263,run-Vector3.RIGHT*.263+Vector3.BACK*s*.19,.041,"bore",8,14)
		bend(self,control,beg,beg+rise*.137,.04,"rust",8,14)
		rod(self,beg+rise*.087,end,.04,"rust",16)
		bend(self,end,end+rise*.172,end+rise*.172+Vector3.BACK*s*.236,.041,"bore",10,14)
		for j in 9:
			var p:=beg.lerp(end,(j+.36)/9.)
			var q:Vector3=p+Vector3.BACK*.174*s
			var turn:=Vector3(.0,.0,.0) if s<0 else Vector3(.0,PI,-GRADE*2.)
			prefab(self,parts.Hook,q,turn)
			if j%3!=0:
				rod(self,p+rise*.051,p+rise*.073,.044,"brass",16)
		for j in 2:
			var p:=run+Vector3.RIGHT*(.166+.786*j)
			rod(self,p,p+Vector3.BACK*.22*s,.031,"bore",11)
			rod(self,p+Vector3.BACK*.107*s,p+Vector3.BACK*.124*s,.074,"fastener",14)


func ducts():
	for j in 4:
		var y_delta:=2.263+.074*j
		var carry:=Vector3(24.,DECK+y_delta,-40.709)
		var flat:=Vector3(21.972,carry.y,carry.z)
		var cable_end:=Vector3(31.291,grade(31.291)+y_delta,carry.z)
		var size:=.0188 if j!=2 else .026
		var direction:=(cable_end-carry).normalized()
		rod(self,flat,carry,size,"jacket",10)
		rod(self,carry,cable_end,size,"jacket",10)
		for index in 9:
			var p:=carry.lerp(cable_end,(index+.5)/9.)
			rod(self,p,p+direction*.051,size+.012,"fastener",10)
			if j==0:
				box(self,p+Vector3(.013,.109,-.092),Vector3(.043,.348,.24),"bore",false,Vector3(0,0,GRADE))
		bend(self,cable_end,cable_end+direction*.433,cable_end+direction*.433+Vector3.UP*.316,size,"jacket",9,10)
		rod(self,cable_end+direction*.433+Vector3.UP*.316,Vector3(cable_end.x+.387,8.429,-40.711),size,"jacket",9)
	for i in 3:
		var x:float=[25.352,29.168,31.793][i]
		var at:=Vector3(x,grade(x)+1.887,-40.909)
		prefab(self,locks.Coupler,at)
		gear.label(self,"bolt",at+Vector3.BACK*.144,.166,.166,Vector3(.0,.0,.026),{"patina":.933,"tears":.38})
		for k in [-1,1]:
			var q:Vector3=at+Vector3(.087*k,.239,.047)
			var panel:=Vector3(x+.287*k,grade(x+.287*k)+2.325,-40.717)
			bend(self,q,q+Vector3.UP*.241,panel,.021,"jacket",8,9)
			var small:Vector3=q-Vector3.UP*.483
			bend(self,small,small-Vector3.UP*.218,small-Vector3.UP*.219+Vector3.RIGHT*.201*k,.019,"jacket",8,8)
			rod(self,small-Vector3.UP*.219+Vector3.RIGHT*.201*k,small+Vector3(.381*k,-.234,-.163),.019,"jacket",9)
		var g:=Vector3(x+.592,grade(x+.592)+2.181,-37.081)
		if i<2:prefab(self,locks.Louver,g,Vector3(0,PI,0))
	for j in 3:
		var start:=Vector3(21.978,3.728-.143*j,MID+1.549+.036*j)
		var end:=Vector3(24.,4.223+.121*j,start.z)
		rod(self,start,end,.058,"trunk",12)
		var slope:=Vector3(13.974,6.987,.0)
		rod(self,end,end+slope,.058,"trunk",12)
		for k in 6:
			var p:=end+slope*((k+.184)/6.)
			rod(self,p,p+slope*.006,.086,"bore",14)
	# The loose feed cable hangs between the last two ribs, clear of head height.
	for i in 3:
		cable(self,Vector3(32.181,8.721+.057*i,MID+.841+.05*i),Vector3(36.792,10.761+.023*i,MID+1.399+.037*i),.928+.139*i,.014,"jacket",16)

func door():
	for s in [-1.,1.]:
		var pin:=Vector3(37.671,TOP+.017,MID+1.54*s)
		var x:=pin.x
		var z:=pin.z
		var back:=pin+Vector3(.284,1.303,.259*s)
		box(self,back,Vector3(.503,2.733,.468),"stone",true)
		box(self,back+Vector3(-.052,1.358,.0),Vector3(.626,.225,.584),"slate")
		var post:=pin+Vector3(.194,.0,.031*s)
		prefab(self,locks.PressurePost,post,Vector3(0,-s*PI*.5,.0))
		var turn:=Vector3(PI if s==-1 else .0,PI-(.146 if s==-1 else .251)*s,.0)
		var pivot_pt:=pin+Vector3(-.04,2.549 if s==-1 else .0,-s*.041)
		prefab(self,locks.FloodDoor,pivot_pt,turn)
		var pivot_leaf:=pivot(self,pivot_pt,turn)
		solid(pivot_leaf,Vector3(.604,1.263,.0),Vector3(1.235,2.572,.272))
		solid(pivot_leaf,Vector3(.544,1.211,.0),Vector3(.713,.511,.609))
		for y in [.315,1.263,2.236]:
			var p:=pin+Vector3(.051,y,.031*s)
			box(self,p,Vector3(.217,.296,.183),"bore")
		var marker:=pivot_leaf
		if s<0:gear.label(marker,"shield",Vector3(.602,.444,.073),.736,.131,Vector3(0,0,PI),{"patina":.862})

func kerb():
	for s in [-1.,1.]:
		var z:float=MID+2.356*s
		box(self,Vector3(34.991,7.413,z+1.317*s),Vector3(7.21,.54,3.126),"mud")
		# Short returns on the two sides of the arch, between the adjacent houses.
		box(self,Vector3(37.494,8.304,z+.971*s),Vector3(1.194,1.341,2.513),"milk",true)
		box(self,Vector3(37.526,9.047,z+.961*s),Vector3(1.278,.147,2.581),"stone")
		box(self,Vector3(37.971,9.72,MID+2.071*s),Vector3(.773,4.188,.66),"stone",true)
		box(self,Vector3(37.993,11.771,MID+2.071*s),Vector3(.993,.241,.834),"slate")
	box(self,Vector3(38.197,11.891,MID),Vector3(.764,.337,4.84),"slate")
	box(self,Vector3(38.313,11.698,MID),Vector3(.312,.214,4.431),"stone")
	box(self,Vector3(38.308,11.451,MID),Vector3(.321,.381,2.067),"bore")
	gear.label(self,"shield",Vector3(38.474,11.453,MID),2.014,.344,Vector3(0,PI*.5,0),{"patina":.823})


func season():
	leaf=Crown.new()
	add_child(leaf)
	leaf.setup(6482093,ground,Vector3(-1.292,.078,-.15),.41,corridor)
	for j in STEPS:
		var x:=24.+TREAD*j+.173
		var amount:=smoothstep(24.,38.1,x)
		for s in [-1.,1.]:
			var loc:=Vector3(x,grade(x),MID+s*(1.498+.151*sin(j*1.41)))
			var n:=roundi((.131+amount)*rng.randf_range(4.,24.))
			var span:=.31 if x<35.98 else .476
			if x>36.2:loc.z=MID+s*1.221
			leaf.windrow(loc,Vector2(.146,span),n,.443,2 if j%4 else 3,.179)
		for k in roundi(amount*rng.randf_range(.0,7.)):
			var at:=Vector3(x+rng.randf_range(-.079,.089),DECK+RISE*(j+1)+.003,MID+rng.randf_range(-1.288,1.288))
			leaf.settle(at,rng.randf()*TAU,rng.randf_range(.087,.173),rng.randi_range(0,3),rng.randf_range(.267,.936))
	leaf.pack()
	leaf.scatter(AABB(Vector3(33.887,8.733,MID-1.446),Vector3(4.312,1.052,2.822)),AABB(Vector3(23.6,.64,MID-1.957),Vector3(15.716,10.971,3.911)),38,14.31,1,.136)


func illumination():
	# Two protected lights in the lower stairwell, both still on the emergency circuit.
	for j in 2:
		var x:=22.646+j*4.247
		var point_at:=Vector3(x,grade(x)+2.563,-37.136)
		var unit:Node3D=gear.install(Lantern,self,point_at,Vector3(0,PI,0))
		unit.scale=Vector3.ONE*.727
		var light:=point(self,point_at-Vector3.BACK*.296,"ffc878",1.197 if j==0 else .798,4.594,true)
		light.light_volumetric_fog_energy=.22
		light.shadow_bias=.046
		light.shadow_normal_bias=.39
		work_lights.append(light)
	var fill:=point(self,Vector3(27.234,4.534,MID-.63),"5c9da9",1.363,5.344)
	fill.light_volumetric_fog_energy=.4
	daylight=pivot(self)
	for j in 2:
		var x:float=[33.179,35.919][j]
		var y:=grade(x)+2.877
		var path:=Vector3(x,y,MID+2.319)
		var end:=Vector3(x-2.267,y-2.808,MID-1.955)
		var side:=spot(daylight,path,end,"ffc778",5.251,8.448,37.22,true)
		side.light_volumetric_fog_energy=.721
		side.shadow_bias=.016
		side.shadow_normal_bias=.118
		lamps.append(side)
		var stream:MeshInstance3D=fx.beam(path,end,.718,1.336,"ffd692",.128,.67,.149)
		stream.material_override.set_shader_parameter("proximity",1.833)
		beams.append(stream)
		var window_light:=point(daylight,Vector3(x,y,MID-1.438),"bcd4dc",.877,4.453)
		window_light.light_volumetric_fog_energy=.268

	var endpt:=Vector3(29.083,3.664,MID-.634)
	top_light=spot(daylight,Vector3(40.57,11.798,MID+.749),endpt,"ffd498",17.032,22.64,17.1,true)
	top_light.shadow_bias=.01
	top_light.shadow_normal_bias=.18
	top_light.light_volumetric_fog_energy=.226
	top_light.light_cull_mask=3
	top_light.spot_attenuation=1.096
	bounce=point(daylight,Vector3(36.843,9.457,-39.422),"ffd7a3",1.944,6.884)
	bounce.light_volumetric_fog_energy=.312
	# Falloff in direct sunlight is deliberately uneven; shadows from the grilles
	# and the trees outside cut the shaft into narrower patches.
	for j in 3:
		var a:=Vector3(38.304,9.786+.146*j,MID-1.123+1.031*j)
		var end:=a.lerp(endpt,.928+.042*j)
		end.z+=.81*(j-1)
		var beam1:MeshInstance3D=fx.beam(a,end,.613+.086*j,1.243,"ffd489",.078,.851,.141)
		beam1.material_override.set_shader_parameter("proximity",4.216)
		beams.append(beam1)
	fx.vapor(Vector3(38.512,9.472,MID),7.043,5.763,"ffdd9e",.193,.017,{"gain":1.724,"softness":1.349,"falloff":1.528,"min_distance":3.451,"billboard":false}).rotation.y=-PI*.5
	fx.spray(Vector3(33.004,7.708,MID),Vector3(3.043,1.679,1.854),117,4.572,"fff2da",Vector2(.016,.017),Vector2(.317,1.242),.051,.419,{"direction":Vector3.LEFT,"spread":32.53})

func _physics_process(dt:float):
	if not w.game.player or w.game.mode!=w.game.PLAY:return
	var p:Vector3=w.game.player.position
	visible=p.z< -24. and p.z> -89. and p.x<76.
	if not visible:return
	var close:bool=p.x>19.38 and p.x<55.13 and absf(p.z-MID)<16.7
	time+=dt
	if close:
		leaf.tick(dt,p,w.game.player.velocity)
	fx.visible=close
	var flicker:=.969+.011*sin(1.71*time)+.021*sin(time*2.628)
	var band:=1.-smoothstep(35.96,41.01,p.x)
	top_light.light_energy=12.713*flicker*(.272+.728*band)
	work_lights[1].light_energy=.777+.036*sin(58.612*time)


func plant():
	var herb:Dictionary=w.trees.samples
	var root:=Vector3(42.002,TOP-.046,-35.718)
	baking=false
	prefab(w.outdoors,herb.Osier,root)
	baking=true
	solid(self,root+Vector3(.049,.986,-.219),Vector3(.581,2.143,.744),Vector3(-.311,.121,-.073))
	for s in [-1.,1.]:
		for i in 2:
			var x:float=[33.179,35.919][i]
			var y:=grade(x)+2.871
			var turn:=Vector3(0,.0 if s<0 else PI,.0)
			for j in 4:
				if rng.randf()<.135:continue
				var scale3:=rng.randf_range(.481,1.114)
				var p:=Vector3(x-.868+.521*j+rng.randf_range(-.146,.146),y+.631-.17*j,MID+1.794*s)
				prefab(self,herb["Climber"+str((j+i)%3)],p,turn,Vector3(scale3,scale3*rng.randf_range(.75,1.31),scale3))
		for k in 6:
			var p:=Vector3(37.771,11.775,MID+s*(.171+k*.403))
			prefab(self,herb["Climber"+str(k%3)],p,Vector3(0,-PI*.5,.0),Vector3.ONE*rng.randf_range(.252,.931))
		var pos:=Vector3(38.531,11.692,MID+s*2.091)
		prefab(self,herb.Climber2,pos,Vector3(0,PI*.5,.0),Vector3(1.,1.563,1.))
