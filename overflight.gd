extends RefCounted

## On the outward leg, five cranes cross the bow and bank together through
## the navigable gap. Offset tracks share the same centre of turn.
const BEFORE:=.843
const AFTER:=1.197
const ARC:=32.645
const PIVOT:=Vector2(22.128,-185.183)
const VELOCITY:=10.872
const T0:=6.693
const DELAY:=[.0,.326,.385,.792,.831]
const SPREAD:=[.0,-2.631,2.371,-5.411,4.729]
const HEIGHT:=[.0,.491,-.248,-.151,.876]
const OFFSETS:=[.0,2.341,.723,1.763,4.437]
const EDGES:=[2.141,16.297]
var voices:=[]
var living:=false
var departed:=false
var calls:=0
var count:=0
var last:=-1.
var previous:=[]

static func pass_frame(i:int,t:float)->Vector4:
	var s:float=(t-T0-DELAY[i])*VELOCITY
	var sweep:float=ARC*(AFTER-BEFORE)
	var arc:=clampf(s,.0,sweep)
	var angle:=BEFORE+arc/ARC
	var delta:=Vector2(sin(angle)-sin(BEFORE),cos(angle)-cos(BEFORE))*ARC
	var direction:=Vector2(cos(angle),-sin(angle))
	delta+=(s-arc)*direction
	var side:=Vector2(sin(angle),cos(angle))
	var stretch:float=SPREAD[i]*(1.+.037*cos(t*.793+OFFSETS[i]))
	if i==3:stretch+=3.738*(1.-smoothstep(.97,16.284,s))
	if i==1:stretch+=.846*(1.-smoothstep(.971,16.284,s))
	var place:=PIVOT+delta+side*stretch
	var y:float=12.221+.261*sin(.77*t+OFFSETS[i])+.834*smoothstep(-34.,3.,s)
	y+=.124*maxf(s,.0)+.127*maxf(s-19.,.0)+HEIGHT[i]
	return Vector4(place.x,y,place.y,angle)

# Flight calls come from individual birds. Carry the sound source
# along with the beak throughout each wing stroke and call.
const CUES:=[
	[3,5.627,"crane1",-9.77,.953],
	[0,6.273,"crane0",-10.336,1.083],
	[2,7.621,"crane2",-12.824,.986],
	[4,8.278,"crane1",-9.558,1.069],
	[1,10.231,"crane0",-8.643,.917],
	[0,11.132,"crane1",-6.727,.934]]
var flaps:=[]
var strokes:=0

func flow(w,bird,i:int,t:float,beat:float,force:float)->float:
	var cry:=.0
	for cue in CUES:
		if i!=cue[0]:continue
		var lag:float=t-cue[1]
		if lag<-.1 or lag>.93:continue
		cry=maxf(cry,smoothstep(-.072,.061,lag)*(1.-smoothstep(.261,.727,lag)))
		if previous[i]<cue[1] and lag>=.0:
			var sound=w.game.sfx.at(cue[2],bird.global_position,cue[3],cue[4],12.31)
			if sound:
				voices[i].append(sound)
				sound.max_distance=118.
				sound.attenuation_filter_cutoff_hz=4933.
				sound.attenuation_filter_db=-11.2
			calls+=1
	if t>5.91 and t<8.931 and i in [0,2,4] and cos(beat)<-.4 and sin(beat)<.576 and beat-flaps[i]>4.36:
		flaps[i]=beat
		var key:="wing0" if (i+strokes)%2==0 else "wing1"
		strokes+=1
		var stroke=w.game.sfx.at(key,bird.global_position,-15.217+4.39*force,.964+.049*(strokes%3),8.06)
		if stroke:voices[i].append(stroke)
	for k in range(voices[i].size()-1,-1,-1):
		var player=voices[i][k]
		if not is_instance_valid(player):voices[i].remove_at(k)
		else:player.global_position=bird.global_position
	return cry


func start(w):
	var family=w.migration
	living=true
	family.fled=true
	family.visible=false
	for i in family.family.size():
		var bird=family.family[i]
		bird.visible=false
		voices.append([])
		previous.append(-1.0)
		flaps.append(-10.)

func animate(w,i:int,t:float):
	var group=w.migration
	var bird=group.family[i]
	var pose:=pass_frame(i,t)
	var size:float=group.FORMATION[i][4]
	var beat:float=group.angle(i,t+3.161)+OFFSETS[i]
	var x:=t-T0-float(DELAY[i])
	var window:=smoothstep(-.659,.219,x)*(1.-smoothstep(.87,1.54,x))
	var slope:=.012+.124*smoothstep(-.473,.427,x)+.127*smoothstep(1.541,2.328,x)
	var corner:float=atan(VELOCITY*VELOCITY/(9.81*(ARC+SPREAD[i])))*window
	var stride:=.5+.5*cos(t*1.72+OFFSETS[i])
	var beat_gain:=clampf(1.-.847*smoothstep(.183,.791,stride)*(.416+.58*window),.11,.96)
	var lift:=.039*cos(beat+.527)*beat_gain
	var target:=Vector3(pose.x,pose.y+lift,pose.z)
	bird.position=target
	bird.basis=Basis.from_euler(Vector3(slope-.026*sin(beat)*beat_gain,pose.w-PI*.5,
		corner+.041*cos(.82*t+OFFSETS[i])))*size
	var chirp:=flow(w,bird,i,t,beat,beat_gain)
	bird.pose(t+i*1.714,beat,1.,beat_gain,1.,1.,.0,.0,.464,chirp,1.)
	bird.visible=true
	bird.feathers.transparency=smoothstep(13.167+DELAY[i],16.2,t)
	previous[i]=t
	count+=1

func tick(w,t:float):
	if departed or t<EDGES[0]:return
	if not living:start(w)
	var group=w.migration
	if t>=EDGES[1]:
		departed=true
		group.visible=false
		return
	for i in group.family.size():animate(w,i,t)
	group.visible=true
	last=t
