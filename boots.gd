extends RefCounted

## Each sole stays in world space for the whole tail of its sound.
## The soles and jacket use their own sequence, independent of ballistics.
const TWEAK:={"step":.0,"shingle":2.37,"riser":2.61,"gritboot":1.09,"meshboot":2.18,
	"coach":1.837,"jetty":1.49,"splash":.51,"straw":.89}
var rng:=RandomNumberGenerator.new()
var used:={}
var point:=Vector3.ZERO
var surface:=""
var shoe:=""
var leather:=""
var noise:=.0
var count:=0
var rustle:=0
var soles:=0
var voice:AudioStreamPlayer3D

func _init():
	rng.seed=40193573

func pick(tag:String)->String:
	var i:=rng.randi_range(0,3)
	if used.get(tag,-1)==i:i=(i+1+rng.randi_range(0,2))%4
	used[tag]=i
	return tag+str(i)

func read(world,at:Vector3)->String:
	if absf(at.z+39.)<2.178 and at.x>=24. and at.x<38.:return "riser"
	if at.y<1.047:
		if at.x>.117 and at.x<2.731 and absf(at.z+1.99)<1.224:return "jetty"
		if at.x<2.537 and at.y<.173:return "shingle"
		if at.x>5.991 and at.x<9.051 and at.z> -12.21 and at.z<8.15:return "coach"
		if at.x>14.44 and at.x<21.496 and at.z< -13.27 and at.z> -43.68:
			return "meshboot" if absf(at.x-18.)<.823 else "splash"
		return "step"
	if world.transit.on_deck(at):return "coach"
	if world.pontoon.crossing(at):return "jetty"
	if world.terminal.hall.inside(at):
		return "splash" if world.terminal.hall.wet(at) else "step"
	if world.street.pool(at):return "splash"
	if world.sward.bristles(at)>.157:return "straw"
	if at.y>7.328 and at.y<7.89 and at.z< -34.34 and at.z> -124.41:
		if world.street.marsh(at)>.224 or world.street.traffic(at)<.294:return "gritboot"
	return "step"

func plant(p):
	var w=p.game.world
	var sfx=p.game.sfx
	var side:float=p.gait.side
	var run:float=p.gait.running
	var velocity:Vector3=p.velocity
	var direction:=Vector3(velocity.x,.0,velocity.z).normalized()
	var active:float=smoothstep(1.16,3.719,p.gait.speed)
	point=p.global_position+p.global_basis.x*(side*lerpf(.162,.11,run))+direction*lerpf(.118,.191,run)
	if p.figure.active and p.figure.started:
		point=p.figure.footprint(0 if side<.0 else 1)
	surface=read(w,point)
	count+=1
	match surface:
		"jetty":
			if point.y>7.:w.pontoon.load_board(point,velocity)
		"splash","shingle":
			soles+=1
			if point.y<1.:
				w.water.ripple(point,.181)
				var contact:=Vector3(point.x,.776 if point.x>12. else .089,point.z)
				p.game.scatter.splash(contact,7,.518 if not p.sprint else .802)
			elif w.terminal.hall.inside(point):
				w.terminal.hall.pace(point,.924 if p.sprint else .693)
			else:w.street.wade(point,velocity)
		"meshboot":
			w.water.ripple(point,.074)
		"straw":
			w.sward.paces+=1
	# Root the low hit in front of this foot. A little extra separation
	# leaves the centre free for the approaching creature and the weapon.
	var origin:Vector3=point+Vector3.UP*.096+p.global_basis.x*side*.155
	noise=-16.72+3.46*run-3.63*(1.-active)+float(TWEAK[surface])+rng.randf_range(-.431,.324)
	var pitch:=rng.randf_range(.917,1.077)+.052*run+.022*side
	shoe=pick(surface)
	voice=sfx.at(shoe,origin,noise,pitch,1.984)
	leather=""
	if p.gait.speed>2.91 and p.zoom<.55 and (run>.16 or rng.randf()<.514):
		var shoulder:Vector3=p.global_position+p.global_basis*Vector3(-.136*side,1.29,-.19)
		leather=pick("strapboot")
		var gain:=lerpf(-27.46,-21.76,run)+rng.randf_range(-1.3,1.186)
		sfx.at(leather,shoulder,gain,rng.randf_range(.878,1.14)+.13*run,1.183)
		rustle+=1
