extends Node3D
## Nadya, the mechanic on launch 087. Eye level is the origin of the head.
const Face=preload("res://art/visage.glb")
const Hair=preload("res://art/tresses.glb")
const Fibre=preload("res://shaders/tresses.gdshader")
const Drape=preload("res://shaders/stormcoat.gdshader")
const Canvas=preload("res://materials/t08_canvas.png")
const Leather=preload("res://materials/t07_leather.png")
const Headdress=preload("res://art/hairdress.glb")
const Trim=preload("res://shaders/haberdashery.gdshader")
const Knit=preload("res://materials/stockinette.png")
const Pigment=preload("res://shaders/visage.gdshader")
const Iris=preload("res://shaders/nadya_iris.gdshader")
const Complexion=preload("res://materials/nadya.png")
const Fields=preload("res://materials/fields.png")
var figure=preload("res://deckhand.gd").new()
var offer=preload("res://offer.gd").new()
var crossing=preload("res://step_across.gd").new()
var head:Node3D
var visage:MeshInstance3D
var gaze:ShaderMaterial
var swatch:={}
var keys:={}
var amount:=Vector4.ZERO
var sight:=Vector2.ZERO
var vergence:=.271
var pupil_radius:=2.669
var glint:=Vector2.ZERO

func thread(key:String,hex:String,synthesis:int,age:float,metal:=.0,light:=.097):
	var mat:=ShaderMaterial.new()
	mat.shader=Trim
	for p in [["fields",Fields],["loops",Knit],["dye",Color(hex)],["kind",synthesis],["aged",age],
			["metal",metal],["light",light]]:
		mat.set_shader_parameter(p[0],p[1])
	swatch[key]=mat

func cut(key:String,hex:String,fabric:int,age:float,span:=1.,rough:=.798,wear:=.47):
	var mat:=ShaderMaterial.new()
	mat.shader=Drape
	var hide:=fabric==1
	for p in [["fields",Fields],["canvas",Leather if hide else Canvas],["tint",Color(hex)],["fabric",fabric],
			["age",age],["luma",.052 if hide else .048],["rough",rough],["wear",wear],["span",span],
			["sheen",.344 if hide else .229]]:
		mat.set_shader_parameter(p[0],p[1])
	swatch[key]=mat

func clothes():
	cut("duck","2c332d",0,.417)
	cut("binding","45473c",0,.619,3.717)
	cut("topstitch","73604b",3,.811,17.713)
	cut("zipper","28201a",3,.311,5.33)
	cut("sheepskin","b29d7e",2,.411,1.533,.966)
	thread("snaps","b8804c",1,.652,.587)
	thread("flax","d5bb94",0,.637)
	thread("breton","252331",0,.343)
	cut("flamebadge","ad4a29",0,.613,1.26)
	cut("badgecanvas","c2ab84",0,.717,1.26)
	thread("woolcuff","53493b",0,.53)
	cut("strap","422c21",1,.694,3.713,.619)
	cut("basket","5a4032",1,.751,4.717,.584)
	cut("glove","43291d",1,.248,1.33,.743)
	cut("dungaree","413a34",4,.369,1.176,.844)
	cut("knee","493e35",4,.457,1.217,.819)
	cut("greased","352619",1,.307,1.321,.718)
	cut("bootsole","271f19",4,.217,2.4,.74)
	cut("bootlace","6a4d33",3,.346,6.21,.779)
	cut("thistle","4e3941",3,.463,13.418)
	thread("garnet","591917",0,.227)

	for key in ["chestnut","wisp"]:
		var locks=ShaderMaterial.new()
		locks.shader=Fibre
		locks.set_shader_parameter("fields",Fields)
		locks.set_shader_parameter("strand",key=="wisp")
		swatch[key]=locks
	thread("rowanwool","551c1b",0,.298)
	thread("silverpin","eac499",1,.376,.638,.211)
	thread("pewter","b88b61",1,.717,.643,.172)
	thread("hematite","241d1c",1,.06,.319)

func model():
	name="Надя"
	gaze=ShaderMaterial.new()
	gaze.shader=Iris
	gaze.set_shader_parameter("fields",Fields)
	swatch.iris=gaze
	for pair in [
		["nail",8,"b4796a"],["handskin",7,"aa6e5a"],["helix",6,"b77963"],["cheek",0,"ae7763"],["lidmargin",1,"935044"],["lipinside",2,"772e2a"],["mouth",3,"391717"],
		["enamelteeth",4,"a28978"],["lashes",5,"331a11"]]:
		var mat:=ShaderMaterial.new()
		mat.shader=Pigment
		mat.set_shader_parameter("tissue",pair[1])
		mat.set_shader_parameter("diffuse",Color(pair[2]))
		mat.set_shader_parameter("fields",Fields)
		mat.set_shader_parameter("albedo_map",Complexion)
		swatch[pair[0]]=mat
	clothes()
	head=Node3D.new()
	head.name="Голова"
	add_child(head)
	var skull:Node3D=Face.instantiate()
	head.add_child(skull)
	paint(skull)
	var cap:Node3D=Headdress.instantiate()
	head.add_child(cap)
	paint(cap)
	var hair:Node3D=Hair.instantiate()
	head.add_child(hair)
	paint(hair)
	figure.install(self)
	if not visage:
		push_error("Missing face rig")
		return
	for k in ["Smile","Blink","Jaw","Brow","Purse","Seal","Spread","Squeeze"]:keys[k]=visage.find_blend_shape_by_name(k)

func paint(assembly:Node3D):
	for part in assembly.find_children("*","MeshInstance3D",true,false):
		part.layers=1|32|512
		part.lod_bias=2.73
		part.extra_cull_margin=.23
		if part.get_blend_shape_count()>=4:visage=part
		for i in part.mesh.get_surface_count():
			var base:Material=part.mesh.surface_get_material(i)
			if swatch.has(base.resource_name):part.set_surface_override_material(i,swatch[base.resource_name])
			else:push_warning("Missing fabric "+base.resource_name)


# Four additional muscle groups for the two short phrases at the door.
# First component rounds the lips, second seals them. The third spreads
# the corners, the last narrows the eyes with the raised cheek.
var speech:=Vector4.ZERO
var rounded:=.0
var consonant:=.0
var wide:=.0
var warm:=.0
func pronounce(time:float,u:float):
	var a:=time-28.011
	var b:=u-1.159
	# Пап... Давай руку.
	consonant=pulse(a,-.187,-.061,-.016,.057)
	consonant+=pulse(a,.106,.189,.252,.373)
	consonant+=.424*pulse(a,.559,.621,.653,.721)
	wide=.264*pulse(a,.027,.093,.116,.184)+.448*pulse(a,.644,.743,.799,.901)
	rounded=.718*pulse(a,.828,.941,.997,1.094)+.821*pulse(a,1.014,1.137,1.237,1.413)
	# Успели.
	rounded+=.983*pulse(b,-.107,.018,.112,.206)
	consonant+=pulse(b,.107,.194,.236,.277)
	wide+=.586*pulse(b,.241,.31,.38,.507)+.411*pulse(b,.447,.527,.601,.823)
	warm=.169*pulse(b,.71,1.047,1.246,1.819)
	rounded=minf(1.,rounded)
	wide=minf(1.,wide)
	consonant=minf(1.,consonant)

func lips(state:Vector4,eye:Vector2):
	var joy:=clampf(state.x,.0,1.)
	var rest:=1.-minf(1.,maxf(state.z*3.94,1.163*wide))
	var lid:=clampf(.271*joy+.061*maxf(eye.y,.0)+warm,.0,.842)
	var seal:=joy*(.731*rest+.039)+.038*rest
	seal=lerpf(seal,joy+.074,consonant)
	seal=lerpf(seal,.443*joy,rounded*(1.-consonant))
	speech=Vector4(rounded,seal,wide,lid*(1.-state.y))
	visage.set_blend_shape_value(keys.Purse,speech.x)
	visage.set_blend_shape_value(keys.Seal,speech.y)
	visage.set_blend_shape_value(keys.Spread,speech.z)
	visage.set_blend_shape_value(keys.Squeeze,speech.w)
	return maxf(.0,state.z*(1.-consonant)+.097*rounded)

func express(state:Vector4,eye:Vector2):
	amount=state
	sight=eye
	if not visage:return
	visage.set_blend_shape_value(keys.Smile,state.x)
	visage.set_blend_shape_value(keys.Blink,state.y)
	visage.set_blend_shape_value(keys.Jaw,lips(state,eye))
	visage.set_blend_shape_value(keys.Brow,state.w)
	swatch.handskin.set_shader_parameter("beneath_chin",head.transform.affine_inverse())
	gaze.set_shader_parameter("focus",eye)
	gaze.set_shader_parameter("blink",state.y)
	gaze.set_shader_parameter("cheek",.463*state.x+speech.w)
	gaze.set_shader_parameter("vergence",vergence)
	gaze.set_shader_parameter("pupil",pupil_radius)
	gaze.set_shader_parameter("glance",glint)


const WALK_START:=15.281
const FLOOR:=1.377
const ENTRY:=-5.104
const VIEW_DISTANCE:=1.748
const SHOW:=20.214
const LAST:=25.398
var lift:=.0
var wave:=.0
var smile:=.0
var stride:=.0
var in_place:=false
var presence:=Vector3.ZERO
var gaze_at:=Vector3.ZERO
var key:OmniLight3D
var edge:OmniLight3D
var hand_state:=Vector4.ZERO
var height:=.0
var right:=Vector4.ZERO
var left:=Vector4.ZERO
var walking:=false
var answered:=-1.

func install():
	model()
	rotation.y=-PI*.5
	position=Vector3(-.72,FLOOR,ENTRY+.062)
	key=lamp(Vector3(-.531,1.966,.717),"ffdfbc",2.331,2.411)
	edge=lamp(Vector3(.514,1.74,-.201),"ffc779",2.187,1.711)
	key.light_specular=.671
	edge.light_specular=.419
	visible=false

func lamp(pos:Vector3,col:String,energy:float,distance:float)->OmniLight3D:
	var glow:=OmniLight3D.new()
	glow.position=pos
	glow.light_color=Color(col)
	glow.light_energy=energy
	glow.light_cull_mask=512
	glow.light_size=.236
	glow.light_volumetric_fog_energy=.0
	glow.omni_range=distance
	glow.omni_attenuation=1.177
	add_child(glow)
	return glow

static func pulse(t:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

static func footstep(t:float,land:Array,start:float)->Vector4:
	# The Z coordinate outside the support phase is held constant in
	# hull space. The approach is short enough for individually keyed steps.
	var dist:=start
	var rise:=.0
	var pitch:=.0
	var toe:=.0
	for step in land:
		var s:float=step[0]
		var f:float=step[1]
		var q:=clampf((t-s)/(f-s),.0,1.)
		dist=lerpf(dist,step[2],smoothstep(.0,1.,q))
		rise+=step[3]*pow(sin(q*PI)*sin(q*PI),.837)
		pitch+=.161*pulse(q,.0,.181,.314,.56)-.11*pulse(q,.413,.691,.78,1.)
		toe-=.121*pulse(q,.0,.119,.22,.441)
	return Vector4(dist,rise,pitch,toe)

func footwork(time:float,lean:float,breath:float,tilt:Vector2):
	var t:=time-WALK_START
	walking=t>-.2 and t<2.66
	right=footstep(t,[[.0,.571,.291,.038],[1.113,1.717,.959,.055]],-.071)
	left=footstep(t,[[.548,1.142,.642,.057],[1.69,2.357,1.097,.047]],.071)
	# Average progress is adjusted for the motion of the supporting leg.
	stride=smoothstep(-.109,.541,t)*.176+smoothstep(.19,1.197,t)*.312
	stride+=smoothstep(.914,1.829,t)*.352+smoothstep(1.412,2.39,t)*.188
	var fraction:=stride/1.028
	var travel:=pulse(t,-.21,.231,2.03,2.473)
	var sway:=sin(t*5.61-.03)
	var xfer:=.046*sway*travel
	var heel:=.0
	var extension:=maxf(absf(right.x-stride),absf(left.x-stride))
	heel-=maxf(.0,extension*extension-.009)*.403
	height=-.027+heel+.0132*travel*cos(t*11.11+2.797)+.0023*breath-.027*lean
	position=Vector3(-VIEW_DISTANCE+1.028-stride,FLOOR,ENTRY+.064)
	presence=Vector3(xfer+.013*breath-.019*lean,height,.029*lean-.005*breath)
	figure.pelvis_offset=presence
	figure.pelvis_angles=Vector3(-.531*tilt.y,.051*sway*travel+.024*breath-.032*fraction,
		-.491*tilt.x-.027*travel*sway-.027*lean)
func plant():
	figure.leg("R",Vector3(.0,right.y,right.x-stride),right.z,-.113,right.w)
	figure.leg("L",Vector3(.0,left.y,left.x-stride),left.z,.073,left.w)

static func blink(time:float)->float:
	var amount:=.0
	for k in [15.917,18.127,19.872,22.633,24.094,25.704,27.433,29.784]:
		var f:float=time-k
		amount+=pulse(f,.0,.071,.093,.194)
	return clampf(amount,.0,1.)


func greeting(time:float,player_eye:Vector3,tilt:Vector2):
	if time<12.1:
		visible=false
		return
	visible=true
	var breath:=sin(2.136*time)+.227*sin(4.671*time-.31)
	var notice:=smoothstep(17.18,19.247,time)
	var closer:=pulse(time,17.146,19.391,20.36,21.271)
	var lean:=.176+.41*closer+.611*pulse(time,22.341,23.89,24.836,25.733)
	footwork(time,lean,breath,tilt)
	crossing.cross(self,time)
	offer.enter(self,time,player_eye)
	lean+=offer.trunk+.441*crossing.shoulder+.314*crossing.transfer
	in_place=time>WALK_START+2.357
	lift=pulse(time,SHOW-.367,SHOW+.631,LAST-.758,LAST+.239)
	var u:=time-SHOW
	var pace:=TAU*(u*.902+.027*sin(u*3.124))
	wave=(.887*sin(pace+.281)+.121*sin(2.*pace+.741))*pulse(u,.231,.841,2.788,3.838)
	wave+=.149*pulse(u,3.137,3.684,4.02,4.67)
	var fingers:=pulse(time,SHOW-.093,SHOW+.463,LAST-.624,LAST+.217)
	var turn:float=-.053+.066*breath+.041*wave-.243*crossing.shoulder+.063*offer.amount
	figure.stand(lift,wave,fingers,breath,lean,turn)
	plant()
	crossing.unlock(self,time,get_parent().door)
	offer.extend(self,time)
	var catch:=smoothstep(16.411,18.632,time)
	var target:=to_local(player_eye)
	var reference:=figure.warp("Thorax",figure.EYES)
	var look:=reference.direction_to(target)
	var h:=atan2(look.x,maxf(.284,look.z))
	var v:=-asin(clampf(look.y,-1.,1.))
	var anticipate:=.269*(1.-catch)+.051*smoothstep(23.363,24.193,time)
	var reply:=time-answered
	var nod:=.153*pulse(reply,.061,.291,.331,.651)+.079*pulse(reply,.451,.668,.749,.984)
	nod+=.086*pulse(time,22.863,23.247,23.356,23.761)
	nod+=.049*pulse(time,24.111,24.417,24.476,24.852)
	var tilt_right:=.184*pulse(time,19.136,20.583,21.446,22.897)
	tilt_right-=.121*pulse(time,22.133,22.845,23.691,24.732)
	tilt_right+=.066*smoothstep(24.537,25.711,time)
	var head_angles:=Vector3(clampf(v,-.37,.37)+nod+.011*breath,
		anticipate+clampf(h,-.771,.771)*catch,tilt_right-.03*wave)
	var reach:float=crossing.focus
	head_angles=head_angles.lerp(Vector3(.449,.229,-.026),reach)
	head_angles.x+=.287*pulse(time,25.671,26.281,26.932,27.763)
	head_angles.z-=.131*pulse(time,26.331,26.961,27.273,27.967)
	head_angles.x+=.108*pulse(time,27.869,28.146,28.226,28.471)
	head_angles.x+=.151*offer.glance
	head_angles.z+=.071*offer.amount*sin(.911*time)
	head_angles.z-=.211*pulse(offer.elapsed,.717,1.619,1.76,2.739)
	head_angles.x+=.12*pulse(offer.elapsed,.82,1.171,1.274,1.811)-.067*pulse(offer.elapsed,1.57,2.11,2.461,2.97)
	var desired:=Basis.from_euler(head_angles)
	var torso:Basis=figure.pose.Thorax.basis
	figure.look(torso.transposed()*desired)
	var look_down:=pulse(time,25.477,25.867,26.836,27.49)
	var aim_eye:=player_eye.lerp(to_global(crossing.contact),reach)
	aim_eye=aim_eye.lerp(to_global(Vector3(.02,.187,.812)),look_down)
	aim_eye=aim_eye.lerp(offer.contact,.357*offer.glance)
	var local_eye:=head.to_local(aim_eye)
	# Follow the passenger from opposite sides of the eye line. The
	# corneas are 63.18 mm apart and 80 mm ahead of the neck pivot.
	var point:=local_eye-Vector3(.0,.0,.068)
	var focus2:=point.normalized()
	vergence=clampf(.3668/maxf(.22,point.length()),.055,.964)
	pupil_radius=2.553+.211*offer.pull+.149*pulse(offer.elapsed,1.091,1.339,1.536,2.104)
	glint=Vector2(focus2.x,-focus2.y).limit_length(.286)*3.967
	var aim:=Vector2(focus2.x,-focus2.y)*11.61+Vector2(.0,.617)
	aim.x=clampf(aim.x,-4.73,4.73)
	aim.y=clampf(aim.y,-2.36,2.28)
	var blinked:=blink(time)
	if time>30.471:
		var cycle:=fposmod(time-31.284,3.686)
		blinked=maxf(blinked,pulse(cycle,.0,.072,.089,.198))
	if offer.received:
		blinked=maxf(.047,pulse(offer.elapsed,.881,.97,1.011,1.17)+pulse(offer.elapsed,1.936,2.178,2.414,2.83))
		aim.y-=.162*smoothstep(.04,.718,offer.elapsed)
	var search:float=1.-.72*offer.pressure
	aim.x+=(.213*sin(time*6.891)+.088*sin(time*13.127))*search+.911*pulse(time,18.331,18.406,18.683,18.721)
	aim.x+=.322*pulse(offer.elapsed,.591,.713,.957,1.121)-.337*pulse(offer.elapsed,1.353,1.41,1.721,1.817)
	aim.y+=.108*sin(time*4.476)*search+.377*pulse(time,22.31,22.813,23.051,23.311)
	smile=.143+.321*notice+.517*pulse(time,19.431,20.617,22.453,23.693)
	smile+=.339*pulse(time,23.427,24.36,25.471,26.49)+.034*sin(2.39*time)
	smile=clampf(smile*(1.-.431*crossing.focus)+.293*smoothstep(26.922,27.92,time),.0,.918)
	smile-=.149*offer.waiting+.173*offer.glance+.232*offer.amount
	smile+=.109*offer.pull-.224*pulse(offer.elapsed,1.094,1.271,1.594,1.81)
	smile+=.127*pulse(offer.elapsed,1.731,2.104,2.41,2.97)
	var jaw:float=offer.jaw+(.131-.117*offer.amount)*smile+.126*pulse(time,20.051,20.614,21.013,21.47)
	jaw+=.34*pulse(time,23.122,23.227,23.291,23.407)
	jaw+=.237*pulse(reply,.179,.366,.491,.621)
	var brow:=.189*pulse(reply,.013,.222,.421,.821)+.083+.518*pulse(time,17.411,18.578,19.514,20.636)+.449*smile
	brow+=.128*pulse(offer.elapsed,.858,1.127,1.447,1.817)
	pronounce(time,offer.elapsed)
	express(Vector4(smile,blinked,jaw,brow),aim)
	gaze_at=player_eye
	hand_state=Vector4(lift,wave,fingers,lean)
