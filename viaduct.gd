extends "res://geo.gd"
## Double-track railway over the Zaton backwater. The track is the local
## X axis and the waterline is local zero. The broken panel is at index zero.
const Foundations=preload("res://art/abutments.glb")
const Causeway=preload("res://art/causeway.glb")
const Collapse=preload("res://art/collapse.glb")
const Truss=preload("res://art/spanwork.glb")
const Concrete=preload("res://shaders/bullnose.gdshader")
const Steel=preload("res://shaders/span.gdshader")
const Efflorescence=preload("res://materials/t23_efflorescence.png")
const SPAN:=68.544
const FIRST:=-42.66
const FOOT:=4.577
const LOW:=13.787
const HIGH:=24.431
const GAP:=SPAN/12.
const RIVER:=7.06
const AXIS:=Vector3(36.57,RIVER,-205.48)
const ANGLE:=.538
var w
var gear
var parts:Dictionary
var paint:={}
var piers:=[]
var spans:=[]
var hangers:=[]
var crossing_cables:=PackedVector3Array()
var boards:=[]
var distance_lod:=true

func populate(world):
	w=world
	gear=world.gear
	name="Старый железнодорожный мост"
	position=AXIS
	rotation.y=ANGLE
	mats=world.mats
	rng.seed=1234089
	wear()
	parts=gear.library(Foundations,paint)
	parts.merge(gear.library(Truss,paint))
	parts.merge(gear.library(Collapse,paint))
	parts.merge(gear.library(Causeway,paint))
	distance_lod=not OS.get_cmdline_user_args().has("--all-rivets")
	baking=true
	cell_span=Vector3(64.,39.,37.)
	for j in range(-2,6):
		var place:=Vector3(FIRST+j*SPAN,.0,.0)
		bearing(place,j)
		if j!=0 and j!=5:span(place,j)
		if j in [0,1]:
			var end:String="North" if j==0 else "South"
			var assembly:Mesh=parts["Break"+end]
			prefab(self,assembly,place)
			bullet_mesh(self,assembly,place)
			draw_layers=2
			shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			prefab(self,parts["Heads"+end],place)
			draw_layers=1
			shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	live_lines()
	flush()

func wear():
	var surface:=ShaderMaterial.new()
	surface.shader=Concrete
	var data={"concrete":Efflorescence,"lichen":w.surfaces.Moss,"fields":gear.Fields,
		"dirt":w.surfaces.Patina,"water_level":RIVER}
	for k in data:surface.set_shader_parameter(k,data[k])
	paint.bedrock=surface
	preserve("steelbeam","9c543e",.612)
	preserve("redlead","b85835",.579)
	preserve("flange","904428",.676)
	preserve("metalroad","3c3836",.438)
	preserve("foundry","494341",.587)
	preserve("strut","ad7650",.493)
	preserve("bolt","da9361",.284)
	preserve("nickel","ab9683",.39)
	preserve("whitewash","f4e3c2",.133)
	preserve("ember","da3a20",.176)
	preserve("dovetail","231f27",.141)
	preserve("honey","adbfb4",.174)
	basic("overhead_wire","312c2e",.498,.398)
	paint.tracktie=mats.wood

func preserve(key:String,tone:String,age:float):
	var coat:=ShaderMaterial.new()
	coat.shader=Steel
	coat.resource_name="Мост "+key
	var data={"paint":Color(tone),"age":age,"fields":gear.Fields,"scale_map":gear.Oxide,"finish_map":gear.Paint}
	for k in data:coat.set_shader_parameter(k,data[k])
	paint[key]=coat

func bearing(at:Vector3,index:int):
	piers.append(at)
	if index in [-1,0,1,2] or not distance_lod:
		prefab(self,parts.Piers,at)
		prefab(self,parts.Rockers,at)
		prefab(self,parts.Inspect,at)
		prefab(self,parts.Flood,at)
		bullet_mesh(self,parts.Piers,at)
		bullet_mesh(self,parts.Rockers,at)
	else:
		prefab(self,parts.Masses,at)
		bullet_mesh(self,parts.Masses,at)

func span(at:Vector3,index:int):
	var tier:=2
	if index in [-1,1] or not distance_lod:tier=0
	elif index in [-2,2,3]:tier=1
	spans.append(at)
	var shape:Mesh=parts["Span"+str(tier)]
	prefab(self,shape,at)
	if tier==0:
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		draw_layers=2
		max_range=139.
		prefab(self,parts.SpanRivets0,at)
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		draw_layers=1
		max_range=.0
	if tier<2:bullet_mesh(self,shape,at)


func loose(a:Vector3,c:Vector3,sag:float,r:=.053,over_channel:=false):
	var d:=c-a
	var span:=Vector2(d.x,d.z).length()
	var levels:=clampi(ceili(span*.59),8,42)
	var prev:=a
	for j in range(1,levels+1):
		var t:=float(j)/levels
		# Normalised catenary. Keep both anchor positions exact.
		var droop:float=(cosh(1.37)-cosh(2.74*t-1.37))/(cosh(1.37)-1.)
		var p:=a.lerp(c,t)-Vector3.UP*sag*droop
		if over_channel:
			for k in 5:crossing_cables.append(to_global(prev.lerp(p,(k+1)*.2)))
		var extra:=(p-prev).normalized()*r*.237
		rod(self,prev-extra,p+extra,r,"overhead_wire",6)
		prev=p

func tear(a:Vector3,towards:Vector3,low:Vector3,height:float,r:float):
	var centre:=a.lerp(towards,.82)-Vector3.UP*height
	bend(self,a,centre,low,r,"overhead_wire",13)

func live_lines():
	for k in 2:
		var s:=1. if k==0 else -1.
		var origin:=Vector3(FIRST+SPAN*k,.0,.0)
		var marker:=origin+Vector3(s*1.396,13.914,6.455)
		var rot:=Vector3(.0,s*.14,s*.063)
		prefab(self,parts.Setting,marker,rot)
		bullet_mesh(self,parts.Setting,marker,rot)
		boards.append(marker)
		# Porcelain towards the skyline. A wind-swept pole remains over the gap.
		var tip:=origin+Vector3(s*4.74,13.213,5.194)
		var tip_turn:=Vector3(.163*s,.043,-s*(.113 if k==0 else .312))
		prefab(self,parts.Telegraph,tip,tip_turn)
		var at:=tip+Basis.from_euler(tip_turn)*Vector3(.0,12.891,1.017)
		hangers.append(at)
		tear(at,at+Vector3(6.11*s,.0,.81),at+Vector3(3.627*s,-8.311,1.146),1.78,.057)
		if k==0:
			tear(at-Vector3.BACK*2.034,at+Vector3(4.,-.681,-.996),at+Vector3(2.631,-5.192,-.578),1.826,.047)
		var q:=origin+Vector3(11.45*s,23.787,4.876)
		# Shredded messenger cables pinned to the lower chord.
		var end:=origin+Vector3(16.633*s,4.964 if k==0 else 6.488,5.677)
		tear(q,q+Vector3(s*9.367,-4.417,.58),end,6.71,.069)
		var corner:=origin+Vector3(14.381*s,10.629,5.021)
		var tail:=origin+Vector3(9.331*s,12.485,5.326)
		loose(corner,tail,3.54,.056)
		tear(corner,corner+Vector3(-1.313*s,.0,-.153),corner+Vector3(-.571*s,-4.287,-.87),1.044,.045)
	# Remaining span of the old signal pair. High enough above the fairway.
	loose(hangers[0],hangers[1],11.566,.057,true)
	loose(Vector3(FIRST+GAP*2.,24.292,4.919),Vector3(FIRST+SPAN-12.181,23.844,4.605),9.129,.048,true)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in [-2,-1,1,2,3,4]:
		var origin:=Vector3(FIRST+j*SPAN,.0,.0)
		var feed:Vector3=hangers[0]
		if j>0: feed=hangers[1]
		var distance_to_gap:int=(-j-1 if j<0 else j-1)
		var side:=1. if j>0 else -1.
		for index in 2:
			var station:float=1.5+index*6.
			var tip:=origin+Vector3((station if j>0 else 12.-station)*GAP,13.21,5.134)
			var mark:=tip+Vector3(0,12.891,1.017)
			if distance_to_gap==0 or index==1:
				loose(feed,mark,.971 if index==0 else 1.737,.039)
				loose(feed-Vector3.BACK*2.034,mark-Vector3.BACK*2.034,1.549 if index==1 else 1.13,.034)
			else:
				var previous:=mark-Vector3.RIGHT*(SPAN*.5*side)
				loose(previous,mark,1.612,.039)
				loose(previous-Vector3.BACK*2.034,mark-Vector3.BACK*2.034,1.838,.034)
			prefab(self,parts.Telegraph,tip)
			feed=mark
		if distance_to_gap>1:continue
		for d in [-2.02,2.02]:
			var last:=Vector3.ZERO
			for i in [1,5,9,11]:
				var p:=origin+Vector3(GAP*i,HIGH-.297,d)
				prefab(self,parts.Tensioner,p)
				if last!=Vector3.ZERO:
					loose(last-Vector3.UP*.978,p-Vector3.UP*.978,.543,.031)
					loose(last-Vector3.UP*1.616,p-Vector3.UP*1.616,.183,.042)
				last=p
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
