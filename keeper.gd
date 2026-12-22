extends "res://posed_rig.gd"

## Bind in +Z towards the toes, +X towards the left hand. The world root
## shares the camera's heading but not its head movements or recoil.
const Model=preload("res://art/keeper.glb")
const Drape=preload("res://shaders/stormcoat.gdshader")
const Canvas=preload("res://materials/t08_canvas.png")
const Leather=preload("res://materials/t07_leather.png")
const Trim=preload("res://shaders/haberdashery.gdshader")
const Knit=preload("res://materials/stockinette.png")
const Fields=preload("res://materials/fields.png")
const Solver=preload("res://deckhand.gd")
const SHADE:=2048
var p
var model:Node3D
var visible_parts:=[]
var guns:=[]
var palette:={}
var active:=false
var loop:=Vector2.ZERO
var current:=-1
var checks:=0
var peak:=.0
var knees:=[Vector3.ZERO,Vector3.ZERO]
var ankles:=[Vector3.ZERO,Vector3.ZERO]
var soles:=[Vector3.ZERO,Vector3.ZERO]
var target:=[Vector3.ZERO,Vector3.ZERO]
var captions:=["L","R"]
var contact:=[false,false]

func wear(k:String,hex:String,fabric:int,age:float,span:=1.,rough:=.798,wear_mask:=.47):
	var mat:=ShaderMaterial.new()
	mat.shader=Drape
	var hide:=fabric==1
	for pair in [["fields",Fields],["canvas",Leather if hide else Canvas],["tint",Color(hex)],["fabric",fabric],
			["age",age],["luma",.052 if hide else .048],["rough",rough],["wear",wear_mask],["span",span],
			["sheen",.427 if hide else .25],["light",.096]]:
		mat.set_shader_parameter(pair[0],pair[1])
	palette[k]=mat

func fabric():
	wear("dryduck","414832",0,.419,.963,.698)
	wear("wader","524d3f",4,.373,1.19,.836)
	wear("double","6a5139",4,.484,1.21,.813)
	wear("lining","786541",0,.536,4.173,.812)
	wear("stiff","3f4337",0,.419,3.126,.717)
	wear("shade","272b27",4,.179,2.351)
	wear("keeperleather","4f3121",1,.71,2.378,.56)
	wear("welt","61391f",1,.563,6.11,.53)
	wear("tread","281f1b",4,.214,3.79,.613)
	wear("galosh","2b241f",1,.407,1.513,.462)
	wear("hullboot","3f2a1c",1,.631,.811,.514)
	wear("buff","7c4728",1,.759,5.631,.574)
	wear("waxflax","97724e",3,.733,13.473,.824)
	wear("holes","161613",4,.057,3.,.84)
	var mat:=ShaderMaterial.new()
	mat.shader=Trim
	for pair in [["fields",Fields],["loops",Knit],["dye",Color("bc8645")],["kind",1],["aged",.63],
			["metal",.64],["light",.084]]:
		mat.set_shader_parameter(pair[0],pair[1])
	palette.catches=mat

func setup(person):
	p=person
	if "--no-body" in OS.get_cmdline_user_args():return
	fabric()
	guns.resize(3)
	model=Model.instantiate()
	p.add_child(model)
	model.name="Плащ и сапоги"
	model.top_level=true
	p.torch.shadow_caster_mask&=~SHADE
	p.cam.cull_mask|=SHADE
	bind_skeleton(model.find_children("*","Skeleton3D",true,false)[0])
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.extra_cull_margin=1.19
		if mesh.name.begins_with("Shade"):
			mesh.layers=SHADE
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if mesh.name.begins_with("ShadeGun"):guns[int(String(mesh.name)[-1])]=mesh
		else:
			mesh.layers=2
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			visible_parts.append(mesh)
			for i in mesh.mesh.get_surface_count():
				var material:Material=mesh.mesh.surface_get_material(i)
				if not palette.has(material.resource_name):
					push_warning("Missing dock material "+material.resource_name)
					continue
				mesh.set_surface_override_material(i,palette[material.resource_name])
	active=true
	model.visible=false

func upper():
	# Aim a simple shadow caster with the same yaw as the selected weapon.
	var which:int=p.weapon
	if current!=which:
		current=which
		for i in 3:guns[i].visible=i==which
	var pitch:float=p.head.rotation.x
	var reach:=clampf(pitch,-.655,.89)
	bend("Lumbar",Basis.from_euler(Vector3(-.037*reach,.0,.0)))
	bend("Thorax",Basis.from_euler(Vector3(-.117*reach,.0,.0)))
	bend("Head",Basis.from_euler(Vector3(-.337*pitch,.0,.0)))
	var lift:float=clampf(p.shove.weight+.723*p.reload_fraction() if p.reload_time>.0 else p.shove.weight,.0,1.)
	var shoulder:Vector3=Vector3(-.123,1.367,.079)+pose.Pelvis.origin-bind_points.Pelvis
	var angle:float=-.049-reach-.217*p.zoom+.873*p.at_rest-.157*lift
	var turn:=Basis.from_euler(Vector3(angle,.047+.867*p.shove.weight,-.419*lift))
	var grip:Vector3=shoulder+turn*Vector3(.0,.0,.429 if which==0 else .312)
	grip.x+=.107*p.zoom
	grip.y+=.091*p.zoom-.137*p.arms.lower
	put("Receiver",grip,turn)
	for i in 2:
		var s:=1. if i==0 else -1.
		var sd:String=captions[i]
		var shoulder_name:="Arm"+sd
		var elbow_name:="Elbow"+sd
		var wrist_name:="Hand"+sd
		var a:Vector3=bind_points[shoulder_name]
		var b:Vector3=bind_points[elbow_name]
		var c:Vector3=bind_points[wrist_name]
		var base:Vector3=warp("Thorax",a)
		var aim_at:Vector3=grip+turn*Vector3(.041*s,-.043,.0)
		if i==0:aim_at+=turn*Vector3(.0,.036,.091 if which==0 else .281)
		var chain:=Solver.solve(a,b,c,base,aim_at,Vector3(s*.667,-1.,-.471))
		put(shoulder_name,base,chain[2])
		put(elbow_name,chain[0],chain[3])
		put(wrist_name,chain[1],turn)

func leg(i:int,ankle:Vector3,basis:Basis,toe:float):
	var s:=1. if i==0 else -1.
	var sd:String=captions[i]
	var h:="Femur"+sd
	var k:="Knee"+sd
	var f:="Ankle"+sd
	var a:Vector3=bind_points[h]
	var b:Vector3=bind_points[k]
	var c:Vector3=bind_points[f]
	var base:Vector3=warp("Pelvis",a)
	var chain:=Solver.solve(a,b,c,base,ankle,Vector3(s*.163,.039,1.))
	put(h,base,chain[2])
	put(k,chain[0],chain[3])
	put(f,chain[1],basis)
	bend("Toe"+sd,Basis(Vector3.RIGHT,toe))
	knees[i]=model.to_global(chain[0])
	ankles[i]=model.to_global(chain[1])
	soles[i]=model.to_global(chain[1]+basis*Vector3(.0,-.105,.0))
	target[i]=model.to_global(ankle)
	peak=maxf(peak,ankles[i].distance_to(target[i]))
	checks+=1

# Read the support from the same world the player walks through. Under the
# water in the station and on the stair flight the tread mesh deliberately
# differs from the smoother collision ramp.
var probe:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.DOWN,1|8)
var floors:=PackedFloat32Array([0.,0.])

static func relief(point:Vector3,height:float)->float:
	var x:=point.x
	var z:=point.z
	if x>=24. and x<38. and absf(z+39.)<2.04:
		return .72+.175*(floorf((x-24.)/.35)+1.)
	if absf(x)<2.78 and absf(z)<16.6 and height<.15:
		var y:=.049
		if absf(z-snappedf(z,.682))<.173:y=.093
		if absf(absf(x)-.775)<.089:y=.231
		return maxf(height,y)
	if x>17.15 and x<18.85 and z< -13.27 and z> -43.68:return maxf(height,.778)
	return height

func surface(sole:Vector3,aim:Vector3)->float:
	var top:float=p.position.y+.467
	var start:=Vector3(sole.x,top,sole.z)
	var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
	probe.from=start
	probe.to=start-Vector3.UP*1.231
	var r:=space.intersect_ray(probe)
	var h:float=r.position.y if r else p.position.y+.008
	h=relief(sole,h)
	var tip:=sole+aim*.143
	var fore:=relief(tip,h)
	if fore>h:h=fore
	return h

# Follow the cadence measured by the real footsteps. Contact is defined by
# distance, not time. A braking foot can settle even when the cycle stops.
var last_place:=Vector3.ZERO
var started:=false
var amount:=.0
var heading:=Vector3.ZERO
var key_speed:=Vector2.ZERO
var previous_velocity:=Vector3.ZERO
var height:=.96
var rot:=[Basis.IDENTITY,Basis.IDENTITY]
var toe:=[.0,.0]
var goal:=[Vector3.ZERO,Vector3.ZERO]
var phase:=[.0,.0]
var patch:=[Vector3.ZERO,Vector3.ZERO]
var anchored:=[false,false]
var bias:=[Vector3.ZERO,Vector3.ZERO]
var aside:=.0
var aligned:=.0

func toe_arc(i:int,dt:float,new_location:bool,step:float):
	var s:=1. if i==0 else -1.
	var speed:float=p.gait.running
	var u:=fposmod(p.walk/PI+(1. if i==0 else .0),2.)
	var along:Vector3=model.global_basis.transposed()*heading
	var sideways:=absf(along.x)
	var backward:=smoothstep(.15,.83,-along.z)
	var heading_scale:=smoothstep(.013,.937,along.length())
	# The weight transfer is earlier side-on. The reaching foot goes
	# around the other shin rather than crossing through its support.
	var side_push:=smoothstep(.11,.531,sideways)
	var lateral_reach:=.163/maxf(.045,sideways)
	var pace:float=minf(lerpf(.619,.422,speed),2.*lateral_reach/step)
	var get_up:=smoothstep(pace-.22,pace+.431,u)
	var catch:=smoothstep(.0,.131,u)
	var flight:=clampf((u-pace)/(2.-pace),.0,1.)
	# Shorten the reach over a downward tread. The hind leg extends
	# while the supporting toe stays on its riser.
	var grade:float=smoothstep(.043,.46,-p.gait.climb)
	var swing_front:float=lerpf(.366,.388,speed)-(.076+.036*speed)*grade
	swing_front=minf(swing_front,lateral_reach)
	var shift:=swing_front-step*u+smoothstep(.0,1.,flight)*2.*step
	var lift:=.0 if u<pace else sin(PI*flight)
	var pivot_angle:=.841*get_up*(1.-smoothstep(.336,.831,flight))
	pivot_angle-=.193*(1.-catch)+.193*smoothstep(.71,.961,flight)
	pivot_angle*=amount*lerpf(1.,-.51,backward)*(1.-.61*sideways)
	var raise:=lift*(.126+.089*speed)*amount
	var idle_z:=.215-.057*s
	var idle_x:=.196*s
	var stance:=lerpf(lerpf(.146,.11,speed),.259,side_push)
	var aim:=Vector3(s*stance,.0,.047)+along*shift
	# On side steps, cross in front with the reaching foot. The other
	# one closes the gap without interpenetrating its shin.
	aim.x=s*clampf(aim.x*s,.081,.449)
	aim.z+=.141*(.37+lift)*sideways*(1. if along.x*s>.0 else -1.)
	var mix_amt:=amount*heading_scale
	var position:=Vector3(idle_x,.0,idle_z).lerp(aim,mix_amt)
	# If the capsule is redirected by a car, a wall or a curb midway
	# through a step, leave the supporting toe behind until heel lift.
	var along_floor:=u<=pace and mix_amt>.273
	var offset:Vector3=bias[i]
	if new_location:offset=Vector3.ZERO
	elif along_floor and anchored[i] and phase[i]<=u:
		var old:=model.to_local(patch[i])
		old.y=position.y
		var carry:Vector3=old-position
		offset=carry.limit_length(.224)*smoothstep(.247,.863,mix_amt)
	else:
		offset*=exp(-dt*(19.41 if mix_amt>.251 else 27.01))
		if offset.length_squared()<.00000001:offset=Vector3.ZERO
	var former:=position
	position+=offset
	position.x=s*clampf(position.x*s,.081,.449)
	position.z=clampf(position.z,minf(former.z,-.361),maxf(former.z,.446))
	bias[i]=position-former
	patch[i]=model.to_global(position)
	anchored[i]=along_floor
	var pose_in_world:Vector3=patch[i]
	var side_angle:=s*.086+.218*along.x*mix_amt
	var yawed:=Basis(Vector3.UP,side_angle)
	var ahead:=model.global_basis*yawed.z
	var flat:=surface(pose_in_world,ahead)
	if new_location:floors[i]=flat
	else:floors[i]=move_toward(floors[i],flat,dt*(3.46 if absf(p.gait.climb)>.133 else 2.67))
	position.y=floors[i]-model.global_position.y+.105
	# The rear foot on the higher tread already starts partway up.
	# Spend only the remaining clearance lifting the heel in flight.
	var budget:=maxf(.0,.463-position.y)
	var demand:=raise+maxf(.0,sin(pivot_angle))*.171+(1.-cos(pivot_angle))*.105
	var fraction:=clampf(budget/maxf(.001,demand),.0,1.)
	position.y+=raise*fraction
	pivot_angle*=fraction
	var axis:=yawed*Basis(Vector3.RIGHT,pivot_angle)
	var foot_pivot:=Vector3(.0,-.105,.171 if pivot_angle>.0 else -.066)
	position+=yawed*foot_pivot-axis*foot_pivot
	rot[i]=axis
	toe[i]=-maxf(.0,pivot_angle)*.513
	goal[i]=position
	phase[i]=u
	contact[i]=u<=pace or mix_amt<.011
	var xz:=Vector2(position.x-.095*s,position.z+.007)
	var vertical_limit:=sqrt(maxf(.034,.818*.818-xz.length_squared()))
	var level:=position.y+.016+vertical_limit
	height=minf(height,level)

func tick(dt:float):
	if not active:return
	if p.hp<=.0 or p.game.boarding.active:
		retire()
		return
	var angle:float=p.rotation.y+PI
	var axis:=Basis(Vector3.UP,angle)
	var fresh:bool=not started or p.global_position.distance_squared_to(last_place)>.563
	var velocity:Vector3=p.gait.last_velocity
	velocity.y=.0
	var moving:=smoothstep(.069,2.1,velocity.length())
	var lean:=smoothstep(.677,1.31,-p.head.rotation.x)
	var retreat:=lerpf(.147,.397,lean)
	if fresh:
		previous_velocity=velocity
		key_speed=Vector2.ZERO
		loop=Vector2.ZERO
		heading=velocity.normalized()
		aside=retreat
		amount=moving
		started=true
	var lateral:=axis.transposed()*(velocity-previous_velocity)
	previous_velocity=velocity
	key_speed+=Vector2(-lateral.z,lateral.x)*.471
	key_speed-=(loop*37.81+key_speed*2.977)*dt
	loop=(loop+key_speed*dt).limit_length(.64)
	aside=lerpf(aside,retreat,1.-exp(-dt*13.76))
	amount=lerpf(amount,moving,1.-exp(-dt*(13.57 if moving>amount else 10.621)))
	if velocity.length_squared()>.072:
		heading=heading.lerp(velocity.normalized(),1.-exp(-dt*17.697))
	last_place=p.global_position
	var base:Vector3=p.position+axis*Vector3(.0,.009,-aside)
	# The eyes can lean some way forward of the waist. Re-evaluate the
	# grade at the pivot, rather than at the capsule under the eyes.
	if absf(base.z+39.)<2.117 and base.x>23.43 and base.x<38.6:
		var under:=clampf(base.x-24.,.0,14.)
		var ahead:=clampf(p.position.x-24.,.0,14.)
		base.y+=minf(.139,under-ahead)*.5
	remember(fresh)
	root=Transform3D(axis,base)
	model.global_transform=root
	model.visible=true
	var step:float=PI/p.gait.cadence()
	height=.955
	for i in 2:toe_arc(i,dt,fresh,step)
	var walk:float=p.walk
	var sway:float=sin(walk+.116)*amount
	var tend:=clampf(maxf(goal[0].y,goal[1].y)+.391,.887,.955)
	height=clampf(height,.738,tend)
	if fresh:aligned=height
	else:aligned=lerpf(aligned,height,1.-exp(-dt*(67.2 if height<aligned else 27.1)))
	var core:=Vector3(sway*.019,aligned,-.009+amount*.013)
	put("Pelvis",core,Basis.from_euler(Vector3(.0,.117*sway,-.041*sway)))
	upper()
	bend("Loop",Basis.from_euler(Vector3(-.171+loop.x,.0,-.116+loop.y)))
	for i in 2:leg(i,goal[i],rot[i],toe[i])

func retire():
	ready=false
	if model:model.visible=false

# The keys, coat, boots and their shared sun shadow render at the
# camera's fractional step. Keep the physics result for sound and water.
var previous_pose:={}
var previous_root:=Transform3D.IDENTITY
var root:=Transform3D.IDENTITY
var ready:=false
var presented:=false
var frames:=0

func remember(fresh:bool):
	ready=not fresh and model.visible
	if ready:
		previous_root=model.global_transform
		previous_pose=pose.duplicate()

func draw(f:float):
	if not ready or not model.visible:return
	presented=true
	model.global_transform=previous_root.interpolate_with(root,f)
	for key in bones:
		var old:Transform3D=previous_pose[key]
		var moved:=old.interpolate_with(pose[key],f)
		rig.set_bone_global_pose(bones[key],Transform3D(moved.basis*rest[key].basis,moved.origin))
	frames+=1

func restore():
	if not presented:return
	presented=false
	model.global_transform=root
	for key in bones:
		var item:Transform3D=pose[key]
		rig.set_bone_global_pose(bones[key],Transform3D(item.basis*rest[key].basis,item.origin))

func footprint(i:int)->Vector3:
	# Plant on the ball of the foot as the tread rolls forward.
	return ankles[i]+model.global_basis*rot[i]*Vector3(.0,-.105,.085)

func preview(place:Vector3,warm:bool):
	if not active:return
	model.visible=warm
	if warm:model.global_position=place+Vector3(.0,.0,-3.)
