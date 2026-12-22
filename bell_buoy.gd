extends Node3D
## A moored channel marker. The clapper and the bell each have a free bearing.
const Source=preload("res://art/beacon.glb")
const Strike=preload("res://strikable.gd")
const PATCH:=Vector3(19.631,7.06,-162.17)
const TRAVEL:=.387
const FRAME:=.487
var w
var game
var marker:StaticBody3D
var bell:StaticBody3D
var clapper:Node3D
var beacon:StaticBody3D
var light:OmniLight3D
var lamp:ShaderMaterial
var lens:MeshInstance3D
var plate:Dictionary
var parts:Dictionary
var angles:=Vector2.ZERO
var impulse:=Vector2.ZERO
var rise:=.0
var heave:=.0
var tilt:=Vector2.ZERO
var moment:=Vector2.ZERO
var rings:=0
var blows:=0
var jolts:=0
var crest:=.0
var last_ring:=-10.
var blink:=.0
var shattered:=false
var first_wake:=false
var ferry_wake:=false
var approach:=-1.
var wake:=-9.

func populate(world):
	w=world
	game=world.game
	name="Бакен № 3"
	position=PATCH
	rotation.y=FRAME
	plate=w.drowned.paint.duplicate()
	plate["bellmetal"]=w.gear.finish("bellmetal","bb7c3d",.391,.721,.401,.361,.933,w.gear.Paint,{"gloss":.371,"edge_metal":Color("f7c581"),"lit":.171})
	plate["greencopper"]=w.gear.finish("greencopper","365447",.623,.427,.528,.725,.181)
	plate["bronzerim"]=w.gear.finish("bronzerim","d69b58",.288,.756,.163,.449,.337,w.gear.Paint,{"lit":.167})
	lamp=w.gear.finish("fairway_lens","ed4020",.265,.247,.074,.114,.331,w.gear.Paint,{"grain":.153,"lit":.23})
	plate.lens=lamp
	parts=w.gear.library(Source,plate)
	marker=piece(self,"Buoy",Vector3.ZERO,drum)
	bell=piece(self,"Toll",Vector3.UP*2.061,toll)
	clapper=piece(bell,"Tongue",Vector3.DOWN*.206,toll)
	beacon=piece(self,"Fresnel",Vector3.UP*2.525,crack)
	lens=beacon.get_node("Skin")
	light=w.point(beacon,Vector3.ZERO,"ff3412",.0,1.67)
	light.light_volumetric_fog_energy=.47
	refresh(.0)

func piece(parent:Node3D,key:String,at:Vector3,on_hit:Callable):
	var g=Strike.new()
	g.name=key
	g.position=at
	g.collision_layer=16
	g.collision_mask=0
	parent.add_child(g)
	var mesh:Mesh=parts[key]
	var item:=MeshInstance3D.new()
	item.name="Skin"
	item.mesh=mesh
	g.add_child(item)
	var shape:ConcavePolygonShape3D=mesh.create_trimesh_shape()
	shape.backface_collision=true
	var physical:=CollisionShape3D.new()
	physical.shape=shape
	g.add_child(physical)
	g.struck.connect(on_hit)
	return g

func refresh(t:float):
	if shattered:return
	var signal_time:=fposmod(t+.987,5.63)
	var flash:float=smoothstep(.0,.112,signal_time)*(1.-smoothstep(.481,.678,signal_time))
	flash+=smoothstep(.97,1.08,signal_time)*(1.-smoothstep(1.412,1.584,signal_time))
	blink=flash
	lamp.set_shader_parameter("lit",.158+blink*12.361)
	light.light_energy=blink*2.87
	light.visible=flash>.013

func blow(where:Vector3,normal:Vector3,direction:Vector3,gun:int):
	var hit:Vector3=to_local(where)
	var force:Vector3=global_basis.inverse()*direction
	var kick:=hit.cross(force)*(.143 if gun==1 else .081)
	moment+=Vector2(kick.x,kick.z)
	heave+=force.y*.094
	game.scatter.sparks(where,normal,21,false)

func drum(where:Vector3,normal:Vector3,direction:Vector3,gun:int):
	jolts+=1
	blow(where,normal,direction,gun)
	game.sfx.at("floatiron",where,-3.36,.98+randf()*.062,16.3)
	impulse.y+=.604
func toll(where:Vector3,normal:Vector3,direction:Vector3,gun:int):
	blow(where,normal,direction,gun)
	if game.elapsed-last_ring<.103:return
	last_ring=game.elapsed
	blows+=1
	impulse.x=clampf(impulse.x+1.543,-1.84,1.74)
	impulse.y=-1.24
	game.sfx.at("toll",where,-1.13,.983+randf()*.012,24.)
func crack(where:Vector3,normal:Vector3,direction:Vector3,gun:int):
	if shattered:return
	shattered=true
	blink=.0
	lens.hide()
	light.hide()
	beacon.collision_layer=0
	blow(where,normal,direction,gun)
	game.sfx.at("crystal",where,-6.8,1.31,13.)
	game.scatter.shatter(beacon.global_transform,Vector2(.262,.273),direction,where,PATCH.y,gun==1,false)
	game.scatter.sparks(where,normal,34,true)

func _physics_process(dt:float):
	if game.mode!=game.PLAY or not is_visible_in_tree() or not game.player:return
	var time:float=game.elapsed
	var river=w.water
	var t:float=river.timer if river.ready_tex else time
	var here:=Vector2(PATCH.x,PATCH.z)
	var wave:Vector3=river.swell(here,t)
	var along:=Vector2(sin(FRAME),cos(FRAME))
	var axis:=Vector2(along.y,-along.x)
	var incline:=Vector2(wave.x,wave.z)
	# Delay between the arrival of the boat's stern wave and the buoy's roll.
	if game.player.position.z<-124.7 and approach<.0:approach=time
	if not first_wake and approach>.0 and time-approach>1.047:
		first_wake=true
		wake=time
		impulse.y=-2.327
	if not ferry_wake and game.stage==game.RESCUE and w.ferry.global_position.z> -173.6:
		ferry_wake=true
		wake=time
		impulse.y=2.596
	var dt_wake:=time-wake
	var hump:=sin(dt_wake*6.817)*exp(-dt_wake*1.656)
	var tip:=Vector2(.046-incline.dot(along),-.048+incline.dot(axis))
	tip.x+=.143*hump
	# Heave and damped angular response have separate natural periods.
	moment+=dt*((tip-tilt)*18.37-moment*4.394)
	tilt+=moment*dt
	heave+=dt*((wave.y+.143*hump-rise)*48.92-heave*8.112)
	rise+=heave*dt
	var drift:=axis*sin(t*.718)*.229+along*sin(t*.469)*.135
	position=PATCH+Vector3(drift.x,rise,drift.y)
	rotation=Vector3(tilt.x,FRAME+.057*sin(t*.53),tilt.y)
	# Both angles are relative to vertical, so roll does not drag the bell
	# around with its cage. The pivot itself has horizontal acceleration.
	var kick:float=(moment.x*3.86+sin(t*.72)*.21)
	impulse.x+=dt*(-19.3*sin(angles.x)-1.854*impulse.x+kick)
	impulse.y+=dt*(-17.6*sin(angles.y)-.779*impulse.y-kick*1.881)
	angles+=impulse*dt
	if absf(angles.x-tilt.x)>.354:
		angles.x=tilt.x+signf(angles.x-tilt.x)*.354
		impulse.x*=-.34
	if absf(angles.y-angles.x)>TRAVEL:
		var relative:=impulse.y-impulse.x
		angles.y=angles.x+signf(angles.y-angles.x)*TRAVEL
		impulse.x+=relative*.107
		impulse.y-=relative*1.381
		if absf(relative)>.463 and time-last_ring>.698:
			rings+=1
			last_ring=time
			var volume:float=clampf(-13.912+absf(relative)*4.626,-13.,-5.)
			game.sfx.at("buoy",bell.global_position,volume,1.+randf_range(-.012,.013),18.6)
	bell.rotation.x=angles.x-tilt.x
	clapper.rotation.x=angles.y-angles.x
	crest=maxf(crest,absf(rise))
	refresh(time)
