extends "res://geo.gd"
const DECK:=.72
var world
var game
var time:=.0
var fx
var lamps:=[]
var waterfall:=[]
var steam:=[]
var decals:=[]
var arc_t:=0.0
var coach
var pair

func populate(w):
	world=w
	game=w.game
	mats=w.mats
	rng.seed=40103
	baking=true
	build_station()
	flush()
	if bool(game.get("mobile_exploration")):
		return
	fx=preload("res://atmosphere.gd").new()
	add_child(fx)
	waterworks()
	coach=preload("res://coach.gd").new()
	add_child(coach)
	coach.populate(w)
	if pair == null:
		pair=preload("res://pair.gd").new()
	add_child(pair)
	pair.mount(game)
	
func build_station():
	var s:=self
	draw_layers=2
	box(s,Vector3(3.2,-.26,0),Vector3(13.6,.52,36),"tunnel",true)
	box(s,Vector3(0,.026,1),Vector3(6.6,.045,34),"railbed")
	draw_layers=1
	box(s,Vector3(-3.59,2.55,0),Vector3(.5,5.64,36),"mural",true)
	for z in [-17.2,17.4]:
		box(s,Vector3(3.2,3.8,z),Vector3(13.8,8.6,.81),"tunnel",true)
		box(s,Vector3(0,2.8,z+(.48 if z<0 else -.48)),Vector3(5.8,5.7,.28),"iron")
	box(s,Vector3(9.71,2.74,5.1),Vector3(.46,5.6,25.8),"slate",true)
	box(s,Vector3(9.71,2.74,-14.9),Vector3(.46,5.6,6),"slate",true)
	box(s,Vector3(9.71,4.87,-9.9),Vector3(.46,1.96,4.4),"slate",true)
	vault(s)
	box(s,Vector3(7.54,5.21,0),Vector3(4.4,.51,36),"tunnel")
	# Low boarding ramp and the transverse access to the plant room.
	draw_layers=2
	box(s,Vector3(6.1,DECK*.5,.0),Vector3(7.15,DECK,35),"tilefloor")
	solid(s,Vector3(6.1,DECK*.5,0),Vector3(7.15,DECK,35))
	draw_layers=1
	for i in 4:
		var p:=Vector3(-3.15,3.15+i*.285,-16.7)
		rod(s,p,p+Vector3(0,0,33),.094+i*.011,"rust")
		for n in 9:
			rod(s,p+Vector3(0,0,n*4),p+Vector3(0,0,n*4+.087),.142+i*.008,"iron")
	if bool(world.game.get("mobile_exploration")):
		for z in [-12.0, -4.0, 4.0, 12.0]:
			wall_lamp(s, Vector3(9.43, 2.45, z), 1.25, 4.8)
	else:
		wall_utilities(s)
	track_details(s)
	pump_gate(s)
	if not bool(world.game.get("mobile_exploration")):
		station_light(s)

func arch_pt(a:float,offset:float,z:float) -> Vector3:
	return Vector3(1.09+(4.46-offset)*cos(a),3.7+(3.46-offset)*sin(a),z)

func vault(s:Node3D):
	var n:=36
	for i in n:
		var a:=PI*i/n
		var b:=PI*(i+1)/n
		var p:=arch_pt(a,0,0)
		var q:=arch_pt(b,0,0)
		if i<10 or i>22:
			beam(s,p,q,.445,36,"stone")
	for j in 7:
		var z:=j*5.25-15.7
		for i in n:
			var a:=PI*i/n
			var b:=PI*(i+1)/n
			var dim:=.032*sin(.06*i)
			if j==2 and i>=11 and i<=22: continue
			for r in [.267,.663]:
				var p:=arch_pt(a,r,z)
				var q:=arch_pt(b,r,z)
				beam(s,p,q,.086,.291,"rust")
				beam(s,p-Vector3.BACK*.104,q-Vector3.BACK*.104,.122,.037,"conduit")
				beam(s,p+Vector3.BACK*.114,q+Vector3.BACK*.114,.116,.047,"conduit")
			var u:=arch_pt(a,.248,z)
			var v:=arch_pt(a,.676,z)
			beam(s,u,v,.068,.186,"iron")
			if i%6==0:
				beam(s,u+Vector3.BACK*.098,v+Vector3.BACK*.098,.195,.093,"rust")
			if j>=1 and j<=5:
				for k in [.30,.632]:
					var anchor:=arch_pt(a,k,z)
					rod(s,anchor-Vector3.BACK*.168,anchor+Vector3.BACK*.168,.028,"steel",7)
				if i%2==0:
					beam(s,u+Vector3.BACK*.055,arch_pt(b,.676+dim,z+.055),.051,.095,"rust")
				else:
					beam(s,v+Vector3.BACK*.055,arch_pt(b,.25+dim,z+.055),.051,.095,"rust")
		for side in [-1,1]:
			var x:float=1.09+side*4.02
			box(s,Vector3(x,3.776,z),Vector3(.48,.27,.54),"iron")
			box(s,Vector3(x,3.678,z),Vector3(.66,.071,.66),"rust")
		if j!=2:
			var top:=arch_pt(PI*.5,.485,z)
			rod(s,top-Vector3.BACK*.18,top+Vector3.BACK*.17,.269,"iron",20)
			for side in [-1,1]:
				ring(s,top+Vector3.BACK*side*.17,Vector3.BACK,.209,.029,"brass",24,6)
				for k in 5:
					var v:=Vector3(cos(k*TAU/5.0),sin(k*TAU/5.0),0)*.169
					rod(s,top+Vector3.BACK*side*.183,top+v+Vector3.BACK*side*.183,.027,"brass",6,.34)
	# Broken perimeter and exposed service pipes through the collapsed opening.
	for j in 4:
		var x:float=-.81+.38*j
		rod(s,Vector3(x,6.52,-10.65),Vector3(x,6.42,-4.32),.127 if j==0 else .058,"iron")
		if j!=0:
			rod(s,Vector3(x,6.42,-4.32),Vector3(x+.113*j,5.56+j*.22,-3.86),.059,"rust")
	flange(s,Vector3(-.81,6.42,-4.63),Vector3.BACK,.133)
	bend(s,Vector3(-.81,6.42,-4.32),Vector3(-.81,6.42,-3.33),Vector3(-.81,6.02,-3.33),.13,"rust")
	rod(s,Vector3(-.81,6.08,-3.33),Vector3(-.81,5.78,-3.33),.13,"rust")
	ring(s,Vector3(-.81,5.78,-3.33),Vector3.UP,.126,.024,"iron")
	for i in 12:
		var p:=Vector3(rng.randf_range(-.52,3.51),rng.randf_range(6.6,7.3),rng.randf_range(-1.14,-.96))
		var q:=p+Vector3(rng.randf_range(-.71,.71),rng.randf_range(-1.1,.2),rng.randf_range(-5.09,-2.61))
		cable(s,p,q,rng.randf_range(.536,1.64),rng.randf_range(.009,.027),"black",11)

func wall_utilities(s:Node3D):
	box(s,Vector3(-3.31,.282,.0),Vector3(.134,.53,34),"tunnel")
	box(s,Vector3(-3.26,.531,.0),Vector3(.174,.078,34),"iron")
	box(s,Vector3(-3.29,3.017,.0),Vector3(.089,.12,34),"slate")
	var gear=world.gear
	gear.finish("fitting","604d3f",.447,.633,.93,.87,1.091,gear.Bluing,{"world_space":true,"gloss":.338})
	gear.finish("enamelled","bfb298",.451,.282,.711,.803,.697,gear.Paint,{"world_space":true})
	gear.finish("cork","3e3932",.459,.188,.251,.431,.577,gear.Bluing,{"world_space":true})
	gear.finish("lacquer","86311a",.397,.297,.63,.831,.437,gear.Paint,{"world_space":true})
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://shaders/bulb.gdshader")
	glass.set_shader_parameter("fields",gear.Fields)
	var pieces:Dictionary=gear.library(preload("res://art/fittings.glb"),{"carbrim":gear.treatments.brass,"carpipe":gear.treatments.nut,"foglight":glass})
	for z in [-13.48,-8.19,-2.28,6.24,14.4]:
		var p:=Vector3(-3.08,.04,z)
		prefab(s,pieces.WallPipe,p)
		prefab(s,pieces.WallBreaker,p)
		solid(s,p+Vector3(.0,1.526,.0),Vector3(.262,3.124,.303))
		solid(s,p+Vector3(-.119,1.683,.478),Vector3(.256,.619,.438))
		gear.label(s,"hazard",p+Vector3(-.048,1.719,.493),.194,.164,Vector3(0,PI/2,-.014),{"tears":.643,"patina":.78})
		var lamp_pos:=p+Vector3(.591,2.583,.173)
		prefab(s,pieces.Sconce,lamp_pos)
		var light:=point(s,lamp_pos+Vector3(.113,-.066,0),"ffad59",3.9 if z>0 else 1.7,6.5)
		light.light_volumetric_fog_energy=.88
		light.light_size=.155
		light.light_specular=.311 if z<0. else .654
		lamps.append(light)
	for z in range(-16,17,2):
		box(s,Vector3(-3.08,3.59,z),Vector3(.49,1.08,.065),"iron")
	for i in 2:
		cable(s,Vector3(-2.87,4.27,-8.18),Vector3(4.91,4.66,-10.68-i),.912+i*.19,.028,"black",18)

func track_details(s:Node3D):
	for k in 13:
		var z:=rng.randf_range(-15,13)
		var x:=rng.randf_range(-2.91,-2.16)
		rod(s,Vector3(x,.096,z),Vector3(x+rng.randf_range(-.53,.61),.129,z+1.3),.015,"conduit",6)


func pump_gate(s:Node3D):
	var p:=pivot(s,Vector3(.34,0,-15.92))
	for side in [-1,1]:
		var x:float=side*1.49
		box(p,Vector3(x,2.38,.0),Vector3(2.94,4.76,.39),"coach",true)
		for dx in [-1.34,.0,1.34]:
			box(p,Vector3(x+dx,2.38,.233),Vector3(.14,4.74,.19),"iron")
		for y in [.32,2.39,4.54]:
			box(p,Vector3(x,y,.237),Vector3(2.96,.28,.188),"iron")
		for i in 2:
			beam(p,Vector3(x+1.31*side,.49+2.13*i,.24),Vector3(x-1.31*side,2.25+2.07*i,.24),.146,.23,"rust")
		box(p,Vector3(3.12*side,2.38,.12),Vector3(.36,4.85,.61),"stone",true)
	box(p,Vector3(.0,4.79,.366),Vector3(7.13,.207,1.26),"rust")
	rung_rail(p,Vector3(-3.31,4.85,.97),Vector3(3.13,4.85,.97),.93,8)
	rod(p,Vector3(.0,5.64,.13),Vector3(.0,5.64,.89),.145,"iron")
	valve(p,Vector3(.0,5.64,.89),Vector3.BACK,.693,"yellow")
	ladder(p,Vector3(-2.39,.123,.79),4.87)
	sign3(p,Vector3(0,2.449,.358),MetroText.t("З А Т В О Р     0 7","G A T E     0 7"),.193)
	box(s,Vector3(5.2,2.64,-13.55),Vector3(7.45,3.8,.34),"slate",true)
	solid(s,Vector3(6.92,1.871,-12.825),Vector3(3.43,2.441,1.28))
	for z in [-12.28,-12.64]:
		ladder(s,Vector3(5.762,.736,z),3.14,-PI/2,.27)
	# Vestibule landing. The only opening across the service track is through the cab.
	for side in [-1,1]:
		var z:float=-9.79+side*.872
		box(s,Vector3(9.474,1.94,z),Vector3(1.109,2.454,.115),"iron",true)
		box(s,Vector3(9.574,2.914,z+side*.377),Vector3(.28,4.121,.844),"tunnel",true)
	box(s,Vector3(9.498,3.169,-9.789),Vector3(.824,.823,2.451),"iron",true)

func station_light(s:Node3D):
	var aperture=preload("res://aperture.gd").new()
	add_child(aperture)
	aperture.populate(world)
	var track=preload("res://railway.gd").new()
	add_child(track)
	track.populate(world)
	var platform=preload("res://platform.gd").new()
	add_child(platform)
	platform.populate(world)
	for i in 3:
		rod(s,Vector3(.42*i+1.68,7.4,-7.41),Vector3(.42*i+1.65,7.4,.513),.081,"iron")
	var shaft:=spot(s,Vector3(2.35,8.52,-4.01),Vector3(-.72,.0,-3.39),"b4ecff",28,16,27)
	shaft.light_volumetric_fog_energy=2.69
	shaft.spot_attenuation=.81
	shaft.shadow_bias=.013
	for i in 4:
		var ray:=spot(s,Vector3(1.12+.6*i,6.26,-3.62),Vector3(-1.55+i*.44,0,-2.61),"edffff",3.1,8.55,3.52+i*.38,false)
		ray.light_volumetric_fog_energy=4.2
	var sky_fill:=point(s,Vector3(-.183,4.12,-4.0),"8fd4ec",4.1,8.3)
	sky_fill.light_volumetric_fog_energy=.93
	point(s,Vector3(1.3,3.24,-12.62),"8edcdd",7.21,9.34)
	var key:=spot(s,Vector3(-2.41,3.26,6.42),Vector3(-.44,0,4.21),"ffb870",6.53,7.13,54)
	key.light_volumetric_fog_energy=.37
	var warm:=point(s,Vector3(-1.67,1.71,6.51),"ffae5e",1.01,4.55)
	warm.light_volumetric_fog_energy=.27
	var portal:=spot(s,Vector3(5.49,3.82,-2.14),Vector3(1.84,.531,-1.96),"ffb465",6.12,8.5,36)
	portal.light_volumetric_fog_energy=.64
	wall_lamp(s,Vector3(9.914,3.42,-9.81),2.34,6.42)

func waterworks():
	var q:=Vector3(-.81,5.845,-3.33)
	for i in 5:
		fx.stream(q+Vector3(rng.randf_range(-.082,.082),0,rng.randf_range(-.086,.086)),.032,.22+.051*i,i*1.25,"a8e3f7",.72 if i<2 else .42,rng.randf_range(.85,1.08),.09)
	for i in 9:
		fx.stream(Vector3(rng.randf_range(-1.73,-.348),6.64,-3.82+rng.randf()*.77),.068,rng.randf_range(.021,.071),0,"d5f9ff",.52,rng.randf_range(.66,1.24))
	var at:=Vector3(-.78,.11,-3.31)
	fx.spray(at,Vector3(.32,0,.26),389,.66,"c5eaff",Vector2(.016,.047),Vector2(.82,3.54),9.81,.81,{"spread":72.0})
	fx.spray(Vector3(-.811,6.51,-3.34),Vector3(.77,.023,.34),539,1.26,"dfffff",Vector2(.017,.113),Vector2(.26,1.5),9.81,.41,{"direction":Vector3.DOWN,"spread":12.0})
	fx.spray(Vector3(0,3.7,-3.9),Vector3(2.34,2.4,1.45),295,4.52,"c7efff",Vector2(.026,.026),Vector2(.018,.245),.021,.39)
	for i in 5:
		fx.vapor(at+Vector3(0,.35+i*.099,.0),3.35+i*.421,.74+i*.334,"bddcec",.62,.243+i*.013,{"flow":Vector2(.2,-1.),"falloff":2.4})
	fx.vapor(Vector3(1,.41,-6.73),12.46,2.03,"80b0ba",.46,.036)
	fx.vapor(Vector3(-.11,1.4,-12.1),10.75,4.17,"789699",.46,.026)
	fx.vapor(Vector3(2.4,1.1,-.41),6.68,1.24,"83adbb",.29,.061)
	fx.beam(Vector3(2.14,7.36,-4.01),Vector3(-1.48,-.41,-3.05),1.29,1.59,"8bdcf3",.159,.98)
	for i in 7:
		var a:=Vector3(1.01+.396*i,7.18,-4.16+rng.randf_range(-.56,.54))
		fx.beam(a,a+Vector3(-4.2,-7.77,.5),.041+.01*i,rng.randf_range(.11,.34),"e6faff",rng.randf_range(.121,.39),.72)
	for light in lamps:
		fx.spray(light.position,Vector3(.93,.8,1.04),36,5.22,"ffe2a1",Vector2(.024,.024),Vector2(.04,.18),.022,.42)
		fx.vapor(light.position+Vector3.RIGHT*.14,1.57,1.62,"ff9c36",.27,.018,{"gain":1.24,"softness":.08})
