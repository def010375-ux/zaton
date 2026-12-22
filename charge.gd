extends RefCounted

## Distance travelled is the common clock for the pressure strips under
## the grating and the moving silhouette. A gunshot makes it break into a
## full run. The relay and the hand on the lever keep their own time.
const START:=1.026
const STEP:=.846
const END:=4.63
var clock:=0.
var previous:=0.
var loud:=-1.
var alarm:=.0
var speed:=1.
var side:=1.
var report:=0
var shot_at:=-1.
var arrive:=-1.
var spread:=.0
var speed_max:=.0
var delay:=.0
var passed:=[]

func hear(game):
	if game.stage!=game.POWER or clock>4.106:return
	if game.first and game.first.state==game.first.DEAD:return
	report+=1
	if loud<.0:
		shot_at=game.stage_t
		loud=maxf(1.154,shot_at)
		side=-1. if game.player.position.x>=18. else 1.

func advance(game,dt:float):
	var now:float=game.stage_t
	previous=clock
	if loud>=.0 and now>loud:
		alarm=smoothstep(.047,.426,now-loud)
		# Preserve a readable gap even after several simultaneous pellets.
		speed=1.+(.52+.129*smoothstep(1.,6.,float(report)))*alarm
	if game.world.gallery.pressure.clock>=.0:
		var ratio:float=game.world.gallery.pressure.speed()
		delay+=dt*(1.-ratio)
		speed*=ratio
	clock+=dt*speed
	if loud<.0:clock=now-delay

func move(game,dt:float):
	var beast=game.first
	if not beast or beast.state==beast.DEAD:return
	var f:=clampf((clock-START)/STEP,.0,4.)
	var beat:=f-floorf(f)
	var move_t:=floorf(f)+lerpf(beat,smoothstep(.0,1.,beat),.238)
	if f<.214:move_t*=smoothstep(.0,.214,f)
	var before:Vector3=beast.position
	var conceal:=1.-smoothstep(3.296,4.027,f)
	var triggered:=alarm*conceal
	var bow:=sin(PI*clampf((f-.057)*.279,.0,1.))
	var lunge:=maxf(.0,game.stage_t-loud-delay)
	var alert:=sin(5.42*lunge-.45)*side
	var path:=triggered*alert*.456+bow*.119*sin(f*3.423)
	spread=maxf(spread,absf(path))
	beast.position.x=18.+path
	beast.position.z=game.world.LAMP_Z[0]+4.68*move_t
	beast.pace=beast.position.distance_to(before)/dt
	speed_max=maxf(speed_max,beast.pace)
	beast.rush=triggered
	beast.dip=triggered*alert
	if f>3.998 and arrive<0.:arrive=game.stage_t

func light(game):
	var w=game.world
	if w.lit_count<5 and clock>.82+w.lit_count*.89:
		var begin_step:=Time.get_ticks_usec()
		w.power_step(w.lit_count)
		passed.append(snappedf(game.stage_t,.0001))
		if game.qa and game.qa.profiler:
			print("PREPARE lamp ",w.lit_count," step ",game.qa.frame," t=",snappedf(game.elapsed,.001)," dt=",snappedf((Time.get_ticks_usec()-begin_step)*.001,.001))

func tick(game,dt:float):
	advance(game,dt)
	var first=game.first
	if first==null:return
	light(game)
	move(game,dt)
	if clock<=END:return
	first.rush=.0
	first.dip=.0
	game.set_stage(game.ASSAULT)
	game.world.latch.set_deferred("disabled",true)
	game.world.gallery.set_barrier(1.)
	if first.state!=first.DEAD:first.state=first.CHASE
