extends RefCounted

## Each pair of gum anchors holds a different volume of fluid. Short
## bridges stretch with the opening jaw. On a rupture one end beads up,
## and the scattered droplets leave the local frame for free flight.
const LIMIT:=72
const LINKS:=[-.817,-.697,-.334,.183,.541,.829]
static var cord:CylinderMesh

class Strand:
	var upper:Vector3
	var lower:Vector3
	var gauge:float
	var length:float
	var age:float
	var speed:float
	var hanging:float
	var torn:=false
	var closing:=1.

class Droplet:
	var p:Vector3
	var v:Vector3
	var r:float
	var age:=.0
	var lifespan:float
	var level:float

var rng:=RandomNumberGenerator.new()
var heavy:=false
var strands:Array[Strand]=[]
var drops:Array[Droplet]=[]
var mesh:MultiMesh
var total:=0
var flights:=0
var tears:=0
var impacts:=0
var exhales:=0
var gusts:=0
var rising:=false
var wake:=false
var wind:=.0
var delay:=.0
var age:=.0
var largest:=0
var breath_clock:=.0

func build(rig):
	heavy=rig.heavy
	rng.seed=160403 if heavy else 730711
	if not cord:
		cord=CylinderMesh.new()
		cord.height=1.
		cord.top_radius=1.
		cord.bottom_radius=1.
		cord.radial_segments=7
		cord.rings=16
		cord.cap_top=false
		cord.cap_bottom=false
		var shader:=ShaderMaterial.new()
		shader.shader=preload("res://shaders/filament.gdshader")
		cord.material=shader
	var emitter:=MultiMeshInstance3D.new()
	mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.instance_count=LIMIT
	mesh.visible_instance_count=0
	mesh.mesh=cord
	mesh.custom_aabb=AABB(Vector3(-3.2,-2.1,-4.7),Vector3(6.4,6.8,8.9))
	emitter.multimesh=mesh
	emitter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.name="Влага"
	rig.add_child(emitter)
	for i in LINKS.size():
		var strand:=Strand.new()
		var lateral:float=LINKS[i]
		strand.upper=attachment(lateral,false)
		strand.lower=attachment(lateral+rng.randf_range(-.047,.07),true)
		strand.gauge=rng.randf_range(.00211,.00419) if heavy else rng.randf_range(.00129,.00223)
		strand.length=rng.randf_range(.294,.359) if heavy else rng.randf_range(.237,.304)
		strand.speed=rng.randf_range(.414,.961)
		strand.hanging=rng.randf_range(.029,.086) if heavy else rng.randf_range(.018,.049)
		strand.age=rng.randf()
		if i==2 or i==3:
			strand.length*=.712
			strand.torn=true
		strands.append(strand)

func attachment(t:float,lower:bool)->Vector3:
	if heavy:
		var angle:=t*1.249
		var f:=absf(sin(angle))
		return Vector3(.315*sin(angle),1.444-.037*f+.004*sin(14.*angle)-(.041 if lower else .0),-.928-.431*cos(angle)+(.022 if lower else .0)+.004*sin(11.*angle))
	var x:=t*.886
	var u:=absf(x)
	var width:=.124*sin(x*4.574) if u<.289 else signf(x)*(.12+.079*(u-.289)/.711)
	var y:=.624+.046*u-.027*sin(PI*u*.94)+.0041*sin(x*18.7)+.0023*cos(x*28.)
	var z:=-1.349+.538*pow(u,1.61)+.0047*sin(x*16.8)
	return Vector3(width*(.937 if lower else 1.),y-(.041 if lower else .0),z+(.013 if lower else .0))

func draw(a:Vector3,b:Vector3,drag:Vector3,radius:float,bulge:float):
	if total>=LIMIT:return
	var rope:=b-a
	var h:=rope.length()
	if h<.00087 or radius<.00019:return
	var axis:=rope/h
	var bend:=drag-axis*drag.dot(axis)
	var amount:=bend.length()
	var x:=bend/amount if amount>.0001 else axis.cross(Vector3.RIGHT if absf(axis.x)<.84 else Vector3.UP).normalized()
	var z:=x.cross(axis)
	mesh.set_instance_transform(total,Transform3D(Basis(x,axis,z),a))
	mesh.set_instance_custom_data(total,Color(h,radius,bulge,amount))
	total+=1

func throw_drop(rig,p:Vector3,velocity:Vector3,r:float):
	if rig.attacker.game.loading or drops.size()>=LIMIT-8:return
	var d:=Droplet.new()
	d.r=r
	d.p=rig.to_global(p)
	d.v=rig.global_basis*velocity
	d.v+=rig.attacker.velocity.limit_length(6.)*.527
	d.lifespan=rng.randf_range(.146,.491)
	d.level=rig.attacker.global_position.y+.037
	drops.append(d)
	flights+=1

func scatter(rig,a:Vector3,b:Vector3,k:int,gain:float):
	for j in k:
		var f:=rng.randf()
		var p:=a.lerp(b,f)
		var v:=Vector3(rng.randfn(.0,.617),rng.randf_range(-.529,.727),rng.randf_range(-1.743,-.227))
		var radius:=rng.randf_range(.0014,.00439)*gain
		throw_drop(rig,p,v*gain,radius)

func drift(rig,dt:float):
	if drops.is_empty():return
	var inv:Transform3D=rig.global_transform.affine_inverse()
	for i in range(drops.size()-1,-1,-1):
		var d:Droplet=drops[i]
		d.age+=dt
		d.v*=exp(-dt*1.392)
		d.v.y-=dt*9.81
		d.p+=d.v*dt
		if d.age>=d.lifespan or d.p.y<d.level:
			drops.remove_at(i)
			continue
		var r:=d.r*(1.-smoothstep(.64,1.,d.age/d.lifespan))
		var tail:=d.p-d.v.normalized()*maxf(2.15*r,d.v.length()*.0051)
		draw(inv*d.p,inv*tail,Vector3.ZERO,r,2.)

func bridge(rig,s:Strand,dt:float,life:float,pitch:float,gait:float,jitter:float,shock:bool):
	var a:Vector3=rig.warped(&"Head",s.upper)
	var b:Vector3=rig.warped(&"Jaw",s.lower)
	var length:=a.distance_to(b)
	s.age+=dt*s.speed*(.74+.624*gait+.33*pitch)
	if not s.torn and (length>s.length or (shock and rng.randf()>.289)):
		s.torn=true
		tears+=1
		scatter(rig,a,b,4 if heavy else 3,1.126 if heavy else .824)
		s.age=.0
	if s.torn:
		if length<.419*s.length+.081 and s.age>.389 and not shock and life>.593:
			s.torn=false
			s.age=.0
			s.closing=.0
		else:
			var span:=s.hanging*(.614+.686*minf(1.,s.age))*(1.+jitter*.223)
			var direction:=Vector3(.171*jitter,-1.,.317*gait-.167).normalized()
			b=a+direction*minf(length*.684,span)
			if s.age>1.:
				throw_drop(rig,b,direction*.534,s.gauge*1.718)
				s.age=.0
	else:
		s.age=fmod(s.age,1.)
	if not s.torn and s.closing<1.:
		s.closing=minf(1.,s.closing+9.57*dt)
		var end:=a+Vector3(.171*jitter,-1.,.317*gait-.167).normalized()*minf(length*.684,s.hanging*.96)
		b=end.lerp(b,smoothstep(.0,1.,s.closing))
	var drag:=Vector3(-.004*jitter,-.018,.011*gait+.017*jitter)
	var gauge:=clampf(sqrt(.116/maxf(length,.018)),.438,1.23)
	var bead:=smoothstep(.027,1.,s.age)
	draw(a,b,drag,s.gauge*(gauge if not s.torn else .931)*life,bead)


func vapour(rig,p:Vector3,strength:float):
	var c=rig.attacker
	var clouds=c.game.impacts
	for i in (3 if strength>.85 else 2):
		if clouds.clouds.size()>=clouds.DUST-12:break
		var plume=clouds.Cloud.new()
		var gust:=Vector3(rng.randfn(.0,.797),rng.randf_range(.317,.832),rng.randf_range(-2.914,-1.836))
		plume.move=c.velocity.limit_length(5.)*.724+rig.global_basis*gust*strength
		plume.at=p+Vector3(rng.randfn(.0,.042),rng.randfn(.0,.027),rng.randfn(.0,.034))
		plume.time=rng.randf_range(.371,.594)
		plume.drag=4.781
		plume.current=Vector3(.138,.191,-.029)
		plume.size=rng.randf_range(.159,.295)*strength
		plume.density=rng.randf_range(.045,.137)*strength
		plume.tint=Color(.272,.325,.353)
		plume.seed=rng.randf_range(.0,17.)
		clouds.clouds.append(plume)
		exhales+=1

func tick(rig,dt:float,life:float,pitch:float,gait:float,cry:float):
	var c=rig.attacker
	var game=c.game
	if not game:return
	total=0
	age+=dt
	var distance:float=c.global_position.distance_squared_to(game.player.global_position)
	var admitted:bool=not game.loading and c.visible and distance<21.*21.
	var shock:bool=rig.brace.struck>impacts
	impacts=rig.brace.struck
	var rise:=cry>.347 or wake
	wake=false
	if not rise:rising=false
	if admitted and life>.311:
		delay-=dt
		breath_clock-=dt
		var tip:=Vector3(.0,1.43,-1.384) if heavy else Vector3(.0,.619,-1.377)
		var upper:Vector3=rig.warped("Head",tip)
		var lower:Vector3=rig.warped("Jaw",tip-Vector3.UP*.049)
		if rise and not rising:
			rising=true
			wind=.314 if heavy else .243
			delay=.0
			gusts+=1
			scatter(rig,upper,lower,18 if heavy else 9,1.261 if heavy else .921)
		if wind<=.0 and breath_clock<=.0 and cos(rig.breath)>.874 and distance<10.4*10.4:
			wind=.123
			breath_clock=1.27
		if wind>.0 and delay<=.0:
			delay=.077
			var strength:float=(.79+.517*cry) if rise else .634
			if not heavy:strength*=.746
			vapour(rig,rig.to_global(upper.lerp(lower,.461)),strength)
		wind=maxf(.0,wind-dt)
	if life>.013 and (game.loading or (admitted and distance<14.*14.)):
		for i in strands.size():
			var flutter:float=sin(9.26*age+i*4.237)+.177*cos(rig.breath*5.+i)
			bridge(rig,strands[i],dt,life,pitch,gait,flutter,shock)
	drift(rig,dt)
	mesh.visible_instance_count=total
	largest=maxi(largest,total)
