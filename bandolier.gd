extends RefCounted

## Each beat transfers exactly one shell. A weapon change leaves any shells
## already seated in the tube. Pressing fire winds down the movement and
## delivers one shot once the hand is back, even if the click was brief.
const LIFT:=.294
const BEAT:=.456
const PICKUP:=.068
const SEAT:=.671
const LOWER:=.313
const CHAMBER:=.512
const ABORT:=.209

var active:=false
var closing:=false
var requested:=false
var dry:=false
var began:=false
var pumped:=false
var needs_prime:=false
var picks:=0
var fed:=0
var maximum:=0
var delay:=.0
var total:=.0
var elapsed:=.0
var hand:=.0
var phase:=.0
var loads:=.0
var return_time:=.0
var release:=.0
var drive:=.0
var slide:=.0

func cancel():
	active=false
	closing=false
	requested=false
	hand=.0
	release=.0
	slide=.0
	phase=.0
	loads=.0
	drive=.0

func start(p):
	cancel()
	# Finish the original pump motion before taking the hand off the wood.
	delay=maxf(.0,maxf(p.shot_time-.168,p.equip_time))
	maximum=mini(p.CAPACITY[1]-p.ammo[1],p.reserve[1])
	if maximum<=0:return
	p.game.sfx.interrupt()
	active=true
	dry=p.ammo[1]==0
	began=false
	pumped=false
	fed=0
	picks=0
	elapsed=.0
	total=delay+LIFT+maximum*BEAT+(CHAMBER if dry else LOWER)
	p.reload_time=total

# If a weapon change interrupted a dry load, the first cartridge remains
# inside the tube. Work the action on the way back up to the shoulder.
func bring_back(p):
	if not needs_prime or p.ammo[1]<=0:return
	cancel()
	active=true
	dry=true
	began=false
	pumped=false
	picks=0
	fed=0
	maximum=0
	elapsed=.0
	closing_time(p)

func closing_time(p):
	if closing:return
	closing=true
	return_time=CHAMBER if dry else (ABORT if requested else LOWER)
	if requested and p.shot_time>return_time:
		return_time=p.shot_time
	return_time=maxf(return_time,p.equip_time)
	p.reload_time=return_time
	total=elapsed+return_time
	if began:
		p.game.sfx.play("sleeve_rise",-17.2,1.22 if requested else .946)

func closing_pose(p):
	release=clampf(1.-p.reload_time/maxf(return_time,.001),.0,1.)
	if dry:
		slide=smoothstep(.316,.61,release)*(1.-smoothstep(.691,.968,release))
		if release>.948:needs_prime=false
		if release>.367 and not pumped:
			pumped=true
			p.game.sfx.play("pump",-9.8,1.096)

func advance(p,dt:float)->bool:
	if p.press:requested=true
	elapsed+=dt
	p.reload_time=maxf(.0,p.reload_time-dt)
	if requested and p.ammo[1]>0 and not closing:
		closing_time(p)
	if not closing:
		var t:=elapsed-delay
		if t>=.0 and not began:
			began=true
			p.game.sfx.play("sleeve_rise",-13.1,.964)
		hand=smoothstep(.0,LIFT,t)
		drive=smoothstep(.0,LIFT*.91,t)
		loads=clampf((t-LIFT)/BEAT,.0,float(maximum))
		phase=clampf(loads-floorf(loads),.0,1.)
		if loads>=maximum:phase=1.
		if picks<maximum and loads>=picks+PICKUP:
			p.game.sfx.play("shell_lift"+str(picks%3),-15.273,1.+.013*(picks%3))
			picks+=1
		if fed<maximum and loads>=fed+SEAT:
			if p.reserve[1]>0 and p.ammo[1]<p.CAPACITY[1]:
				if dry:needs_prime=true
				p.ammo[1]+=1
				p.reserve[1]-=1
				p.game.sfx.play("shell_seat"+str(fed%3),-10.63,.98+.016*(fed%3))
				fed+=1
			else:
				closing_time(p)
		if loads>=maximum or (requested and p.ammo[1]>0):
			closing_time(p)
	if closing:
		closing_pose(p)
		if p.reload_time<=.0:
			var now:bool=requested and p.ammo[1]>0 and p.shot_time<=.0 and p.equip_time<=.0 and not p.game.busy
			cancel()
			return now
	return false

func portion()->float:
	if not active:return 1.
	return clampf(elapsed/maxf(.001,total),.0,1.)

func lifted()->float:
	if not active:return .0
	return drive*(1.-smoothstep(.09 if not dry else .442,1.,release))

func carrying()->bool:
	return active and picks>fed and (not closing or release<.413)
