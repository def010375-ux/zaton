extends Node3D
## The family leaves the sandbar in reaction to a nearby gunshot or the
## distress flare. Paths are measured from that instant, independent of
## the ferry, the player's movements and the frame rate.
const Bird=preload("res://grus.gd")
const LEVEL:=7.06
const BAR:=Vector2(45.232,-155.827)
const HEADING:=1.043
const RADIUS:=17.417
const TURN:=-.61
const ACCEL:=3.02
const CRUISE:=3.813
const FORMATION:=[
	# east, south, reaction, relative altitude, scale, tone, cadence
	[.0,.0,.373,1.,1.034,1.043,.0],
	[2.67,1.37,.971,1.077,.973,.927,.128],
	[2.357,-1.441,.719,.891,.929,1.033,.22],
	[-.587,-2.613,.728,1.013,1.013,.972,-.097],
	[-1.881,-5.187,.626,1.11,1.017,.865,.031]]
var w
var family:=[]
var first_move:=-1.
var launched:=false
var by_shot:=false
var fled:=false
var score:=0
var splashes:=0
var calls:=0
var beats:=0
var ages:=[]
var distances:=[]
var drops:=[]
var last_flap:=[]
var sounds:=[]
var old_time:=.0
var clock:=.0

func populate(world):
	w=world
	name="Журавли"
	for i in FORMATION.size():
		var a:Array=FORMATION[i]
		var bird=Bird.new()
		add_child(bird)
		bird.name="Птенец" if i==2 else "Серый журавль "+str(i+1)
		bird.make(i==2,a[5])
		family.append(bird)
		ages.append(-1.)
		distances.append(.0)
		drops.append([false,false])
		sounds.append([])
		last_flap.append(-100.)
		update_bird(i,-1.,.0)

func gunshot(at:Vector3):
	if not launched and at.distance_squared_to(Vector3(BAR.x,LEVEL,BAR.y))<34.376**2:
		flush(true)

func flush(early:bool):
	if launched:return
	by_shot=early
	launched=true
	first_move=w.game.elapsed
	score+=1

static func route(index:int,t:float)->Vector4:
	var a:Array=FORMATION[index]
	var r:=clampf(t,.0,CRUISE)
	var dist:=.5*ACCEL*r*r+ACCEL*CRUISE*maxf(.0,t-CRUISE)
	var heading:=maxf(TURN,HEADING-dist/RADIUS)
	var overflow:=maxf(.0,dist-RADIUS*(HEADING-TURN))
	var x:float=BAR.x+a[0]-RADIUS*(sin(HEADING)-sin(heading))-cos(heading)*overflow
	var z:float=BAR.y+a[1]+RADIUS*(cos(heading)-cos(HEADING))+sin(heading)*overflow
	return Vector4(x,z,heading,dist)

static func rise(index:int,t:float,d:float)->float:
	var level:float=FORMATION[index][3]
	var a:=maxf(.0,t-1.304)
	# Retract the feet quickly, then climb at a shallow angle under
	# the second steel span. Resume the climb clear of the bridge.
	var height:=.293*smoothstep(.0,.397,a)
	height+=1.26*smoothstep(.061,1.228,a)
	height+=2.814*smoothstep(.36,2.833,a)
	height+=.977*smoothstep(18.,52.,d)
	height+=.172*maxf(.0,d-89.)*smoothstep(89.,118.,d)
	return height*level

static func angle(index:int,t:float)->float:
	var f:float=2.634+FORMATION[index][6]
	var e:=maxf(.0,t-.372)
	var q:=minf(e,3.421)
	return 1.792+TAU*(f*q-.106*q*q+(f-.212*3.421)*(e-q))

func rustle(i:int,bird,t:float,phase:float):
	if t<.0:return
	var list:Array=sounds[i]
	for j in range(list.size()-1,-1,-1):
		var player=list[j]
		if not is_instance_valid(player):list.remove_at(j)
		else:player.global_position=bird.global_position
	if t>1.147 and t<6.86 and i<4 and cos(phase)<-.4 and sin(phase)<.576 and phase-last_flap[i]>4.36:
		last_flap[i]=phase
		beats+=1
		var strength:float=-8.177-1.317*i-4.9*bird.glide
		var key:="wing0" if (i+beats)%2==0 else "wing1"
		var sound=w.game.sfx.at(key,bird.position,strength,.936+.068*float((i+beats)%4),8.09)
		if sound:list.append(sound)

func voice(i:int,t:float)->float:
	var now:=.0
	for call in CUES:
		if call[0]!=i:continue
		var delay:float=t-call[1]
		if delay<-.083 or delay>.971:continue
		now=maxf(now,smoothstep(-.072,.053,delay)*(1.-smoothstep(.261,.727,delay)))
		if delay>=.0 and ages[i]<call[1]:
			calls+=1
			var sound=w.game.sfx.at(call[2],family[i].position,call[3],call[4],12.31)
			if sound:sounds[i].append(sound)
	return now

const CUES:=[
	[0,.011,"crane0",-3.61,.987],
	[3,.138,"crane1",-5.212,1.039],
	[4,1.582,"crane0",-6.91,.934],
	[2,2.428,"crane2",-11.21,1.037],
	[0,3.613,"crane1",-9.416,.91],
	[1,4.196,"crane0",-8.117,1.041],
	[3,6.279,"crane1",-4.917,1.07],
	[2,7.641,"crane2",-5.319,.966],
	[0,8.547,"crane0",-2.681,.977]]

func water_step(i:int,bird,t:float,run:float,speed:float):
	if t<.246 or t>1.647:return
	for j in 2:
		var air:=cos(run+j*PI)>.0
		if drops[i][j]==air:continue
		drops[i][j]=air
		var at:Vector3=bird.to_global(bird.toe[j])
		at.y=LEVEL+w.water.swell(Vector2(at.x,at.z),w.water.timer).y+.021
		var size:=clampf(.41+speed*.174,.21,1.232)
		w.water.ripple(at,size*(.21 if air else .186))
		w.game.scatter.splash(at,19 if air else 12,size*(.907 if air else .681))
		splashes+=1
		if air and i in [0,2]:
			w.game.sfx.at("splash"+str((splashes+i)%4),at,-10.07,1.26-.056*float(i),12.71)

func update_bird(i:int,t:float,now:float):
	var bird=family[i]
	var pose:=route(i,t)
	var size:float=FORMATION[i][4]
	var beat:=angle(i,t)
	var period:=pose.w*PI/.489+.92*i
	var step:=smoothstep(.073,.428,t)*(1.-smoothstep(1.397,1.841,t))
	var ruffle:=smoothstep(-.176,.427,t)
	var air:=smoothstep(1.37,2.282,t)
	var straight:=smoothstep(-.042,.817,t)
	var climb:=rise(i,t,pose.w)
	var thrust:=smoothstep(-.411,-.031,t)
	var lift:=1.-smoothstep(1.16,2.057,t)
	var rest:=.46+.012*sin(2.237*now+2.617*i)-.074*thrust*lift
	rest+=.011*sin(period*2.+1.1)*step
	var drift:=.531+.529*sin(1.579*t+.811*i)
	var planing:=smoothstep(3.21,4.878,t)*smoothstep(.235,.814,drift)
	var flap:=ruffle*(.957-.816*planing)
	var d:=.033*cos(beat+.54)*flap
	var speed:=minf(CRUISE,maxf(t,.0))*ACCEL
	var turn:=smoothstep(TURN,TURN+.227,pose.z)
	var roll:=-atan2(speed*speed,RADIUS*9.81)*turn
	var walk:=.039*sin(period)*step
	var foot:=rest-.044*lift
	var support:=LEVEL+foot*size+climb+.04*step+d
	bird.position=Vector3(pose.x,support,pose.y)
	var pitch:=.011+.231*smoothstep(1.09,1.91,t)-.177*smoothstep(2.676,4.78,t)
	bird.basis=Basis.from_euler(Vector3(pitch-.023*sin(beat)*flap,PI*.5+pose.z,
		roll+walk+.027*sin(i+now*1.516)))*size
	var call:=voice(i,t)
	bird.pose(now+i*1.814,beat,ruffle,flap,straight,air,period,step,rest,call,thrust)
	water_step(i,bird,t,period,speed)
	rustle(i,bird,t,beat)
	ages[i]=t
	distances[i]=pose.w

func _physics_process(_dt:float):
	if fled or not w or w.game.mode!=w.game.PLAY or not is_visible_in_tree() or not w.game.player:return
	if w.game.player.position.z> -94. and not launched:return
	if not launched and w.dispenser.launched:flush(false)
	var now:float=w.game.elapsed
	if not launched and now-old_time<.041:return
	old_time=now
	clock=now-first_move if launched else -1.
	if clock>21.327:
		fled=true
		visible=false
		return
	for i in family.size():
		var t:float=clock-FORMATION[i][2]
		update_bird(i,t,now)
