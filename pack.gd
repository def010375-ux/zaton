extends RefCounted

## Each hunter has a physical place, scent, rest pose and line of sight.
## A missed bullet landing near a den can start a rush before the crossing.
## Order along the road only determines when a call can reach the next den.
const Hideout=preload("res://vigil.gd")
const NESTS:=[
	[1,Vector2(48.,-67.),1.981,1],
	[0,Vector2(32.75,-94.25),2.79,2],
	[1,Vector2(42.5,-106.25),2.711,2],
	[1,Vector2(26.,-112.75),-2.37,3]]
var nests:=[]
var prepared:=false

func lay_out(game):
	if prepared:return
	prepared=true
	for i in NESTS.size():
		var rec:Array=NESTS[i]
		var point:Vector2=rec[1]
		var where:=Vector3(point.x,.0,point.y)
		where.y=game.world.street.grade(where)-.013
		var beast=game.spawn(rec[0],where,true)
		var den:=Hideout.new()
		nests.append(den)
		den.place(beast,i,rec[2],rec[3])

func advance(game,leg:int):
	if not prepared:lay_out(game)
	for den in nests:
		if den.group==leg:den.wake("approach")

func report(game,origin:Vector3):
	for den in nests:
		if not den.calm or den.stirring:continue
		if den.group>game.wave:continue
		var d:float=den.c.position.distance_to(origin)
		if d<(14.69 if den.c.kind else 17.12):den.wake("gunshot")

func near_miss(origin:Vector3,direction:Vector3,reach:float):
	for den in nests:
		if not den.calm or den.stirring:continue
		var center:Vector3=den.c.position+Vector3.UP*(.524 if den.c.kind else 1.106)
		var at:=origin+direction*clampf((center-origin).dot(direction),.0,reach)
		if center.distance_squared_to(at)<3.591:den.wake("ricochet")

var scattered:=false
var runners:=[]
var flare:=Vector3.ZERO
var flash_time:=-1.

func break_away(game):
	if scattered:return
	scattered=true
	flash_time=game.elapsed
	flare=game.world.dispenser.muzzle()
	var count:=0
	for c in game.enemies:
		if c.state==c.DEAD or not c.prowling or not c.visible:continue
		if c.den and c.den.calm:continue
		if c.entrance and c.entrance.active:continue
		var where:=Vector2(45.114,-61.562)
		if c.den:where=Vector2(c.den.home.x,c.den.home.z)
		elif not c.kind:where=Vector2(32.75,-94.25)
		elif count:where=Vector2(42.5,-106.25)
		var run:=preload("res://scatter_pack.gd").new()
		runners.append(run)
		c.fright=run
		run.warn(c,flare,count,where)
		count+=1

