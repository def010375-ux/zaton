extends RefCounted
## Sweep through different starting phases, both with and without a
## gunshot. Run the actual charge path and solve the rig at the physics
## rate, including the first stride after the pause under the last light.
const N:=24
const DT:=1./60.
var creature
var pads:=[Vector3.ZERO,Vector3.ZERO]
var grounded:=[false,false]
var drift:=.0
var slide:=.0
var worst:=.0
var shift:=.0
var contact:=0
var release:=0
var launched:=0
var count:=0
var high:=.0
var faults:=[]
var verbose:=false

func sample(run:int,step:int,launch:int):
	var rig=creature.rig
	var root=rig.footing
	var dt:=step-launch
	for j in 2:
		var paw=root.paws[j]
		var key:String=rig.JOINTS[j][2]
		var loc:Vector3=rig.to_global(rig.warped(key,rig.bind_points[key]+paw.offset))
		var delta:float=loc.distance_to(pads[j])
		if launch<0:
			if paw.entered:contact+=1
			if paw.planted and grounded[j]:drift=maxf(drift,delta)
			if paw.planted:
				high=maxf(high,absf(loc.y-paw.anchor.origin.y))
				count+=1
		else:
			if dt==0:shift=maxf(shift,delta)
			if paw.planted and grounded[j] and dt<18:slide=maxf(slide,delta)
			if paw.entered:release+=1
		if pads[j].length_squared()>.1:
			worst=maxf(worst,delta)
			if verbose and ((paw.planted and grounded[j] and delta>.017) or (dt==0 and delta>.07) or delta>.317):
				print("SHIFT ",run," #",step," step ",dt," paw ",j," contact ",grounded[j]," -> ",paw.planted," lift ",paw.entered," delta ",delta," from ",pads[j]," to ",loc)
		pads[j]=loc
		grounded[j]=paw.planted

func trial(game,index:int):
	var alarm:=index>=N
	var c=creature
	var roll=game.charge
	roll.arrive=-1.
	roll.alarm=1. if alarm else .0
	roll.loud=1.51 if alarm else -1.
	roll.clock=2.843
	c.rig.footing.restart()
	c.phase=TAU*posmod(index,N)/N
	c.state=c.STAGED
	c.rotation.y=PI
	c.position=Vector3(18.,.72,-25.)
	c.velocity=Vector3.ZERO
	var init:float=game.stage_t
	var launch:=-1
	var before:=contact
	pads.fill(Vector3.ZERO)
	grounded.fill(false)
	for i in 168:
		if launch<0:
			game.stage_t=1.914+i*DT if alarm else roll.clock
			roll.move(game,DT)
			if roll.clock>roll.END:
				c.state=c.CHASE
				c.rush=.0
				c.dip=.0
				launch=i
				launched+=1
			roll.clock+=DT*(1.627 if alarm else 1.)
		if launch>=0:
			c.position.z+=4.18*DT
			c.pace=4.18
			c.velocity=Vector3.BACK*4.18
		c.rig.move(DT)
		if roll.arrive>=.0:sample(index,i,launch)
		if launch>=0 and i-launch>=24:break
	game.stage_t=init
	if launch<0 or before==contact:faults.append(index)

func tick(t):
	var game=t.game
	if t.frame==1:
		seed(2087)
		verbose=t.trace_preset.contains("inspect")
		t.p.position=Vector3(18.,.72,-11.537)
		creature=game.spawn(0,Vector3(18.,.72,-25.),true)
		game.enemies.erase(creature)
		game.first=creature
		for i in 5:game.world.gallery.illuminate(i,true)
	trial(game,t.frame-1)
	if t.frame<2*N:return
	print("BRAKING trials ",launched," landing ",contact," release ",release," measured ",count,
		" height ",high," hold ",drift," slide ",slide," departure ",shift," speed ",worst/DT," missing ",faults)
	t.done(faults.is_empty() and launched==N*2 and count>560 and shift<.062 and slide<.018 and drift<.017 and high<.047 and release>=N*2 and worst<.372,"load transfer at the last light across a full cycle")
