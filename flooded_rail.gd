extends "res://geo.gd"
## Railway car embedded in the shallows, with the driving end on the bar.
const Body=preload("res://art/electric_car.glb")
const Rust=preload("res://shaders/waterline.gdshader")
const Paint=preload("res://materials/t24_redwater.png")
const Pane=preload("res://vehicle_pane.gd")
const TOP:=Vector3(53.312,7.748,-165.28)
const LEN:=19.868
const LEVEL:=7.06
const CAB:=1.687
const SILL:=1.024
const WALL:=1.637
const SLOPE:=.171
var w
var gear
var parts:Dictionary
var paint:={}
var panes:={}
var rail:Node3D

func populate(world):
	w=world
	gear=world.gear
	name="Электропоезд № 47"
	mats=world.mats
	rng.seed=451970
	finish()
	parts=gear.library(Body,paint)
	rail=pivot(self)
	rail.basis=Basis(Vector3.UP,-1.303)*Basis(Vector3.BACK,.207)*Basis(Vector3.RIGHT,.153)
	rail.position=TOP-rail.basis.x*LEN
	baking=true
	cell_span=Vector3(40.,24.,40.)
	for key in ["FloodedCab","Diamond"]:
		prefab(rail,parts[key],Vector3.ZERO)
		bullet_mesh(rail,parts[key],Vector3.ZERO)
	windows()
	flush()
func finish():
	for rec in [
		["rime","e0c3a0",.977,.211,.523,.056],
		["bloodorange","b0371b",.829,.193,.426,.131],
		["washer","27201d",.164,.141,.768,.0],
		["cabdark","2b2824",.131,.134,.713,.0],
		["pitch","78736c",1.,.616,.656,.0],
		["tin","a59c8a",.623,.74,.331,.056],
		["coupler","4b392f",.871,.612,.67,.0],
		["jumper","5a3727",.411,.734,.396,.0],
		["lampblack","372c21",.077,.371,.181,.164],
		["number","fdebc9",.276,.131,.516,.17]]:
		var mat:=ShaderMaterial.new()
		mat.shader=Rust
		var data={"pigment":Color(rec[1]),"damage":rec[2],"metal":rec[3],"rough":rec[4],"glow":rec[5],
			"fields":gear.Fields,"streaks":Paint,"ferrous":gear.Oxide}
		for key in data:mat.set_shader_parameter(key,data[key])
		paint[rec[0]]=mat

func lite(key:String,center:Vector3,u:Vector3,v:Vector3,damage:float):
	var sheet=Pane.new()
	sheet.name=key
	rail.add_child(sheet)
	var glass:ShaderMaterial=w.wrecks.handbook.window(damage,rng.randf_range(-.36,1.249))
	glass.set_shader_parameter("glass",Color("465257"))
	glass.set_shader_parameter("dirtiness",.552)
	glass.set_shader_parameter("frost",.316)
	sheet.install(w.game,[center-u-v,center+u-v,center+u+v,center-u+v],glass,LEVEL+.033)
	panes[key]=sheet

func windows():
	for s in [-1,1]:
		var sign_key:="L" if s<0 else "R"
		var along:Vector3=Vector3.RIGHT*s
		var tilt:=Basis(Vector3.BACK,atan(SLOPE))
		var c:=Vector3(LEN-SLOPE*(CAB-SILL),CAB,s*.5485)-tilt.x*.018
		lite("Cab"+sign_key,c,Vector3.FORWARD*.477,tilt.y*.453,.696 if s>0 else .479)
		for j in [-1,1]:
			var door:=Vector3(16.479+j*.40425,1.613,(WALL-.103)*s)
			lite("Vestibule"+sign_key+str(j),door,along*.207,Vector3.UP*.414,.804)
		for j in range(3,10):
			var x:=.679+1.528*j
			var loc:=Vector3(x,1.5,(WALL-.012)*s)
			var damage:=rng.randf_range(.527,.973)
			if s>0 and j==8:damage=.0
			lite("Coach"+sign_key+str(j),loc,along*.559,Vector3.UP*.548,damage)
