extends "res://geo.gd"
## The industrial bank. The old ferry starts between this quay and the gap.
const Harbor=preload("res://art/harbor.glb")
const District=preload("res://terrain/summit.gd")
const Summit=preload("res://art/summit.glb")
const Port=preload("res://art/portwork.glb")
const Coat=preload("res://shaders/bank.gdshader")
const QUAY:=3.417
const RIVER:=7.06
const FACE:=-294.76
var w
var gear
var parts:Dictionary
var paint:={}
var buildings:={}
var row:=0
var crane_centres:=[]
var summits:=0

func populate(world):
	w=world
	gear=world.gear
	name="Промышленная сторона"
	position.y=RIVER
	mats=world.mats
	rng.seed=7431
	materials()
	parts=gear.library(Harbor,paint)
	parts.merge(gear.library(Port,paint))
	parts.merge(gear.library(Summit,paint))
	baking=true
	cell_span=Vector3(88.,62.,79.)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	walls()
	for site in District.SITES:
		prefab(self,parts[site[0]],site[1],Vector3(.0,site[2],site[4]),Vector3.ONE*site[3])
		summits+=1
	plant("Works",-38.729,-318.94,-.086)
	plant("Kiln",-26.838,-342.518,.0)
	plant("WestKiln",-14.923,-341.71,.0)
	plant("Annex",21.113,-327.19,.156)
	plant("Granary",96.34,-342.647,.198)
	plant("Annex",96.753,-315.417,-.096)
	plant("Annex",-99.483,-311.937,.036)
	plant("Coal",15.213,-303.768,-.625)
	plant("Grain",65.311,-306.582,-2.698)
	var hull:=pivot(self,Vector3(35.291,-1.481,-283.962),Vector3(-.149,.172,.074))
	prefab(hull,parts.Collier,Vector3.ZERO)
	buildings.Collier=hull
	bullet_mesh(hull,parts.Collier,Vector3.ZERO)
	flush()

func materials():
	for rec in [
		["wash","988778",false,false,.086,.0],
		["blastbrick","77432e",true,false,.094,.0],["firebrick","a95637",true,false,.073,.0],
		["cinder","443b33",false,false,.093,.0],["smoke","231f1e",false,false,.021,.0],
		["ashsteel","524639",false,true,.084,.0],["copperroof","5b605e",false,true,.127,.0],
		["steelglass","343637",false,true,.116,.057],["firelit","ab764e",false,true,.098,2.638],
		["glaze","242324",false,true,.031,.0],["silos","d7cdb5",false,false,.576,.0],
		["lintel","b2a593",false,false,.426,.0],["nickel","aaa291",false,true,.217,.0],
		["belt","8a6849",false,true,.068,.0],["keyplate","a88755",false,true,.112,.0],
		["revetment","766b61",false,false,.613,.0],["quayoak","534134",false,false,.13,.0]]:
		var mat:=ShaderMaterial.new()
		mat.shader=Coat
		var data={"pigment":Color(rec[1]),"brick":rec[2],"steel":rec[3],"chalk":rec[4],"glint":rec[5],
			"fields":gear.Fields,"limestone":w.bridge.Efflorescence}
		for key in data:mat.set_shader_parameter(key,data[key])
		paint[rec[0]]=mat

func plant(key:String,x:float,z:float,yaw:float):
	var point:=Vector3(x,QUAY,z)
	var building:=pivot(self,point,Vector3(.0,yaw,.0))
	prefab(building,parts[key],Vector3.ZERO)
	building.name=key+str(row)
	buildings[key+str(row)]=building
	if key in ["Grain","Coal"]:
		crane_centres.append(point)
		bullet_mesh(building,parts[key],Vector3.ZERO)
	row+=1

func walls():
	box(self,Vector3(-.5,QUAY-3.032,FACE-48.626),Vector3(270.,6.,96.667),paint.cinder)
	for j in 35:
		var x:float=(j-17)*7.65-.518
		var y:=rng.randf_range(-.107,.046)
		var z:=FACE+rng.randf_range(-.166,.212)
		var d:=rng.randf_range(-.016,.016)
		if j in [7,15,28]:
			y-=1.178
			z+=.8
			d+=.151 if j==7 else -.219
		box(self,Vector3(x,.816+y,z),Vector3(7.825,4.745,2.308),paint.revetment,false,Vector3(0,0,d))
		box(self,Vector3(x,3.151+y,z),Vector3(7.821,.533,2.759),paint.lintel,false,Vector3(0,0,d))
		for s in [-1,1]:
			var q:=Vector3(x+3.018*s,3.457+y,z)
			rod(self,q,q+Vector3.UP*.436,.197,paint.ashsteel,8)
			rod(self,q+Vector3.UP*.414,q+Vector3.UP*.541,.261,paint.ashsteel,8)
			box(self,q-Vector3.UP*2.347+Vector3.BACK*1.231,Vector3(.327,3.62,.341),paint.quayoak)
		if j%3==0:
			ladder(self,Vector3(x,0.,z+1.439),3.774,.0,.651)
		for _i in rng.randi_range(1,5):
			var top:=Vector3(x+rng.randf_range(-3.64,3.64),rng.randf_range(.271,2.347),z+rng.randf_range(3.,16.))
			if top.x>12. and top.x<59.:continue
			rod(self,top+Vector3(.149,-3.3,.019),top,rng.randf_range(.129,.275),paint.quayoak,7)
	for z in [-300.67,-306.86]:
		box(self,Vector3(25.611,QUAY+.057,z),Vector3(137.,.166,.146),paint.ashsteel)
