extends RefCounted
## Matched hinge geometry, trim, lamp lens and old automotive paint.
const Coat=preload("res://shaders/automotive.gdshader")
const Crystal=preload("res://shaders/broken_window.gdshader")
const Sedan=preload("res://art/sedan.glb")
const Running=preload("res://art/chassis.glb")
const Seats=preload("res://art/trimauto.glb")
const Paint=preload("res://materials/t17_enamel.png")
const Patina=preload("res://materials/patina.png")
const LIVERY={"azur":["65978e",.678],"maroon":["a7432d",.827],"sand":["c5b392",.704],"olive":["5e634c",.911],"smoke":["433d38",.92]}
var bodies:={}
var gear
var parts:Dictionary
var cabin:Dictionary
var stock:={}

func _init(machine):
	gear=machine
	finishes()
	parts=gear.library(Running,stock)
	cabin=gear.library(Seats,stock)
	for key in LIVERY:
		var variant:Dictionary=stock.duplicate()
		var tint:String=LIVERY[key][0]
		var age:float=LIVERY[key][1]
		variant["mint"]=shell(tint,age,bodies.size()*.529)
		variant["mintunder"]=shell(tint,minf(age+.12,1.),bodies.size()*.529,true)
		bodies[key]=gear.library(Sedan,variant)

func surface(name1:String,tint:String,rough:float,metal:float,age:float,scratch:float,span:float,tex:Texture2D,vars:={}):
	stock[name1]=gear.finish("mot_"+name1,tint,rough,metal,age,scratch,span,tex,vars)

func finishes():
	var dirty={"gloss":.317,"break_up":.631}
	var polished={"gloss":.356,"break_up":.77,"edge_metal":Color("d4cabb")}
	var fabric={"edge_metal":Color("aa7b51"),"break_up":.597}
	surface("burned","332925",.576,.327,.573,.223,.384,gear.Bluing)
	surface("roadiron","725845",.463,.469,.973,.927,.514,gear.Paint,dirty)
	surface("tyre","2a2723",.654,.016,.063,.17,.354,gear.Bluing,{"grain":.42,"gloss":.176})
	surface("threaded","38342e",.681,.018,.112,.127,.319,gear.Bluing)
	surface("airfilter","514131",.392,.583,.751,.918,.49,gear.Bluing,polished)
	surface("carhose","231f1b",.446,.065,.07,.131,.218,gear.Bluing)
	surface("fanbelt","352c29",.51,.131,.088,.34,.291,gear.Bluing)
	surface("copperwire","7b401f",.427,.427,.437,.412,.18,gear.Paint)
	surface("motorred","962b1c",.389,.283,.448,.619,.438,gear.Paint)
	surface("oilcan","b7a46d",.364,.086,.173,.123,.416,gear.Paint)
	surface("gasketcar","1e1916",.537,.036,.051,.172,.229,gear.Bluing)
	surface("chrome","a69e8c",.341,.71,.627,.843,.426,gear.Bluing,polished)
	surface("reflector","b6b5ad",.182,.718,.216,.318,.378,gear.Bluing,{"grain":.316,"gloss":.363})
	surface("headlight","a2967c",.234,.373,.046,.09,.328,gear.Paint,{"grain":.358,"lit":.089})
	surface("blinker","d5751f",.251,.116,.039,.127,.156,gear.Paint,{"grain":.413})
	surface("taillamp","a12114",.21,.193,.043,.152,.153,gear.Paint,{"grain":.374})
	surface("wiper","39332d",.423,.471,.447,.663,.269,gear.Bluing)
	surface("lining","683f2b",.583,.024,.044,.281,.52,gear.Leather,fabric)
	surface("leatherseat","6e3e28",.438,.04,.063,.343,.601,gear.Leather,fabric)
	surface("seatline","392218",.636,.0,.029,.127,.219,gear.Leather,fabric)
	surface("carcass","4a3123",.558,.026,.067,.257,.311,gear.Leather,fabric)
	surface("foam","a4743e",.713,.0,.033,.081,.217,gear.Fabric)
	surface("carpet","352721",.786,.0,.081,.22,.331,gear.Fabric)
	surface("dash","352d29",.431,.093,.173,.37,.513,gear.Leather,fabric)
	surface("gaugeold","29221b",.273,.213,.05,.22,.228,gear.Bluing)
	surface("dialold","dfbf83",.36,.271,.039,.097,.287,gear.Paint)
	surface("maroon","77432c",.469,.09,.217,.43,.374,gear.Wood)
	surface("maple","98744b",.316,.118,.016,.247,.213,gear.Wood)
	surface("orange","de5a32",.481,.018,.047,.236,.13,gear.Fabric)
	surface("cotton","e9d8b8",.573,.0,.033,.11,.13,gear.Fabric)

func shell(tint:String,age:float,seed1:=.0,inside:=false)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Coat
	var args={"paint":Paint,"iron":gear.Paint,"oxide":gear.Oxide,"flakes":Patina,"fields":gear.Fields,
		"age":age,"tint":Color(tint),"salt":seed1,"interior":inside}
	for k in args:mat.set_shader_parameter(k,args[k])
	return mat

func window(amount:float,phase:float)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Crystal
	mat.set_shader_parameter("fields",gear.Fields)
	mat.set_shader_parameter("damage",amount)
	mat.set_shader_parameter("dirtiness",.698)
	mat.set_shader_parameter("glass",Color("748678"))
	mat.set_shader_parameter("seed",phase)
	return mat
