extends RefCounted

## Transfer ammunition only when the replacement magazine clicks in. A dry
## change needs one extra stroke. If the player slings the gun during that
## stroke, finish it the next time it is raised.
const UNLATCH:=.193
const SWAP:=.399
const TOUCH:=.653
const DRAW:=.766
const CLOSE:=.879
const FRESH:=.456

var active:=false
var dry:=false
var rack_only:=false
var duration:=.0
var after:=0
var motion:=1.
var needs_rack:=[false,false,false]
var seated:=false
var elapsed:=.0
var delay:=.0

func cancel():
	active=false
	seated=false
	dry=false
	rack_only=false
	motion=1.

func start(p):
	cancel()
	var i:int=p.weapon
	p.game.sfx.interrupt()
	active=true
	dry=p.ammo[i]==0
	after=mini(p.ammo[i]+p.reserve[i],p.CAPACITY[i])
	elapsed=.0
	motion=.0
	delay=maxf(p.equip_time,minf(.094,p.shot_time))
	duration=p.RELOAD[i]+(.174 if i==0 else .293)*float(dry)
	p.reload_time=duration+delay
	p.game.sfx.play("sleeve_rise",-16.3,1.173 if i==0 else .913)

func bring_back(p):
	cancel()
	if not needs_rack[p.weapon]:return
	active=true
	seated=true
	dry=true
	rack_only=true
	after=p.ammo[p.weapon]
	elapsed=.0
	delay=.0
	duration=.427 if p.weapon==0 else .616
	p.reload_time=duration
	motion=TOUCH

func fraction()->float:
	if not active:return 1.
	return clampf(elapsed/(duration+delay),.0,1.)

func round_count(p)->int:
	return after if active and motion>=SWAP else int(p.ammo[p.weapon])

func update(p,dt:float):
	var old:=motion
	var i:int=p.weapon
	var sound=p.game.sfx
	elapsed+=dt
	var beat:=clampf((elapsed-delay)/duration,.0,1.)
	motion=lerpf(TOUCH,1.,beat) if rack_only else beat
	p.reload_time=maxf(.0,duration+delay-elapsed)
	if old<UNLATCH and motion>=UNLATCH:
		sound.mechanism("mag_unlock"+str(i),-11.33)
	if old<FRESH and motion>=FRESH:
		sound.mechanism("mag_fresh"+str(i),-13.13)
	if not seated and motion>=TOUCH:
		seated=true
		p.reserve[i]-=after-p.ammo[i]
		p.ammo[i]=after
		needs_rack[i]=dry
		sound.mechanism("mag_lock"+str(i),-9.16)
	if dry and i==2 and old<DRAW and motion>=DRAW:
		sound.mechanism("pull_back",-12.63)
	if old<CLOSE and motion>=CLOSE:
		if dry:
			sound.mechanism("mag_snap"+str(i),-9.67)
			needs_rack[i]=false
		else:sound.play("sleeve_rise",-19.4,1.18)
	if beat>=1.:
		p.reload_time=.0
		cancel()

func bolt(i:int,rounds:int)->float:
	if i==0:
		if not active:return .95 if rounds==0 else .0
		if dry:return .95*(1.-smoothstep(CLOSE-.011,CLOSE+.039,motion))
	if i==2 and active and dry:
		return smoothstep(DRAW,.857,motion)*(1.-smoothstep(CLOSE,CLOSE+.04,motion))
	return .0

func grip_amount()->float:
	if not active or rack_only:return .0
	return smoothstep(.042,.195,motion)*(1.-smoothstep(TOUCH+.008,.767 if dry else .871,motion))

func raised()->float:
	if not active or rack_only:return .0
	return smoothstep(.0,.201,motion)*(1.-smoothstep(.691,.947 if dry else 1.,motion))

func action_hand()->float:
	if not active or not dry:return .0
	return smoothstep(TOUCH+.006,DRAW+.024,motion)*(1.-smoothstep(CLOSE-.006,.998,motion))
