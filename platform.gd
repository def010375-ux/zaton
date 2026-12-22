extends "res://geo.gd"
const Parts=preload("res://art/platform.glb")
const Stone=preload("res://shaders/column.gdshader")
const Plates=preload("res://graphics/transport.gd")
const DECK:=.72
var world
var gear
var parts:Dictionary
var fx

func marble(key:String,tint:String,absorb:float,shine:float):
	var mat:=ShaderMaterial.new()
	mat.shader=Stone
	mat.resource_name=key
	var props:={"cement":world.surfaces.BASE[0],"moss":world.surfaces.Moss,"patina":world.surfaces.Patina,"stone":Color(tint),"absorb":absorb,"gloss":shine}
	for k in props:mat.set_shader_parameter(k,props[k])
	gear.treatments[key]=mat

func populate(w):
	world=w
	gear=world.gear
	mats=world.mats
	rng.seed=73124
	marble("portland","dad0b9",.762,.473)
	marble("cap","cdbc99",.827,.396)
	marble("marble","b5ab91",.964,.863)
	gear.finish("bronze","cb9246",.359,.653,.319,.852,.714,gear.Bluing,{"edge_metal":Color("f7c37a"),"gloss":.47,"world_space":true})
	gear.finish("ochre","f6b549",.391,.304,.693,.787,.551,gear.Paint,{"world_space":true,"gloss":.611})
	gear.finish("tread","70553c",.474,.031,.083,.314,.911,gear.Wood,{"world_space":true,"gloss":.66,"relief":.011,"edge_metal":Color("ab7757")})
	parts=gear.library(Parts)
	baking=true
	colonnade()
	trap()
	flush()
	fx=preload("res://atmosphere.gd").new()
	add_child(fx)
	for z in [-8.236,-4.126,.642,1.127,4.658,9.279]:
		var height:=rng.randf_range(.526,.608)
		var q:=Vector3(2.346,height,z)
		fx.stream(q,.089,rng.randf_range(.017,.036),.0,"c9e6d9",.359,1.32)
		fx.spray(Vector3(q.x,.077,z),Vector3(.028,.0,.042),8,.315,"b4d7da",Vector2(.009,.027),Vector2(.31,1.183),9.81,.59)

func colonnade():
	for z in [-15.7,-5.2,.05,5.3,10.55,15.8]:
		var p:=Vector3(5.23,DECK,z)
		prefab(self,parts.Stanchion,p)
		prefab(self,parts.WetFoot,p,Vector3(0,PI*(int(z*100)%4)*.5,0))
		solid(self,p+Vector3.UP*2.029,Vector3(.676,4.071,.676))
		solid(self,p+Vector3.UP*.267,Vector3(.922,.535,.919))
		var brace:=Vector3(4.63,3.737,z)
		box(self,brace,Vector3(.447,.111,.561),"rust")
		for side in [-1,1]:
			box(self,brace+Vector3(0,.0,side*.226),Vector3(.387,.133,.029),"iron")
			beam(self,brace+Vector3(.162,-.123,side*.216),brace+Vector3(-.257,.61,side*.216),.062,.056,"iron")
	for z in range(-16,17,2):
		prefab(self,parts["Nosing"+str(rng.randi_range(0,2))],Vector3(2.511,DECK,z))
		if absf(z+2)>1:
			var a:=Vector3(2.446,.435,z)
			rod(self,a,a-Vector3.UP*.217,.026,"iron")
			box(self,a-Vector3.UP*.212,Vector3(.228,.047,.093),"rust")
			for h in [.273,.373]:
				rod(self,Vector3(2.454,h,z-1),Vector3(2.454,h,z+1),.033,"black",8)
	for lamp in [Vector3(3.986,3.408,4.684),Vector3(3.86,3.51,-4.652)]:
		var direct:=spot(self,lamp-Vector3.RIGHT*2.42,lamp+Vector3(1.12,-.374,.28),"a2c9dc",2.99,5.814,42.,false)
		direct.light_volumetric_fog_energy=.068
		direct.light_specular=.284
	var signal_lamp:=point(self,Vector3(4.171,2.638,-2.46),"ffc482",.61,4.97)
	signal_lamp.light_volumetric_fog_energy=.12

func trap():
	prefab(self,parts.Gangway,Vector3(0,0,-1.99))
	var angle:=atan2(.72,2.53)
	solid(self,Vector3(1.414,DECK*.5-.066,-1.99),Vector3(2.868,.18,2.516),Vector3(0,0,angle)).set_meta(&"finish","wood")
	solid(self,Vector3(1.661,.958,-3.22),Vector3(1.973,1.034,.073),Vector3(0,0,angle)).set_meta(&"finish","steel")
	var tag:=pivot(self,Vector3(2.699,2.09,-3.849),Vector3(.0,-.209,-.042))
	plate(tag,Vector3.ZERO,Vector2(1.979,.511),"iron",Vector3.ZERO,false,.086)
	gear.sources.append(Plates)
	gear.label(tag,"substation",Vector3(0,0,.048),1.926,.443,Vector3.ZERO,{"patina":.644,"emission":.2})
	var holder:=Vector3(2.751,DECK,-3.9)
	rod(self,holder,Vector3(2.718,2.243,-3.942),.034,"iron")
	rod(self,holder,holder+Vector3.UP*.43,.061,"yellow")
	box(self,holder,Vector3(.377,.052,.21),"rust")
	solid(self,holder+Vector3.UP*.762,Vector3(.086,1.524,.083)).set_meta(&"finish","steel")
	solid(tag,Vector3(.0,-.04,0),Vector3(1.947,.621,.074)).set_meta(&"finish","steel")
	for x in [-.823,.824]:
		beam(tag,Vector3(.0,-.627,-.077),Vector3(x,.0,-.079),.054,.051,"iron")
		rod(tag,Vector3(x-.086,.252,.007),Vector3(x+.067,.252,.007),.023,"conduit")
	box(tag,Vector3(.0,.263,.056),Vector3(2.038,.036,.223),"rust")
	box(tag,Vector3(.0,.234,.119),Vector3(1.667,.021,.022),"amber")
	var wash:=point(self,Vector3(2.655,2.08,-3.374),"fbb267",.715,1.904)
	wash.light_volumetric_fog_energy=.174
	wash.light_specular=.086
