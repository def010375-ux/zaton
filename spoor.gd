extends Node3D
## Moisture carried across dry ground fades over several footsteps. Each
## event uses the landing of the corresponding pad, including hind paws.
const INK:=[preload("res://materials/silt/mud0.png"),preload("res://materials/silt/mud1.png")]
const NORMAL:=[preload("res://materials/silt/groove0.png"),preload("res://materials/silt/groove1.png")]
const GLOSS:=[preload("res://materials/silt/damp0.png"),preload("res://materials/silt/damp1.png")]
const LIMIT:=28
const LAST:=10.7
var rng:=RandomNumberGenerator.new()
var game
var crowns=preload("res://whitewater.gd").new()
var entries:=[]
var index:=[0,0]
var sounds:=[0,0]
var steel:=0
var foam:=0
var drops:=0
var total:=[0,0]
var active:=0
var lasting:=.0
var recent:Decal
var last_pad:=Vector3.ZERO

class Mark:
	var stamp:=Decal.new()
	var age:=20.
	var wet:=.0
	var alpha:=.0
	func _init(kind:int):
		stamp.texture_albedo=INK[kind]
		stamp.texture_normal=NORMAL[kind]
		stamp.texture_orm=GLOSS[kind]
		stamp.cull_mask=2
		stamp.upper_fade=.36
		stamp.lower_fade=.32
		stamp.normal_fade=.68
		stamp.distance_fade_enabled=true
		stamp.distance_fade_begin=12.
		stamp.distance_fade_length=7.
		stamp.visible=false

func _ready():
	game=get_parent()
	crowns.prepare(self)
	rng.seed=3412154
	for k in 2:
		for j in LIMIT:
			var token:=Mark.new(k)
			entries.append(token)
			add_child(token.stamp)

func tick(dt:float):
	crowns.tick(dt)
	if lasting<=.0:return
	lasting-=dt
	active=0
	for token in entries:
		if not token.stamp.visible:continue
		token.age+=dt
		if token.age>=LAST:
			token.stamp.visible=false
			continue
		var opacity:float=1.-smoothstep(3.017,LAST,token.age)
		var fresh:float=token.wet*(1.-smoothstep(.0,4.587,token.age))
		var fade:=lerpf(.991,.47,fresh)
		token.stamp.modulate=Color(fade,fade,fade,token.alpha*opacity)
		active+=1

func impress(k:int,front:bool,pose:Transform3D,wet:float):
	var token:Mark=entries[k*LIMIT+index[k]]
	index[k]=(index[k]+1)%LIMIT
	token.age=.0
	token.wet=clampf(wet,.0,1.)
	token.alpha=lerpf(.741,.998,token.wet)*rng.randf_range(.918,1.)
	var mark:Decal=token.stamp
	var size:=Vector3(.831,.177,.79) if k==0 else Vector3(.481,.123,.434)
	if k==0 and not front:size*=Vector3(.656,1.,.823)
	mark.size=size*Vector3(rng.randf_range(.944,1.032),1.,rng.randf_range(.953,1.044))
	mark.global_transform=pose
	mark.visible=true
	total[k]+=1
	recent=mark
	lasting=LAST

func spray(c,at:Vector3,strength:float):
	var fan=game.scatter
	var forward:Vector3=-c.basis.z
	var count:=roundi((22 if c.kind==0 else 14)*strength)
	var speed:=1.219 if c.kind==0 else 1.047
	var spread:=.197 if c.kind==0 else .116
	game.world.water.ripple(at,(.433 if c.kind==0 else .257)*strength)
	for n in count:
		var side:=forward.rotated(Vector3.UP,rng.randf_range(-2.852,2.852))
		var v:=side*rng.randf_range(.34,2.03)+Vector3.UP*rng.randf_range(.685,2.795)
		v=v*speed*strength+forward*rng.randf_range(.32,1.)*strength
		var loc:=at+side*spread*rng.randf_range(.364,1.129)
		fan.spawn(fan.WATER,loc,v,rng.randf_range(.157,.531),at.y-.012,rng.randf_range(.44,.894))
	drops+=count

func contact(c,i:int):
	var k:int=c.kind
	var heavy:=k==0
	var front:=i<2
	var paw=c.rig.footing.paws[i]
	var pose:Transform3D=paw.anchor
	var at:=pose.origin
	var w=game.world
	var distance:float=game.player.position.distance_squared_to(at)
	var sfx=game.sfx
	var in_gallery:=at.y<1.26 and at.x<21.32 and at.x>15.1 and at.z< -13.27 and at.z> -43.68
	var metal:=in_gallery and absf(at.x-18.)<(.932 if heavy else .869)
	var flooded:=in_gallery and absf(at.x-18.)>(.621 if heavy else .789)
	var pool:bool=w.street.pool(at)
	var wet:bool=pool or flooded
	var grass:bool=not wet and w.sward.bristles(at)>.179
	var street:bool=at.y>7.268 and at.y<7.944 and not c.rig.footing.stairs and at.z< -34.
	var pressure:float=clampf(.698+c.rig.footing.speed*.063,.661,1.19)*((1. if heavy else .909) if front else (.476 if heavy else .693))
	if c.rig.footing.stopping>=.0:
		pressure=maxf(pressure,c.rig.footing.landing_force*(1.106 if front else .564))
	var volume:float=(-7.26 if c.state==c.STAGED else -8.13) if heavy else -10.97
	var pitch:=rng.randf_range(.862,1.093) if front else rng.randf_range(.963,1.272)
	if not front:volume-=7.34 if heavy else 4.6
	if grass:volume-=2.2
	var id:int=posmod(c.track_index+2*i+paw.landings/3,4)
	c.track_index+=1
	last_pad=at
	sounds[k]+=1
	sfx.at(("padrum" if heavy else "patter")+str(id),at,volume,pitch,13.4 if heavy else 9.)
	if metal and (front or heavy):
		steel+=1
		sfx.at("deckhit"+str((id+1)%4),at,volume-(7.34 if heavy else 12.06),pitch*(.91 if heavy else 1.227),10.75)
	if wet:
		paw.wet=1.
		foam+=1
		if front or not metal:
			sfx.at("froth"+str(rng.randi_range(0,3)),at,volume-5.327,pitch*(.869 if heavy else 1.144),7.51)
		if distance<25.*25.:
			if pool:
				w.street.wade(at,c.rig.footing.drive,pressure*(1.231 if heavy else .894))
			else:
				var water:=Vector3(at.x,.776,at.z)
				spray(c,water,pressure)
				crowns.paw(c,water,front,pressure)
	elif grass:
		w.sward.brush_beast(at,k)
	elif street and distance<24.*24.:
		var damp:float=clampf(.34+paw.wet*.713+w.street.marsh(at)*.344,.0,1.)
		impress(k,front,pose,damp)
	paw.wet*=.78
