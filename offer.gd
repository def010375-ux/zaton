extends RefCounted
## A welcoming hand over the upper step. The mechanic plants both boots
## before leaning out. Position and orientation are kept in actor space.
const RAISE:=27.541
const SHOW:=28.722
const GRASP:=.08
var amount:=.0
var lift:=.0
var pressure:=.0
var pull:=.0
var offering:=.0
var waiting:=.0
var sway:=.0
var jaw:=.0
var contact:=Vector3.ZERO
var grip:=Basis.IDENTITY
var palm:=Vector3.ZERO
var elapsed:=.0
var invite:=.0
var received:=false
var glance:=.0
var flex:=.0
var retreat:=.0
var trunk:=.0
var embrace:=.0
var chest:=Vector3.ZERO

func enter(n,t:float,player_eye:Vector3):
	if t<RAISE:return
	var board=n.get_parent().w.game.boarding
	elapsed=board.elapsed-board.clasp if board.active else -1.
	var near:Vector3=n.to_local(player_eye)
	var range_m:=Vector2(near.x,near.z).length()
	embrace=smoothstep(.729,1.937,elapsed)
	chest=near+Vector3(.229,-.195,-.136)
	var wave:float=sin((t-SHOW)*2.197)+.471*sin(t*3.711)
	var hold:=smoothstep(RAISE,SHOW,t)
	var reach:=1.-smoothstep(1.71,3.32,range_m)
	if board.active:reach=maxf(reach,smoothstep(.0,.551,board.elapsed))
	pressure=smoothstep(.0,.289,elapsed)
	pull=smoothstep(.239,1.237,elapsed)
	retreat=smoothstep(1.117,2.13,elapsed)
	received=elapsed>.0
	# Rest her arm if the player lingers on the bank, then offer it again
	# on approach, with an occasional beckoning movement.
	waiting=smoothstep(SHOW+3.75,SHOW+5.33,t)*(1.-reach)
	invite=.5+.5*cos((t-SHOW-1.765)*1.21)
	offering=hold*(1.-waiting*(.797-.163*invite))
	amount=offering
	sway=(.014*wave+.013*invite)*amount
	lift=amount*(.091+.317*reach+.211*pressure)*(1.-.891*pull)
	flex=n.pulse(t,28.707,28.981,29.064,29.473)+n.pulse(t,29.113,29.421,29.516,29.837)
	flex+=waiting*.17*invite
	# Weight moves across the rail towards the right foot. Ease the hip
	# back as the sailor hauls the passenger up from the next rung.
	trunk=(.741+.684*reach)*amount*(1.-.976*pull)
	var offset:=Vector3(-.052*hold+.039*pull,-.021*trunk,.068*trunk-.019*pull)
	offset+=Vector3(.014*wave,.006*wave,.011*sin(t*2.19))*hold
	n.figure.pelvis_offset+=offset
	n.figure.pelvis_angles+=Vector3(.121*trunk,.117*amount-.153*pull,.033*amount)
	var voice:=t-28.011
	jaw=.281*n.pulse(voice,.0,.074,.114,.29)
	jaw+=.357*n.pulse(voice,.433,.597,.61,.761)+.218*n.pulse(voice,.633,.701,.788,.896)
	jaw+=.29*n.pulse(voice,.857,.937,1.004,1.141)+.191*n.pulse(voice,1.044,1.151,1.234,1.342)
	glance=n.pulse(elapsed,-.531,-.086,.254,.976)
	var words:=elapsed-1.159
	jaw+=.15*n.pulse(words,.0,.129,.15,.248)
	jaw+=.376*n.pulse(words,.17,.28,.331,.469)+.223*n.pulse(words,.388,.497,.58,.716)

func extend(n,t:float):
	if t<RAISE:return
	var rig=n.figure
	var rest:Transform3D=rig.pose.WristR
	var lead:=.121*pull+.086*retreat
	var hand:=Vector3(-.228+.064*amount-.086*pull-.089*retreat,
		1.061+.063*amount-.161*lift-.063*pull-.151*retreat+sway,.405+.447*lift-lead+sway*.42)
	var bend:=.158*flex+.131*sway
	var goal:=rest.origin.bezier_interpolate(Vector3(-.333,.956,.121),Vector3(-.311,1.216,.364),hand,amount)
	var turn:=Basis.from_euler(Vector3(.0,.04-.23*pull,-.071+.108*pull))
	turn=turn*Basis(Vector3.RIGHT,-1.279-bend+.051*pull)*Basis(Vector3.UP,-2.689-.303*pressure)
	var basis:=rest.basis.slerp(turn,amount)
	var pole:=Vector3(-.316,-.057,-1.).lerp(Vector3(-.717,-1.,-.814),amount)
	rig.arm("R",goal,pole,basis)
	var curl:=lerpf(.288,.153+.32*flex,amount)
	rig.fingers("R",curl,lerpf(-.106,.371-.599*pressure-.143*flex,amount),.181*flex)
	rig.support("R",smoothstep(-.723,-.031,elapsed),pressure)
	palm=rig.warp("WristR",rig.bind_points.WristR+Vector3(.0,-GRASP,-.017))
	contact=n.to_global(palm)
	grip=n.global_basis*basis
	var l:Transform3D=rig.pose.WristL
	var brace:=Vector3(.241+.036*lift,.913+.033*pressure,.122-.047*pull)
	var free:=l.origin.lerp(brace,amount)
	var steady:=free.bezier_interpolate(Vector3(.364,1.079,.311),Vector3(.28,1.341,.474),chest,embrace)
	var yaw:=.147-.219*embrace
	var angle:=l.basis.slerp(Basis.from_euler(Vector3(-1.368,.131,.068))*Basis(Vector3.UP,yaw),embrace)
	var hold:=Vector3(.47,-.439,-.917).lerp(Vector3(.781,-.725,-.391),embrace)
	rig.arm("L",steady,hold,angle)
	var grip2:float=.397+.072*pressure-.363*n.pulse(elapsed,.787,1.479,1.782,2.067)
	rig.fingers("L",grip2,-.144+.714*n.pulse(elapsed,.806,1.48,1.733,1.986),.031)
