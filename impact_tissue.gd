extends Node3D
## Short, local splashes. A hard hit expels pale flakes of nacre. Softer
## material gives a dark mist and a small set of specular, stretching beads.
## A single spatial cue is allowed for each material in a shotgun blast.
const LIMIT:=216
var game
var impacts
var rng:=RandomNumberGenerator.new()
var beads:MultiMesh
var drops:=[]
var heard:=[-1,-1]
var struck:=[0,0]
var cues:=[0,0]
var broken:=0
var spent:=0
var launched:=0
var mist:=0

class Drop:
	var time:float
	var age:=.0
	var move:Vector3
	var at:Vector3
	var radius:float
	var tint:Color
	var landing:float

func _ready():
	rng.seed=417390
	game=get_parent()
	impacts=game.impacts
	var drop:=SphereMesh.new()
	drop.radius=1.
	drop.height=2.
	drop.radial_segments=7
	drop.rings=3
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.albedo_color=Color(1.,1.,1.)
	mat.roughness=.223
	mat.metallic_specular=.73
	drop.material=mat
	beads=impacts.batch(drop,LIMIT)

func warm_up(p:Vector3,show:bool):
	if show:
		beads.set_instance_transform(0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.03),p))
		beads.set_instance_color(0,Color(.21,.006,.003))
	beads.visible_instance_count=1 if show else 0

func hit(report:Dictionary,dir:Vector3):
	var kind:=1 if report.plate else 0
	struck[kind]+=1
	var at:Vector3=report.position
	var n:Vector3=report.normal
	var from:Vector3=game.player.cam.global_position
	if n.length_squared()<.96:n=-dir
	var shotgun:bool=game.player.weapon==1
	var impulse:=clampf(sqrt(maxf(.013,report.force/42.)),.52,1.26)
	var power:=impulse*(.771 if shotgun else 1.)
	var sfx_id:int=game.player.total_shots
	if heard[kind]!=sfx_id:
		heard[kind]=sfx_id
		var sound:=("shellcrack" if kind else "thump")+str(rng.randi_range(0,1))
		game.sfx.at(sound,at,(-5.6 if kind else -7.9)+(.6 if shotgun else .0),rng.randf_range(.946,1.119),8.43)
		cues[kind]+=1
	if at.distance_squared_to(from)>39.*39.:return
	var start:=at+n*.047
	var foot:=PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*3.07,1|16)
	var surface:=get_world_3d().direct_space_state.intersect_ray(foot)
	var bottom:float=surface.position.y+.011 if surface else at.y-2.81
	var axis:=n.cross(Vector3.UP if absf(n.y)<.917 else Vector3.BACK).normalized()
	var weight:Vector3=report.collider.velocity
	var drift:=weight*.127
	var outward:Vector3=dir.bounce(n)
	if kind:flakes(at,n,axis,outward,drift,shotgun,bottom,power)
	else:droplets(at,n,axis,outward,drift,shotgun,bottom,power)
	for j in (3 if shotgun else (7 if kind else 13)):
		var limb:=axis.rotated(n,rng.randf()*TAU)
		var v:=limb*rng.randf_range(.064,1.214)+n*rng.randf_range(.23,1.)+outward*.21
		var c=impacts.Cloud.new()
		c.move=v*rng.randf_range(.62,2.44)*power+drift
		c.at=at+v*.039
		c.density=rng.randf_range(.45,.911)*power
		if kind:
			c.tint=Color(.43,.328,.167)*rng.randf_range(.681,1.48)
			c.time=rng.randf_range(.178,.418)
			c.size=rng.randf_range(.136,.191)*power
		else:
			c.tint=Color(.072,.0032,.0023)*rng.randf_range(.349,1.306)
			c.density*=.817
			c.time=rng.randf_range(.094,.251)
			c.size=rng.randf_range(.124,.232)*power
		c.seed=rng.randf()*16.
		if impacts.clouds.size()>=impacts.DUST:impacts.clouds.pop_front()
		impacts.clouds.append(c)
		mist+=1

func flakes(at:Vector3,n:Vector3,axis:Vector3,reflect:Vector3,drift:Vector3,pellet:bool,bottom:float,power:float):
	for j in (6 if pellet else 21):
		var d:=axis.rotated(n,TAU*rng.randf())
		var v:=d*rng.randf_range(.416,1.05)+n*rng.randf_range(.092,.86)+reflect*.347
		var chip=impacts.Fragment.new()
		chip.at=at+n*.016+d*.024*rng.randf()
		chip.move=drift+v.normalized()*rng.randf_range(1.47,5.684)*power
		chip.floor_y=bottom
		chip.time=rng.randf_range(.326,.796)
		chip.steel=.0
		chip.spin=d
		chip.frame=Basis(n.cross(d),n,d)
		chip.angular=rng.randf_range(-32.8,32.46)
		var h:=rng.randf_range(.009,.051)*power
		chip.size=Vector3(h,h*.352,h*rng.randf_range(.627,1.471))
		chip.tint=Color(.782,.59,.369)*rng.randf_range(.391,1.189)
		if impacts.shards.size()>=impacts.CHIPS:impacts.shards.pop_front()
		impacts.shards.append(chip)
		broken+=1

func droplets(at:Vector3,n:Vector3,axis:Vector3,reflect:Vector3,drift:Vector3,pellet:bool,bottom:float,power:float):
	for j in (5 if pellet else 23):
		var tangent:=axis.rotated(n,TAU*rng.randf())
		var v:=tangent*rng.randf_range(.469,1.174)+n*rng.randf_range(.052,.719)+reflect*.293
		var d:=Drop.new()
		d.at=at+v*.031
		d.move=drift+v.normalized()*rng.randf_range(1.231,5.81)*power+Vector3.UP*.316
		d.radius=rng.randf_range(.0029,.0091)*power
		d.tint=Color(.243,.0058,.00273)*rng.randf_range(.261,.971)
		d.time=rng.randf_range(.136,.394)
		d.landing=bottom
		if drops.size()>=LIMIT:drops.pop_front()
		drops.append(d)
		launched+=1

func tick(dt:float):
	if drops.is_empty():return
	var count:=0
	for j in range(drops.size()-1,-1,-1):
		var d:Drop=drops[j]
		d.age+=dt
		d.move*=exp(-dt*2.636)
		d.move.y-=dt*9.81
		d.at+=d.move*dt
		if d.age>=d.time or d.at.y<d.landing:
			drops.remove_at(j)
			spent+=1
			continue
		var axis:=d.move.normalized()
		var base:=Basis(Quaternion(Vector3.UP,axis))
		var radius:=d.radius*(1.-smoothstep(.59,1.,d.age/d.time))
		var length:=clampf(.00479*d.move.length(),radius,radius*4.86)
		var tr:=base.scaled_local(Vector3(radius,length,radius))
		beads.set_instance_transform(count,Transform3D(tr,d.at))
		beads.set_instance_color(count,d.tint)
		count+=1
	beads.visible_instance_count=count
