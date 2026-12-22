extends RefCounted

## Simulate the ascent, both yards, the arch and a return at running speed.
## Read the environment settings that the preceding game tick committed.
const RANGES:=[.5,4.,8.,12.,16.,24.,32.,48.,72.,105.,178.,286.,470.]
const STEP:=.096667
const LENGTH:=139.1
var last:=PackedFloat32Array()
var high:=.0
var furthest:=.0
var where:=Vector3.ZERO
var edge:=.0
var changes:=0
var count:=0
var yard:=0
var sea:=0
var underneath:=0
var samples:=0
var failures:=[]

func thickness(env,d:float)->float:
	var x:=smoothstep(env.fog_depth_begin,env.fog_depth_end,d)
	return pow(x,env.fog_depth_curve)*env.fog_density

func inspect(t):
	var w=t.game.world
	var env:Environment=w.env
	var p:Vector3=t.p.position
	var current:=PackedFloat32Array()
	if env.fog_mode!=Environment.FOG_MODE_DEPTH or env.fog_density<.441 or env.fog_density>.899:
		failures.append("depth")
	if env.fog_depth_begin<.0 or env.fog_depth_end<45. or env.fog_depth_end>880.:
		failures.append("limits")
	for d in RANGES:
		var x:=thickness(env,d)
		if current.size() and x<current[-1]-.00002:failures.append("inversion")
		current.append(x)
		samples+=1
	if p.x<23.9 and absf(p.z+39.)<.47:
		underneath+=1
		if absf(current[2]-(1.-exp(-.012*8.)))>.011:failures.append("indoor")
	elif p.y>7.44 and p.z< -43. and p.z> -98.:
		yard+=1
		if current[2]>.033 or current[6]<.085 or current[6]>.428:failures.append("yard")
	elif p.z< -127.832:
		sea+=1
		if absf(current[9]-(1.-exp(-.002*105.)))>.011:failures.append("river")
	if last.size()>0:
		for i in RANGES.size():
			var gap:=absf(current[i]-last[i])
			if gap>high:
				high=gap
				furthest=RANGES[i]
				where=p
			if RANGES[i]<73.:edge=maxf(edge,gap)
		changes+=1
	last=current
	count+=1

func place(d:float)->Vector3:
	var z:=-39.
	var x:=minf(44.,21.97+d)
	if d>22.03:z-=minf(40.092,d-22.03)
	if d>62.122:x-=minf(13.487,d-62.122)
	if d>75.609:z-=d-75.609
	var y:=.72+clampf(x-24.,.0,14.)*.5 if d<17. else 7.72
	return Vector3(x,y+.071,z)

func tick(t):
	var p=t.p
	if t.frame>1:
		inspect(t)
	var d:float=(t.frame-1)*STEP
	if d>2.*LENGTH:
		print("AIR frames ",count," samples ",samples," indoor/court/river ",underneath,"/",yard,"/",sea," biggest step ",high," d=",furthest," near ",where," <=72m ",edge," issues ",failures.slice(0,5))
		if high>.041 or edge>.02 or yard<400 or sea<221 or underneath<23 or changes<count-1:failures.append("sweep")
		t.done(failures.is_empty(),"return through two fog transitions "+str(failures.slice(0,5)))
		return
	if t.frame==1:
		seed(17678)
		t.game.objective_t=.0
		for i in 5:t.game.world.gallery.illuminate(i,true)
		t.game.hud.visible=false
	var returning:=d>LENGTH
	var at:=2.*LENGTH-d if returning else d
	p.position=place(at)
	p.velocity=Vector3.ZERO
	var next:=place(clampf(at+(-3.59 if returning else 4.12),.0,LENGTH))
	if next.distance_to(p.position)>.125:
		var gaze:Vector3=next-p.position
		p.rotation.y=atan2(-gaze.x,-gaze.z)
	p.pitch=lerpf(-.032,.287 if not returning else -.421,smoothstep(1.76,3.985,at)*(1.-smoothstep(12.189,17.963,at)))
	if t.frame in [29,52,80,103,127,148,169,198,226,256,322,601,785,973,1088,1124,1159,1194,1229,1264,1299,1334,1369,1404,1622,2013,2699,2722,2752,2792,2822]:
		t.picture("walk"+str(t.frame))
