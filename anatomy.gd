extends Node3D

# Procedural animator in skeleton space. All distances in metres.
const Models=[preload("res://art/zvonar.glb"),preload("res://art/strizh.glb")]
const Flesh=preload("res://shaders/fauna.gdshader")
const Fields=preload("res://materials/fields.png")
const Epidermis=preload("res://materials/epidermis.png")
const Hide=preload("res://materials/t10_hide.png")
const Shell=preload("res://materials/t11_nacre.png")
const JOINTS=[
	["ArmL","ForeL","HandL"],["ArmR","ForeR","HandR"],
	["ThighL","ShinL","FootL"],["ThighR","ShinR","FootR"]]
const MAX_WOUNDS:=10
var wounds:=PackedVector4Array()
var wound_count:=0
var dirty:=false
var spittle=preload("res://spittle.gd").new()
var footing=preload("res://footing.gd").new()
var sail=preload("res://sail.gd").new()
var resonator=preload("res://resonator.gd").new()
var mantle=preload("res://mantle.gd").new()
var brace=preload("res://brace.gd").new()
var heavy:=false
var skeleton:Skeleton3D
var bones:={}
var bind_points:={}
var rest:={}
var pose:={}
var materials:={}
var focus:Vector3
var gait:=0.
var breath:=0.
var wound_index:=0
var moving:=false
var airborne:=[false,false,false,false]
var impact_leg:=0
var attacker
var start_fall:={}
var flank:=1.
static var blot:GradientTexture2D
var shadows:Array[Decal]=[]
var skins:Array[MeshInstance3D]=[]
var bias:=2.1

# Only distant street animals use the smaller index buffers. Keep the
# positional hit mesh and every bone bound to the original skin.
func distance_detail(gap2:float):
	var scale:=2.1
	if gap2>33.64:
		scale=lerpf(2.1,.775,smoothstep(5.8,11.372,sqrt(gap2)))
	if absf(scale-bias)<.017 and scale>.775 and scale<2.1:return
	if is_equal_approx(scale,bias):return
	bias=scale
	for skin in skins:skin.lod_bias=bias

func init(c):
	attacker=c
	wounds.resize(MAX_WOUNDS)
	heavy=c.kind==0
	var model:Node3D=Models[c.kind].instantiate()
	add_child(model)
	skeleton=model.find_children("*","Skeleton3D",true,false)[0]
	for k in skeleton.get_bone_count():
		var key:=skeleton.get_bone_name(k)
		bones[key]=k
		rest[key]=skeleton.get_bone_global_rest(k)
		bind_points[key]=rest[key].origin
	pigments()
	if heavy:resonator.build(self)
	for node in skeleton.get_children():
		if node is MeshInstance3D:
			mantle.see(node)
			node.extra_cull_margin=.9
			node.lod_bias=bias
			skins.append(node)
			for i in node.mesh.get_surface_count():
				var source:Material=node.mesh.surface_get_material(i)
				if materials.has(source.resource_name):
					node.set_surface_override_material(i,materials[source.resource_name])
				else:
					push_warning("Undefined tissue "+source.resource_name)
	contacts()
	spittle.build(self)
	breath=c.phase*1.52
	move(.001)

func material(key:String,col:String,r:float,t:int,light:=.0):
	var mat:=ShaderMaterial.new()
	mat.shader=Flesh
	mat.resource_name=key
	var nacre:=t==2 or t==6
	var settings={
		"details":Shell if nacre else Hide,"fields":Fields,"pores":Epidermis,
		"scale":1.93 if nacre else (1.07 if heavy else 1.64),
		"tint":Color(col),"rough":r,"striped":not heavy,"tissue":t,"glow":light}
	for k in settings: mat.set_shader_parameter(k,settings[k])
	materials[key]=mat

func pigments():
	material("hide","3e3634" if heavy else "67564b",.373 if heavy else .351,0)
	material("ridged","3b2724",.387,1)
	material("wart","775440",.36,1)
	material("lip","5b3830",.33,3)
	if heavy:material("adductor","ad5040",.351,11)
	material("maw","49131a",.658,10)
	material("tongue","a55142",.342,3)
	material("gums","81382b",.384,3)
	material("shell","f3d9b6",.38,2)
	material("valve","edd9be",.394,6)
	material("valve_inner","998465",.496,6)
	material("valve_lip","705336",.454,6)
	material("suture","866541",.51,2)
	material("bone","d3b78e",.382,2)
	material("horn","b38e63",.415,2)
	material("claw","372723",.396,2)
	material("fang","ffe3bb",.364,2)
	material("resin","281b18",.267,5)
	material("pupil","130d0d",.385,5)
	material("lure","ff8119",.376,7,.91)
	material("eye","ffad26" if heavy else "efc675",.31,5 if heavy else 9,1.568 if heavy else .527)
	material("glint","fff8db",.263,5,3.8)
	material("spine","703322",.38,4)
	material("frill","e8642a",.413,4,.316)
	material("sail","cb662d",.428,8,.234)

func place(key:StringName,at:Vector3,rotation_delta:Basis):
	var tr:=Transform3D(rotation_delta,at)
	pose[key]=tr
	skeleton.set_bone_global_pose(bones[key],Transform3D(rotation_delta*rest[key].basis,at))

func pivot(key:StringName,parent:StringName,rotation_delta:Basis):
	var tr:Transform3D=pose[parent]
	place(key,tr*(bind_points[key]-bind_points[parent]),tr.basis*rotation_delta)

func warped(key:StringName,point:Vector3)->Vector3:
	var t:Transform3D=pose[key]
	return t*(point-bind_points[key])

func joint_at(key:StringName)->Vector3:
	return pose[key].origin

func stain(hit:Dictionary,dir:Vector3):
	brace.receive(self,hit,dir)
	if not heavy:sail.impact(hit)
	var point:Vector3=hit.rest
	var width:float=clampf(sqrt(hit.force/41.),.524,1.19)
	var radius:float=(.121 if heavy else .086)*width
	if hit.plate:radius*=-1.38
	# A cluster of pellets enlarges the same mark and preserves older hits.
	for i in wound_count:
		var old:=wounds[i]
		var prior:=Vector3(old.x,old.y,old.z)
		if signf(old.w)!=signf(radius) or prior.distance_squared_to(point)>.0041:continue
		point=prior.lerp(point,.291)
		radius=signf(radius)*minf(.191,maxf(absf(old.w),absf(radius))*1.071)
		wounds[i]=Vector4(point.x,point.y,point.z,radius)
		dirty=true
		if hit.plate:mantle.receive(self,hit,dir)
		return
	wounds[wound_index]=Vector4(point.x,point.y,point.z,radius)
	wound_index=(wound_index+1)%MAX_WOUNDS
	wound_count=mini(wound_count+1,MAX_WOUNDS)
	dirty=true
	if hit.plate:mantle.receive(self,hit,dir)

func dress():
	dirty=false
	for mat in materials.values():
		mat.set_shader_parameter("injuries",wounds)
		mat.set_shader_parameter("injury_count",wound_count)

func leg(i:int,goal:Vector3,foot_basis:Basis,roll:float):
	# Two rigid lengths with an independent bend direction. The wrist stays
	# fixed during ground contact while the shoulder travels with the spine.
	var front:=i<2
	var side:=1. if i%2==1 else -1.
	var names:Array=JOINTS[i]
	var a:Vector3=bind_points[names[0]]
	var b:Vector3=bind_points[names[1]]
	var c:Vector3=bind_points[names[2]]
	var upper:=a.distance_to(b)
	var lower:=b.distance_to(c)
	var origin:=warped("Spine",a)
	var axis:=origin.direction_to(goal)
	if attacker.state==attacker.CHASE or attacker.state==attacker.STAGED:
		# Scapulae glide across the ribs before the elbow reaches full
		# extension. The hip has less freedom than the shoulder girdle.
		var spare:=upper+lower-.009-origin.distance_to(goal)
		var slide:float=.118 if front else .071
		var amount:=maxf(.0,-spare)
		if absf(spare)<slide:amount=pow(slide-spare,2.)/(4.*slide)
		var bend_room:=absf(lower-upper)+.009-origin.distance_to(goal)
		var retract:=maxf(.0,bend_room)
		if absf(bend_room)<.047:retract=pow(bend_room+.047,2.)/.188
		origin+=axis*(minf(amount,slide*(1.189 if heavy else .824))-minf(.061,retract))
	var reach:=clampf(origin.distance_to(goal),absf(lower-upper)+.008,upper+lower-.009)
	var wrist:=origin+axis*reach
	var pole:=Vector3(side*(.414+roll),-.04,1.) if front else Vector3(side*(.31+roll),-.018,-1.)
	var plane:=(pole-axis*axis.dot(pole)).normalized()
	var along:=(upper*upper-lower*lower+reach*reach)/(2.*reach)
	var elbow:=origin+axis*along+plane*sqrt(maxf(.00001,upper*upper-along*along))
	var upper_rotation:=Basis(Quaternion(a.direction_to(b),origin.direction_to(elbow)))
	var lower_rotation:=Basis(Quaternion(b.direction_to(c),elbow.direction_to(wrist)))
	place(names[0],origin,upper_rotation)
	place(names[1],elbow,lower_rotation)
	place(names[2],wrist,foot_basis)


func move(dt:float):
	var c=attacker
	if dirty:dress()
	brace.tick(dt)
	c.voice.tick(dt)
	var vault=c.entrance if c.entrance and c.entrance.active else null
	var den=c.den if c.den and c.den.calm else null
	var fright=c.fright if c.state!=c.DEAD else null
	var dead:bool=c.state==c.DEAD and not vault
	var in_cab:bool=dead and c.entrance and c.entrance.fell_in
	var wind:bool=c.state==c.WINDUP
	var spent:bool=c.state==c.RECOVER
	var staged:bool=c.state==c.STAGED
	var death:float=c.death_t
	if dead and start_fall.is_empty():
		start_fall=pose.duplicate()
		flank=c.collapse.flank if c.collapse.launched else (1. if c.tilt>=0 else -1.)
	if dead and death>1.75: return
	var life:=1.-smoothstep(.0,.97,death)
	var falling:float=c.collapse.drop(death) if dead else .0
	footing.prepare(self,dt)
	var motion:=minf(footing.pace*(.29 if heavy else .242),1.)
	gait=move_toward(gait,motion,dt*(6.8 if motion>gait else 4.82))
	c.phase+=dt*TAU*footing.step*life
	var phase:float=c.phase
	breath+=dt*(2.511 if heavy else 4.214)*life
	var cycle:=sin(breath)
	var sway:=sin(phase)*gait
	var vertical:=(-.5-.5*sin(2.*phase-.56))*gait
	var t:=0.
	if wind:
		t=clampf(1.-c.timer/(.68 if heavy else .42),0.,1.)
		impact_leg=c.attack_count%2
	if spent:
		t=1.+1.88*(maxf(.0,(1.05 if heavy else .96)-c.timer))
	var rear:=smoothstep(.0,.72,t)*(1.-smoothstep(.708,1.,t))
	var lunge:=smoothstep(.689,1.016,t)*(1.-smoothstep(1.11,1.8,t))
	var swipe:=smoothstep(.604,.986,t)*(1.-smoothstep(1.02,1.61,t))
	var hand_up:=smoothstep(.077,.604,t)*(1.-smoothstep(.753,1.087,t))
	var leap:=smoothstep(.555,1.014,t)*(1.-smoothstep(1.071,1.608,t))
	var cry:=smoothstep(.11,.93,t)*(1.-smoothstep(.99,1.29,t))
	var pain:=clampf(c.wound_t/.235,0.,1.)
	var flinch:=sin((1.-pain)*PI*1.25)*pain*1.59
	var side:=1. if impact_leg==1 else -1.
	if brace.struck>0:flinch*=.194
	var back:=lunge*(-.414 if heavy else -.366)+rear*.162+flinch*(.144 if heavy else .108)
	var lift:=.023*cycle+vertical*(.104 if heavy else .087)+(.175*rear-.131*lunge if heavy else -.149*rear+.442*leap)
	var spine_at:Vector3=bind_points.Spine+Vector3((.094 if heavy else .062)*sway+.128*side*rear,lift,back)
	var chest_pitch:=.029*cycle+.052*gait*cos(phase*2.)+.188*rear-.18*swipe+.165*flinch
	if not heavy: chest_pitch+=.47*leap-.246*rear
	var chest_roll:float=sway*.051+c.tilt*flinch*.208+hand_up*side*.17
	var chest_yaw:=.09*sway+side*((.291 if heavy else .079)*swipe-.223*rear)
	if not heavy and c.prowling:
		var drive:float=c.intercept.straining
		var bound:float=c.intercept.diving
		spine_at+=Vector3(.0,-.074*drive+.087*bound,-.079*drive-.059*bound)
		chest_roll+=sway*.046*drive
		chest_pitch+=.084*bound-.061*drive
	if heavy and c.rush>.0:
		spine_at+=Vector3(-.171*c.dip,-.219*c.rush,-.124*c.rush)
		chest_pitch-=.094*c.rush
		chest_roll+=.233*c.dip
		chest_yaw+=.077*c.dip
	if vault:
		chest_pitch=lerpf(chest_pitch,vault.pitch,vault.weight)
		chest_roll=lerpf(chest_roll,vault.roll,vault.weight)
		chest_yaw=lerpf(chest_yaw,vault.shoulder,vault.weight)
		spine_at.y+=vault.lift
	if den:
		spine_at.y-=den.low*(.246 if heavy else .147)
		chest_pitch+=den.pitch
	if fright:
		spine_at.y-=fright.lower*(.281 if heavy else .157)
		chest_pitch-=fright.shut*.156
		chest_roll+=fright.cringe*.126*fright.side
		chest_yaw+=fright.cringe*.337*fright.side
	if heavy and footing.compression>.0:
		var down:float=footing.compression*life
		spine_at+=Vector3(.0,-.093,-.061)*down
		chest_pitch-=.094*down
	if heavy and c==c.game.first and c.game.world.gallery.pressure.clock>=.0:
		var jet=c.game.world.gallery.pressure
		var sway_x:float=jet.sway*jet.weight
		spine_at+=Vector3(.145*sway_x,-.132*jet.weight,.061*jet.knock)
		chest_pitch+=.144*jet.knock-.053*jet.weight
		chest_roll-=.233*sway_x
		chest_yaw-=.082*sway_x
	spine_at.y+=footing.lift
	var uphill:float=sin(footing.slope)
	spine_at.y-=bind_points.Spine.z*maxf(uphill,.0)+bind_points.Spine.y*(1.-cos(footing.slope))
	spine_at.y-=absf(uphill)*(.245 if heavy else .161)
	var grade:=Basis.from_euler(Vector3(footing.slope,.0,footing.bank))
	var chest:=grade*Basis.from_euler(Vector3(chest_pitch,chest_yaw,chest_roll)+brace.ribs.offset)
	spine_at+=brace.trunk.offset
	if dead:
		var landed:Transform3D=c.collapse.fall(self,death,falling,in_cab)
		spine_at=landed.origin
		chest=landed.basis
	place("Spine",spine_at,chest)
	var listen:=.054*sin(.58*breath)+.074*sin(breath*.93)
	var aim:=.016+.056*gait if not heavy else .019
	var head_rot:=Vector3(aim+.034*cycle-.47*chest_pitch+.287*flinch+.174*rear+.143*swipe,listen-.74*chest_yaw+c.tilt*flinch*.324,.048*cos(breath*.81)-chest_roll*.63-c.tilt*.136*flinch)
	var snarl:=(.299 if heavy else .239)+.086*cycle+.048*gait*cos(phase*2.)+rear*.466+cry*.378+flinch*.239
	if not heavy and c.prowling:
		var drive:float=c.intercept.straining
		var bound:float=c.intercept.diving
		spine_at+=Vector3(.0,-.074*drive+.087*bound,-.079*drive-.059*bound)
		chest_roll+=sway*.046*drive
		chest_pitch+=.084*bound-.061*drive
	if heavy and c.rush>.0:
		head_rot+=Vector3(-.069*c.rush,-.096*c.dip,.053*c.dip)
		snarl-=.13*c.rush
	if heavy and c==c.game.first and c.game.world.gallery.pressure.clock>=.0:
		var jet=c.game.world.gallery.pressure
		head_rot.x+=.216*jet.knock-.123*jet.weight
		head_rot.y-=jet.sway*(.349*jet.weight-.172*jet.knock)
		head_rot.z-=.208*jet.sway*jet.knock
		snarl+=.275*jet.knock
	var opening:=cry
	var utterance:float=c.voice.gape
	var force:float=c.voice.pressure
	var sound:=utterance
	if staged and heavy and not den and c.game.stage!=c.game.POWER and not c.voice.active:sound=.58
	if c.voice.active or sound>.0:
		var flutter:float=sin(c.voice.vibrato)*force
		var speak:float=sound*(1.-.897*cry)
		opening=maxf(opening,.813*sound+.187*force)
		snarl+=speak*(.499 if heavy else .624)+.046*flutter
		head_rot.x+=speak*(.122 if heavy else .144)+.013*flutter
		head_rot.y+=.038*force*sin(c.voice.age*16.)
		head_rot.z+=.021*force*cos(c.voice.age*19.)
	if den:
		head_rot.x+=den.nod
		head_rot.y+=den.swivel
		snarl*=1.-.416*den.low
	if fright:
		head_rot.y+=fright.glance
		head_rot.x-=.218*fright.lower
		snarl*=1.-.786*fright.shut
	if vault:
		head_rot.x+=vault.head*vault.weight
		head_rot.y*=1.-.84*vault.fold
		snarl=lerpf(snarl,minf(.371,snarl),vault.tuck)
	if dead:
		var old_jaw:Basis=start_fall.Head.basis.transposed()*start_fall.Jaw.basis
		snarl=lerpf(clampf(-old_jaw.get_euler().x,.07,1.18),.127,smoothstep(.171,.774,death))
		snarl+=.122*c.collapse.rebound(death-.072)
		pivot("Head","Spine",c.collapse.skull(self,death)*Basis.from_euler(brace.skull.offset*life))
	else:
		pivot("Head","Spine",Basis.from_euler(head_rot+brace.skull.offset*life))
	if heavy:mantle.rotate(self,dt,cycle,swipe,opening,life,falling)
	var gape:Vector3=brace.jaw.offset*life
	pivot("Jaw","Head",Basis.from_euler(Vector3(-minf(1.284,snarl+gape.x),gape.y,gape.z)))
	if not heavy and c.maul.attempts>0 and leap>.001 and not dead:
		var pull:float=c.maul.muzzle(self)
		if pull>.0001:
			# Shorten the bound from the shoulders. Set every dependent
			# joint again before posing the gills or warping the hit mesh.
			var correction:=Vector3(.0,-.077*pull,pull)
			for link in [&"Spine",&"Head",&"Jaw"]:
				var frame:Transform3D=pose[link]
				place(link,frame.origin+correction,frame.basis)
	if c.voice.active:c.voice.locate(self)
	if heavy:resonator.deform(self,cycle,opening,snarl+gape.x,pain,life)
	focus=warped("Head",Vector3(0,1.54,-1.019) if heavy else Vector3(0,.678,-.956))
	if not heavy:
		sail.flex(self,dt,phase,rear,leap,opening,life,falling)
		for i in 7:
			var amp:float=(.15+.032*gait)*sin(phase*.87+breath*.547-.603*i)
			var curl:=(-.311 if i==0 else .059)*leap+.037*cos(breath-i*.391)
			var extension:Vector3=Vector3(curl,amp,0.)+brace.tail.offset*(.21+.047*i)
			if vault:extension=vault.tail(i,extension)
			if fright:extension+=Vector3(.037*fright.shut,fright.curl*fright.side*.52,.0)
			pivot("Tail"+str(i),"Spine" if i==0 else "Tail"+str(i-1),Basis.from_euler(extension).slerp(Basis(Vector3.UP,flank*.163),falling))
	for i in 4:
		var front:=i<2
		var s:=1. if i%2==1 else -1.
		var step_cycle:=phase+(PI if i==1 or i==2 else 0.)+(.335 if not front else 0.)
		var u:=fposmod(step_cycle/TAU,1.)
		var release:=maxf(swipe,hand_up) if heavy and front and i==impact_leg else (leap if not heavy else .0)
		footing.position_paw(self,i,u,gait,dt,release)
		var stance=footing.paws[i]
		var foot:Vector3=stance.wrist
		var base:Basis=stance.basis
		var bend:=.0
		var twist:=.0
		var yaw:=.0
		var spread:=.0
		if heavy and front:
			if i==impact_leg:
				foot.x+=s*(.372*hand_up-1.057*swipe)
				foot.z+=.325*hand_up-1.339*swipe
				foot.y+=1.543*hand_up+.652*swipe
				twist=s*.733*(hand_up+swipe)
				bend+=.181*hand_up-.483*swipe
				yaw=s*(.783*swipe+.363*hand_up)
				spread=.37*hand_up
			else:
				foot.x+=s*.127*lunge
				foot.z-=.275*lunge
		if not heavy:
			foot.y+=(.758 if front else .104)*leap
			foot.z+=(-.651 if front else -.288)*leap
			bend-=.242*leap
			foot.x+=s*.107*leap
		if dead:
			var down:Transform3D=c.collapse.limbs(self,i,death,in_cab)
			base=down.basis
			foot=down.origin
			spread=(-.324 if in_cab else .751)*falling
		var recoil:Vector3=brace.paws[i].offset*life
		foot+=recoil
		if not dead:foot.y=maxf(.049+minf(.0,stance.surface),foot.y)
		bend-=recoil.z*.691
		twist+=recoil.y*s*.496
		spread+=recoil.length()*.703
		var orientation:=base*Basis.from_euler(Vector3(bend,yaw,twist))
		if vault:
			var fold:Transform3D=vault.limbs(i,foot,orientation)
			foot=fold.origin
			orientation=fold.basis
			spread-=.227*vault.weight
		leg(i,foot,orientation,spread)
		if front and heavy and c.maul.open and i==impact_leg and not dead:
			var margin:float=c.maul.clearance(self)
			if margin>.0001:
				foot.z+=margin
				leg(i,foot,orientation,spread)
		airborne[i]=stance.lifted
	if fright:fright.blend(self)
	spittle.tick(self,dt,life,snarl,gait,opening)
	ground_shadow(0,pose.Spine.origin,.49,.648)
	ground_shadow(1,focus,.462,.428)
	for idx in 4:
		var step:Vector3=pose[JOINTS[idx][2]].origin
		ground_shadow(idx+2,step+Vector3.FORWARD*(.153 if heavy else .089),.791,.327)
	var color:=Vector3(life,.936+.19*cycle+.32*cry,flinch)
	for key in ["eye","glint","frill","sail"]: materials[key].set_shader_parameter("pulse",color)


func contacts():
	if not blot:
		blot=GradientTexture2D.new()
		blot.width=128
		blot.height=128
		blot.fill=GradientTexture2D.FILL_RADIAL
		blot.fill_from=Vector2(.5,.5)
		blot.fill_to=Vector2(1.,.5)
		var grad:=Gradient.new()
		grad.offsets=PackedFloat32Array([0.,.182,.445,.636,.866,1.])
		grad.colors=PackedColorArray([Color(.03,.02,.02,1.),Color(.03,.02,.02,.919),Color(.03,.02,.02,.639),Color(.03,.02,.02,.253),Color(.03,.02,.02,.044),Color(.03,.02,.02,.0)])
		blot.gradient=grad
	for j in 6:
		var obj:=Decal.new()
		obj.texture_albedo=blot
		obj.size=Vector3(2.932,.55,3.8) if j==0 else (Vector3(1.96,.5,1.89) if j==1 else Vector3(1.002,.421,1.237))
		if not heavy:
			obj.size.x*=.543
			obj.size.z*=.65
		obj.upper_fade=.34
		obj.lower_fade=.24
		obj.distance_fade_enabled=true
		obj.distance_fade_begin=22
		obj.distance_fade_length=8
		obj.cull_mask=3
		shadows.append(obj)
		add_child(obj)

func ground_shadow(i:int,point:Vector3,opacity:float,clearance:float):
	var blotch:=shadows[i]
	var grade:=Basis.from_euler(Vector3(footing.slope,.0,footing.bank))
	var ground:float=footing.paws[i-2].surface if i>=2 else footing.lift+grade.z.y*point.z+grade.x.y*point.x
	blotch.basis=grade
	blotch.position=Vector3(point.x,.021+ground,point.z)
	var dist:=maxf(0.,point.y-ground-(clearance if heavy else clearance*.576))
	var amount:=opacity/(1.+dist*(3.74 if i>=2 else .936))
	if attacker.entrance and attacker.entrance.active:amount*=attacker.entrance.landing
	blotch.modulate=Color(1.,1.,1.,amount)
