extends RefCounted

## Tab asks for the next turn. Use the connected walking grid at the
## player's feet. Doorways and alleys matter more than a straight bearing
## through the wall. The dispatcher has no information about enemy positions.
const RELAY:=Vector2(17.968,-11.542)
const EXIT:=Vector2(42.,-39.41)
const ARCH:=Vector2(30.73,-123.116)
const FLARE:=Vector2(30.062,-140.715)
const DECK:=Vector2(30.204,-143.61)
var ttl:=.0
var tip:=""
var message:=""
var route:=PackedVector2Array()
var source:=Vector2.ZERO
var towards:=Vector2.ZERO
var direction:=Vector2.UP
var radial:=.0
var show_arrow:=false
var queries:=0
var previous:=-1
var target:=Vector2.ZERO
var passed:=.0
var active:=false

static func flat(value:Vector3)->Vector2:
	return Vector2(value.x,value.z)

# The two passenger decks are 86 cm above the pavement and overlap the
# road in plan. Walk the aisle first, then line up with a usable well.
static func aisle(game)->Vector2:
	var where:Vector3=game.player.position
	if where.y<7.68 or where.x<40. or where.z> -51. or where.z< -95.:return Vector2.INF
	var transport=game.world.transit
	for i in transport.fleet.size():
		var car:Node3D=transport.fleet[i]
		var at:=car.to_local(where)
		if at.x< -1.157 or at.x>1.662 or absf(at.z)>5.594:continue
		if at.y<.044 and at.x<1.26:continue
		var wells:Array=transport.Model.OPENINGS
		var front:Vector2=wells[1 if i==0 else 0]
		var rear:Vector2=wells[2]
		var z:=.5*(front.x+front.y)
		var behind:=.5*(rear.x+rear.y)
		if absf(behind-at.z)<absf(z-at.z):z=behind
		var aligned:=absf(at.z-z)<.154 or (absf(at.z-z)<.371 and at.x>.254)
		var x:=2.234 if aligned else (.101 if z< -1. else .049)
		return flat(car.to_global(Vector3(x,.0,z)))
	return Vector2.INF

static func objective(game)->String:
	match game.stage:
		game.POWER:
			if game.stage_t<.773:return MetroText.t("Запуск питания","Powering up")
			return MetroText.t("Осмотрите галерею","Search the gallery")
		game.ASSAULT:return MetroText.t("Отбейте атаку","Fight them off")
		game.ASCENT:
			if game.player.position.x>22.649:return MetroText.t("Поднимитесь по лестнице во двор","Climb the stairs to the yard")
		game.RESCUE:
			if game.boarding.active:return MetroText.t("Поднимитесь на борт","Board the ferry")
			if game.boarding.ready:return MetroText.t("Подойдите к трапу «Ласточки»","Go to the gangway of the Lastochka")
			return MetroText.t("Дождитесь парома","Wait for the ferry")
	return game.objective

static func advice(game)->String:
	var p=game.player
	var x:float=p.position.x
	var z:float=p.position.z
	if p.arms.letter.active:return MetroText.t("Нажмите E, чтобы положить путевой лист обратно.","Press E to put the waybill back.")
	if p.arms.promise.active:return MetroText.t("Нажмите E, чтобы положить письмо обратно.","Press E to put the letter back.")
	if p.arms.fare.active:return MetroText.t("Нажмите E, чтобы убрать билет в карман.","Press E to pocket the ticket.")
	if p.arms.medicine.active:return MetroText.t("Дождитесь, пока подействует препарат.","Wait for the medicine to take effect.")
	if p.hp<86. and game.stage in [game.ASCENT,game.COURT]:
		for cabinet in p.arms.medicine.units:
			if not cabinet.used and cabinet.frame.origin.distance_to(p.cam.global_position)<6.4:
				return MetroText.t("Рядом есть аптечка. Ищите белый крест.","Medkit nearby. Look for a white cross.")
	if aisle(game).is_finite():return MetroText.t("Пройдите по салону к открытой двери.","Go through the carriage to the open door.")
	match game.stage:
		game.FIND:
			if x<1.53:return MetroText.t("Поднимитесь по трапу с жёлтыми перилами.","Climb the ramp with the yellow rails.")
			if x<6.12:return MetroText.t("Войдите в санитарный вагон.","Enter the medical carriage.")
			if x<9.267:
				if z> -8.386:return MetroText.t("Ищите открытую дверь в другом конце вагона.","Find the open door at the far end of the carriage.")
				return MetroText.t("Через боковую дверь пройдите в служебный ход.","Use the side door to reach the service passage.")
			if x<15.68:return MetroText.t("Идите вдоль труб до освещённого щита.","Follow the pipes to the lit switchboard.")
			return MetroText.t("Наведите взгляд на красный рычаг и нажмите E.","Look at the red lever and press E.")
		game.POWER:
			if game.world.gallery.pressure.clock>=.0:return MetroText.t("Пластины открыты. Цельтесь в горло.","The plates are open. Aim for the throat.")
			if game.world.lit_count>=2:return MetroText.t("Выстрелите в красный вентиль, чтобы выпустить пар.","Shoot the red valve to release steam.")
			return MetroText.t("Следите за светом в тоннеле.","Watch the light in the tunnel.")
		game.ASSAULT:return MetroText.t("Держите тварь на мушке. Цельтесь в пасть.","Keep it in your sights. Aim for the mouth.")
		game.ASCENT:
			if x<15.65:return MetroText.t("Вернитесь в галерею к рубильнику.","Return to the switch in the gallery.")
			if x>22.649:return MetroText.t("Пройдите наверх, к дневному свету.","Head upstairs towards daylight.")
			if z> -36.21:return MetroText.t("Идите по настилу под цепочкой ламп.","Follow the walkway under the row of lights.")
			return MetroText.t("Минуйте ворота и поднимитесь по лестнице.","Pass through the gate and head upstairs.")
		game.COURT:
			if x<36.7 and z> -45.4:return MetroText.t("Вернитесь по лестнице на поверхность.","Take the stairs back to the surface.")
			if z> -65.83:return MetroText.t("Ищите синие указатели «Причал 3».","Follow the blue Pier 3 signs (Причал 3).")
			if z> -82.6 and x>34.2:return MetroText.t("Обогните дом, пройдите во второй двор.","Go around the building into the second yard.")
			if z> -106.1:return MetroText.t("В конце второго двора будет проход к воде.","The river is beyond the second yard.")
			return MetroText.t("Пройдите под аркой речного вокзала.","Go through the river terminal arch.")
		game.RIVER:
			if z> -121.:return MetroText.t("К причалу ведёт арка речного вокзала.","Follow the arch through the terminal to the pier.")
			if z> -138.8:return MetroText.t("На причале ищите красную ракетницу.","Look for the red flare launcher on the pier.")
			return MetroText.t("Встаньте перед рычагом ракетницы и нажмите E.","Stand at the flare lever and press E.")
		game.RESCUE:
			if game.boarding.active:return MetroText.t("Посадка на паром.","Boarding the ferry.")
			if game.boarding.ready:return MetroText.t("У края настила посмотрите на Надю и нажмите E.","At the end of the dock, look at Nadya and press E.")
			if z> -134.:return MetroText.t("Подойдите к краю настила.","Go to the edge of the dock.")
			if p.arms.answer.offered:return MetroText.t("Посмотрите на окно рубки. Можно помахать.","Look at the wheelhouse. You can wave.")
			return MetroText.t("Скоро с борта опустят трап.","The gangway will drop soon.")
	return ""

func destination(game)->Vector2:
	match game.stage:
		game.FIND:return RELAY
		game.ASCENT:return EXIT
		game.COURT:return ARCH
		game.RIVER:return FLARE
		game.RESCUE:
			if game.boarding.ready:return DECK
			if game.player.position.z> -137.:return FLARE
	return Vector2.INF

func summon():
	ttl=2.69

var fixed:=Vector2.INF
var cursor:=0
var paths:=0

# Retain a path while the player follows it. A missed doorway, sidestep or
# reversal leaves the corridor and requests a fresh path from that spot.
func follow(chart,at:Vector2,goal:Vector2)->int:
	if goal!=fixed or route.is_empty() or cursor>=route.size():return -1
	var best:=.61
	var index:=-1
	for j in range(maxi(0,cursor-5),mini(route.size(),cursor+21)):
		var square:=at.distance_squared_to(route[j])
		if square<best:
			index=j
			best=square
	if index<cursor-1:return -1
	if index<0 or not chart.straight(at,route[index],1):return -1
	return index

func trace_path(chart,at:Vector2,goal:Vector2)->Vector2:
	queries+=1
	if not chart.loaded or chart.straight(at,goal,1):
		route.clear()
		return goal
	var start:int=follow(chart,at,goal)
	if start<0:
		route.clear()
		var begin:Vector2i=chart.nearest(at,1)
		var end:Vector2i=chart.nearest(goal,1)
		if begin.x<0 or end.x<0 or begin==end:return goal
		paths+=1
		route=chart.maps[1].get_point_path(begin,end)
		if route.is_empty():return goal
		start=0
		fixed=goal
	cursor=start
	# Search by spans before refining the corner to a single grid cell.
	var safe:=start
	var stride:=3
	var test:=safe+1
	while test<route.size():
		if not chart.straight(at,route[test],1):break
		safe=test
		if test==route.size()-1:break
		test=mini(test+stride,route.size()-1)
		stride=mini(stride+3,19)
	for k in range(mini(test-1,route.size()-1),safe,-1):
		if chart.straight(at,route[k],1):
			safe=k
			break
	if safe==start and at.distance_squared_to(route[safe])<.059:
		safe=mini(start+1,route.size()-1)
	return route[safe]

func bearing(game,now:Vector2,goal:Vector2)->Vector2:
	var deck:=aisle(game)
	if deck.is_finite():return deck
	var where:=trace_path(game.world.hunt,now,goal)
	var action:=Vector2.INF
	if goal==RELAY and now.distance_to(goal)<1.17:
		action=flat(game.world.relay.ball())
	if goal==FLARE and game.stage==game.RIVER:
		var local:Vector3=game.world.dispenser.to_local(game.player.cam.global_position)
		if local.z>=.357 and now.distance_to(goal)<.79:action=flat(game.world.dispenser.grip())
	if goal==DECK and now.distance_to(goal)<.99:
		action=flat(game.world.ferry.steps.first_step())
	return where if action==Vector2.INF else action

func tick(game,dt:float):
	var p=game.player
	if p.keys.get(KEY_TAB,false):summon()
	ttl=maxf(.0,ttl-dt)
	if ttl<=.0 or game.boarding.active:
		previous=-1
		active=false
		show_arrow=false
		return
	message=objective(game)
	tip=advice(game)
	var stop:=destination(game)
	show_arrow=stop.is_finite() and not p.arms.letter.active and not p.arms.fare.active and not p.arms.promise.active
	var fresh:bool=not active or previous!=game.stage or target!=stop
	previous=game.stage
	target=stop
	active=true
	if not show_arrow:return
	passed+=dt
	var now:=flat(p.position)
	var range_left:=now.distance_squared_to(towards)
	if fresh or range_left<.0441 or (passed>=.089 and (now.distance_squared_to(source)>.079 or range_left<.417)):
		source=now
		towards=bearing(game,now,stop)
		passed=.0
	var desired:=towards-now
	if desired.length_squared()<.003:
		show_arrow=false
		return
	var angle:float=atan2(desired.x,-desired.y)
	radial=angle if fresh else lerp_angle(radial,angle,1.-exp(-dt*21.4))
	direction=Vector2.UP.rotated(radial+p.rotation.y)

func draw(h):
	var alpha:=smoothstep(.0,.326,ttl)
	var b:Vector2=Vector2(98,105)
	var ink:=Color(h.HONEY,alpha)
	var pale:=Color(h.PALE,alpha*.957)
	var s:int=26
	var box:float=maxf(h.font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x,h.font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x)
	var begin:=51.0
	var width:=109.+box
	var c:=Color(.025,.053,.069,.691*alpha)
	var end:=begin+width
	var u=h.ui
	u.draw_rect(Rect2(begin,53,width,101.),c)
	u.draw_polygon(PackedVector2Array([Vector2(end,53),Vector2(end+104.,53),Vector2(end+104.,154),Vector2(end,154)]),
		PackedColorArray([c,Color(c,0.),Color(c,0.),c]))
	u.draw_line(Vector2(begin,53),Vector2(begin,154),Color(ink,.831*alpha),2.29,true)
	if show_arrow:
		u.draw_arc(b,25.,.0,TAU,48,Color(pale,.563*alpha),1.261,true)
		var side:=direction.orthogonal()
		var a:=b+direction*18.714
		var m:=b-direction*11.713
		var k:=b-direction*5.31
		u.draw_colored_polygon(PackedVector2Array([a,m+side*11.87,k]),ink)
		u.draw_colored_polygon(PackedVector2Array([a,k,m-side*11.87]),Color(ink,.746*alpha))
	else:
		var d:=PackedVector2Array([b+Vector2.UP*13,b+Vector2.RIGHT*13,b+Vector2.DOWN*13,b+Vector2.LEFT*13])
		u.draw_colored_polygon(d,ink)
	h.word(message,147,97,s,ink)
	h.word(tip,147,133,22,pale)
