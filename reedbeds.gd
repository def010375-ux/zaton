extends "res://geo.gd"
## Stands of common reed, sedge and cattail. The thinnest blades are near
## the gangway with smaller, simpler groups at the water's edge further out.
const Cane=preload("res://art/rushes.glb")
const Stem=preload("res://shaders/cattails.gdshader")
const LEVEL:=7.06
var w
var gear
var parts:Dictionary
var paint:={}
var count:=0
var foreground:=0
var thickets:=[]
var stalk_height:=.0
var active:=false
var breeze:=Vector4.ZERO
var disturbance:=-100.

func populate(world):
	w=world
	gear=world.gear
	name="Тростник и рогоз"
	position.y=LEVEL
	mats=world.mats
	rng.seed=1804
	stain()
	parts=gear.library(Cane,paint)
	baking=true
	cell_span=Vector3(8.,4.,8.)
	var flags:=OS.get_cmdline_user_args()
	if not flags.has("--no-rushes"):
		shoal()
		near_strand()
		active=true
	flush()
func stain():
	for data in [
		["blade","423618","c7893d",.187],["panicle","8b4522","e1b06a",.214],
		["pole","703f25","c7833a",.186],["bullrush","48241a","793318",.21]]:
		var mat:=ShaderMaterial.new()
		mat.shader=Stem
		var vals={"sunlight":w.sun.global_basis.z,"fields":gear.Fields,
			"dark":Color(data[1]),"pale":Color(data[2]),"sway_distance":data[3],
			"cotton":data[0]=="panicle","vertical":data[0]=="pole","club":data[0]=="bullrush"}
		for k in vals:mat.set_shader_parameter(k,vals[k])
		paint[data[0]]=mat

func bank(at:Vector2,width:float,depth:float,n:int,height:float,lean:float,close:bool):
	thickets.append(at)
	for i in n:
		var theta:=rng.randf()*TAU
		var r:=sqrt(rng.randf())*rng.randf_range(.917,1.116)
		var x:=at.x+width*cos(theta)*r
		var z:=at.y+depth*sin(theta)*r
		if absf(x-30.)<2.935 or z> -133.808:continue
		if Vector2(x,z).distance_to(Vector2(19.631,-162.17))<4.4:continue
		# A flooded stair and the mooring on the other side of the slip.
		var path:=Vector2((x-22.533)/2.127,(z+134.176)/5.76)
		var cord:=Vector2((x-34.284)/1.869,(z+134.422)/2.317)
		if path.length_squared()<1. or cord.length_squared()<1.:continue
		if z> -134.948 and absf(x-30.)<10.41:continue
		var y:=rng.randf_range(-.363,-.074)
		var prop:="Brown"+str(rng.randi_range(0,2))
		var tall:=.89
		var seed1:=rng.randf()
		if close:
			tall=1.
			foreground+=1
			if seed1<.117:prop="Rush"+str(rng.randi_range(0,1))
			elif seed1<.362:prop="Tussock"+str(rng.randi_range(0,2))
			elif seed1<.611:prop="Sedge"+str(rng.randi_range(0,3))
			else:prop="Marsh"+str(rng.randi_range(0,4))
		var scale_y:=height*tall*rng.randf_range(.721,1.152)*(1.-.236*r)
		var breadth:=clampf(scale_y*rng.randf_range(.941,1.361),.633,1.473)
		var position1:=Vector3(x,y,z)
		var yaw:=rng.randf_range(.0,TAU)
		var rot:=Vector3(rng.randf_range(-.097,.114),yaw,lean*rng.randf_range(-.563,1.239))
		stalk_height=maxf(stalk_height,scale_y)
		prefab(self,parts[prop],position1,rot,Vector3(breadth,scale_y,breadth))
		count+=1

func shoal():
	bank(Vector2(26.321,-137.761),1.924,4.173,72,1.241,.197,true)
	bank(Vector2(26.267,-141.121),1.493,2.426,48,1.148,.237,true)
	bank(Vector2(26.674,-143.16),.832,1.115,14,.846,.193,true)
	bank(Vector2(26.263,-144.279),1.724,1.173,28,1.313,.262,true)
	bank(Vector2(25.766,-145.972),1.229,1.178,14,1.224,.217,true)
	bank(Vector2(33.593,-144.436),1.664,1.427,38,1.186,.248,true)
	bank(Vector2(34.613,-146.339),1.437,1.479,17,.986,.33,true)
	bank(Vector2(33.842,-136.151),2.093,3.636,76,1.112,.139,true)
	bank(Vector2(33.341,-139.616),1.681,2.792,52,1.216,.156,true)
	bank(Vector2(33.603,-142.252),1.203,1.839,19,.966,.39,true)
	bank(Vector2(34.977,-143.477),1.487,1.253,12,.838,.344,true)
	bank(Vector2(22.913,-135.137),2.974,1.791,54,1.149,.122,true)
	bank(Vector2(38.1,-134.829),4.034,1.32,62,1.014,.146,true)
func near_strand():
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for bank_id in [-1,1]:
		var shift:float=bank_id*2.914
		for i in range(4):
			var x:float=30.+bank_id*(13.671+7.343*i)
			var z:=rng.randf_range(-137.136,-134.582)
			bank(Vector2(x,z),5.176,2.393,48,rng.randf_range(.873,1.41),.214,false)
		bank(Vector2(30.+bank_id*36.813,-143.647+shift),3.913,3.112,58,1.34,.168,false)
		bank(Vector2(30.+bank_id*41.131,-153.747+shift),5.615,4.477,75,1.141,.249,false)
	for p in [Vector2(11.461,-154.728),Vector2(56.891,-155.347),Vector2(48.656,-153.667)]:
		bank(p,2.357,.997,16,.701,.312,false)

func wash(at:Vector3):
	if at.z< -149. or at.x<11. or at.x>49.:return
	disturbance=w.game.elapsed
	breeze=Vector4(at.x,.0,at.z,.0)
func _physics_process(_dt:float):
	if not active or not is_visible_in_tree() or w.game.mode!=w.game.PLAY:return
	var time:float=w.game.elapsed
	var age:=time-disturbance
	if age<2.83 or breeze.y>.001:
		breeze.w=age*1.78
		breeze.y=.766*(1.-smoothstep(.0,2.383,age))
		for mat in paint.values():mat.set_shader_parameter("air",breeze)
	for mat in paint.values():mat.set_shader_parameter("clock",time)
