extends "res://geo.gd"
## Calved mooring piles along the two approaches to the old landing.
const Kit=preload("res://art/breakwater.glb")
const Fibres=preload("res://shaders/scantling.gdshader")
const Wood=preload("res://materials/t04_wood.png")
const LEVEL:=7.06
var w
var gear
var parts:Dictionary
var paint:={}
var marks:=[]
var festoons:=0

func populate(world):
	w=world
	gear=world.gear
	name="Отслужившие сваи"
	position.y=LEVEL
	mats=world.mats
	rng.seed=21046
	stain()
	parts=gear.library(Kit,paint)
	baking=true
	cell_span=Vector3(24.,20.,28.)
	for row in [
		["Triple",12.418,-153.426,.037,-.411,.078,1.14],
		["Stump0",12.638,-162.74,.067,-.147,.117,.729],
		["Stump1",12.721,-163.617,.095,-.31,-.478,1.226],
		["Stump3",12.483,-166.615,.119,-2.613,.23,1.017],
		["Brokenway",10.716,-155.929,-.03,-1.571,.21,.917],
		["Stump4",11.437,-156.343,.418,-.94,.37,.998],
		["Stump2",9.381,-152.713,.199,-.41,.379,.876],
		["Stump3",7.401,-152.673,.164,-.73,.182,.871],
		["Stump0",7.973,-154.396,.117,-.913,.239,1.014],
		["Triple",-6.944,-169.321,-.136,-.218,-.357,1.441],
		["Stump1",-18.712,-163.929,.281,-1.137,-.677,.87],
		["Stump2",-22.615,-161.431,-.118,-.519,.161,1.17],
		["Brokenway",-26.616,-161.183,.391,-.023,.174,1.234],
		["Stump4",46.773,-154.335,.173,-.059,-.257,.723],
		["Stump1",48.767,-154.258,-.137,.451,-.443,1.067],
		["Stump3",49.267,-154.144,-.117,.05,.063,1.223],
		["Stump4",48.902,-154.87,-.017,.041,.161,.714],
		["Brokenway",56.416,-155.477,.271,.348,.061,.984],
		["Triple",58.616,-156.151,.048,.719,-.001,1.383],
		["Stump1",57.089,-157.117,.19,-.166,.177,.979],
		["Stump0",63.689,-162.973,.013,.93,.11,.953],
		["Stump3",63.933,-165.494,-.053,.311,.337,1.198],
		["Stump0",61.676,-170.721,.126,.27,.11,.827],
		["Triple",65.312,-174.131,.047,.142,.25,.98],
		["Stump1",76.457,-181.674,.11,.081,-.483,1.148],
		["Stump0",74.34,-184.879,.174,.521,.183,.884]]:
		install(row)
	for bank in [-1,1]:
		for i in 12:
			var x:float=28.74+bank*(62.316+3.478*i)
			var z:=rng.randf_range(-187.611,-178.618)
			install(["Stump"+str(rng.randi_range(0,4)),x,z,rng.randf_range(-.281,.312),
				rng.randf_range(-PI,PI),rng.randf_range(-.438,.418),rng.randf_range(.681,1.36)])
	snag(w.drowned.rail)
	flush()

func install(record:Array):
	var m:Mesh=parts[record[0]]
	var p:=Vector3(record[1],-.087,record[2])
	var turn:=Vector3(record[3],record[4],record[5])
	var size:Vector3=Vector3.ONE*record[6]
	prefab(self,m,p,turn,size)
	if p.distance_to(Vector3(30.,.0,-144.))<70.:bullet_mesh(self,m,p,turn,size)
	marks.append(p)
func stain():
	for data in [
		["dampoak","ac9a83",.763,false,false,false],
		["oakend","e7c393",.213,true,false,false],
		["sedge","687545",.891,false,false,true],
		["tarrope","917a5d",.37,false,true,false]]:
		var mat:=ShaderMaterial.new()
		mat.shader=Fibres
		var vals={"skin":Wood,"moss_map":w.surfaces.Moss,"fields":gear.Fields,
			"tint":Color(data[1]),"age":data[2],"torn":data[3],"rope":data[4],"algae":data[5]}
		for key in vals:mat.set_shader_parameter(key,vals[key])
		paint[data[0]]=mat
	paint.coupler=w.drowned.paint.coupler

func snag(train:Node3D):
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for group in [
		[18.631,.217,1.63],[19.171,.14,1.641],
		[16.794,.16,1.664],[16.861,.43,1.625],
		[19.447,.146,1.537],[19.88,.346,1.059],[19.845,.231,.732],[19.866,.148,-.411],
		[19.831,.116,-.614],[19.543,.121,-1.491],
		[14.726,.877,1.658],[13.162,.934,1.651],[10.296,1.182,1.635]]:
		var root:=Vector3(group[0],group[1],group[2])
		for _i in rng.randi_range(1,3):
			var k:=rng.randf_range(.423,1.17)
			var offset:=Vector3(rng.randf_range(-.104,.117),rng.randf_range(-.041,.09),.0)
			var rot:=Vector3(rng.randf_range(-.177,.074),rng.randf_range(-.87,.637),rng.randf_range(-.32,.031))
			prefab(train,parts.Weed,root+offset,rot,Vector3.ONE*k)
			festoons+=1
