extends RefCounted

## Shared hit regions for the pause screen, the death screen and the
## controls on the bow. Coordinates are in the same 1920 x 1080 canvas
## as the other instruments, independent of the window's pixel count.
const BADGE=preload("res://port.png")
const PAPER=Color("f3ebdb")
const AMBER=Color("fdc369")
const LAMP=Color("b1cdc4")
const DIM=Color("8da5a2")
const METAL=Color("0a1419")
const HAZARD=Color("eb7252")
enum {RESUME,SCREEN,START,LEAVE,OPTIONS}
const ROWS:=[RESUME,OPTIONS,SCREEN,START,LEAVE]
var CAPTIONS:=[MetroText.t("Продолжить","Resume"),MetroText.t("Полный экран","Fullscreen"),MetroText.t("Начать сначала","Restart"),MetroText.t("Выйти из игры","Quit game"),MetroText.t("Настройки","Settings")]
const KEYS:=["Esc","F11","R","Q","Tab"]
const END_BUTTONS:=[Rect2(1335,947,313,81),Rect2(1653,947,212,81)]
const LOST_BUTTONS:=[Rect2(627,697,383,80),Rect2(1045,697,248,80)]
var STOPS:=[MetroText.t("Затон","Zaton"),MetroText.t("Щитовая","Power room"),MetroText.t("Двор","Yard"),MetroText.t("Речной вокзал","River terminal"),MetroText.t("Причал 3","Pier 3")]
const TICKS:=[142.,512.,865.,1251.,1734.]
var chosen:=RESUME
var hover:=-1
var pressed:=-1
var keyboard:=true

func reset():
	chosen=RESUME
	hover=-1
	pressed=-1
	keyboard=true

func cancel():
	pressed=-1
	hover=-1

func active(row:int)->bool:
	return chosen==row if keyboard else hover==row

static func row_area(row:int)->Rect2:
	return Rect2(111.,313.+74.*ROWS.find(row),555.,65.)

func hit(game,point:Vector2)->int:
	if game.mode==game.END and game.hide_text:return -1
	if game.mode==game.PAUSE:
		for row in ROWS:
			if row_area(row).has_point(point):return row
	elif game.mode in [game.DEATH,game.END] and game.state_t>.48:
		var list:Array=END_BUTTONS if game.mode==game.END else LOST_BUTTONS
		for i in 2:
			if list[i].has_point(point):return START if i==0 else LEAVE
	return -1

func action(game,row:int):
	match row:
		RESUME:game.pause_game(false)
		OPTIONS:game.panel.show()
		SCREEN:game.fullscreen()
		START:game.restart()
		LEAVE:game.get_tree().quit()

func pointer(game,e:InputEvent):
	if not (e is InputEventMouseButton or e is InputEventMouseMotion):return
	var point:Vector2=game.hud.ui.get_global_transform_with_canvas().affine_inverse()*e.position
	hover=hit(game,point)
	keyboard=false
	if hover>=0:chosen=hover
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			pressed=hover
		else:
			var before:=pressed
			pressed=-1
			if before>=0 and hover==before:action(game,before)

func key(game,code:int):
	if code in [KEY_UP,KEY_DOWN]:
		keyboard=true
		var delta:=1 if code==KEY_DOWN else -1
		chosen=ROWS[posmod(ROWS.find(chosen)+delta,ROWS.size())]
	if code==KEY_ENTER:action(game,chosen if keyboard else RESUME)
	if code==KEY_TAB:action(game,OPTIONS)
	if code==KEY_R:action(game,START)
	if code==KEY_Q:action(game,LEAVE)

static func gradient(u,a:float,b:float,left:Color,right:Color,y:=.0,base:=1080.):
	u.draw_polygon(PackedVector2Array([Vector2(a,y),Vector2(b,y),Vector2(b,base),Vector2(a,base)]),
		PackedColorArray([left,right,right,left]))

static func stop_index(game)->int:
	var pos:Vector3=game.player.position
	if pos.z< -128.8:return 4
	if pos.z< -106.12:return 3
	if pos.y>5.136:return 2
	if pos.x>10.9:return 1
	return 0

func itinerary(h):
	var u=h.ui
	var game=h.game
	var index:=stop_index(game)
	var y:=910.
	for i in range(1,TICKS.size()):
		var muted:=Color(DIM,.588)
		var left:float=TICKS[i-1]
		var right:float=TICKS[i]
		var tone:Color=AMBER if i<=index else muted
		var thick:=3.37 if i<=index else 1.67
		u.draw_line(Vector2(left+16.,y),Vector2(right-16.,y),tone,thick,true)
		var length:=right-left-30.
		var count:=roundi(length/14.)
		for j in range(2,count-1):
			var x:=left+15.+length*float(j)/float(count)
			var mark:=5.0 if j%5==0 else 2.45
			u.draw_line(Vector2(x,y-mark),Vector2(x,y+mark),Color(tone,.379),1.16,true)
	for i in STOPS.size():
		var pos:=Vector2(TICKS[i],y)
		var tone:=AMBER if i<=index else DIM
		if i<index:
			u.draw_circle(pos,8.,tone,true,-1.,true)
			u.draw_circle(pos,4.,METAL,true,-1.,true)
		elif i==index:
			u.draw_arc(pos,16.75,.0,TAU,48,tone,2.1,true)
			u.draw_circle(pos,9.21,tone,true,-1.,true)
		else:
			u.draw_arc(pos,7.931,.0,TAU,32,tone,1.9,true)
		h.word(STOPS[i],pos.x,y+60.,25,AMBER if i==index else (PAPER if i<index else DIM),1)

func option(h,row:int):
	var box:=row_area(row)
	var u=h.ui
	var x:=box.position.x
	var y:=box.position.y
	var enabled:=active(row)
	var ink:=AMBER if enabled else PAPER
	if row==LEAVE and enabled:ink=HAZARD
	if enabled:
		gradient(u,x,x+box.size.x,Color(ink,.224 if pressed==row else .142),Color(ink,.034),y,y+box.size.y)
		u.draw_rect(Rect2(x,y,4.,box.size.y),ink)
	var label:String=CAPTIONS[row]
	if row==SCREEN and h.game.get_window().mode==Window.MODE_FULLSCREEN:label=MetroText.t("Оконный режим","Windowed")
	h.word(label,x+25.,y+44.,29,ink)
	var keys:=Rect2(box.end.x-94.,y+13.,73.,42.)
	u.draw_rect(keys,Color(ink,.649 if enabled else .376),false,1.3,true)
	h.word(KEYS[row],keys.get_center().x,y+42.,22,ink,1)

var HOW:=[
	["W A S D",MetroText.t("Ходьба","Move")],["Shift",MetroText.t("Бег вперёд","Sprint forward")],[MetroText.t("Мышь","Mouse"),MetroText.t("Обзор","Look around")],
	[MetroText.t("ЛКМ","LMB"),MetroText.t("Огонь","Fire")],[MetroText.t("ПКМ","RMB"),MetroText.t("Прицел","Aim")],["1   2   3",MetroText.t("Оружие","Weapons")],["R",MetroText.t("Перезарядка","Reload")],
	[MetroText.t("V   /   СКМ","V   /   MMB"),MetroText.t("Удар оружием","Melee strike")],["G",MetroText.t("Осмотр оружия","Inspect weapon")],["F",MetroText.t("Фонарь","Flashlight")],["E",MetroText.t("Действие","Interact")],["Tab",MetroText.t("Цель и направление","Show route")],["F2",MetroText.t("Скрыть интерфейс","Hide HUD")],
	["F3",MetroText.t("Только речь и действия","Subtitles and prompts")]]

func help(h):
	var u=h.ui
	var x:=1223.
	h.word(MetroText.t("У П Р А В Л Е Н И Е","C O N T R O L S"),x,201,23,LAMP)
	u.draw_line(Vector2(x,231),Vector2(1802.,231),Color(LAMP,.511),1.37,true)
	for i in HOW.size():
		var pair:Array=HOW[i]
		var y:=274.+41.8*i
		var label:String=MetroText.t("Показать интерфейс","Show HUD") if pair[0]=="F2" and h.game.hide_text else pair[1]
		if pair[0]=="F3" and h.game.story_view and not h.game.hide_text:label=MetroText.t("Обычный интерфейс","Full HUD")
		h.word(label,x,y,25,PAPER)
		h.word(pair[0],1799,y,24,AMBER,2)
		if i<HOW.size()-1:
			u.draw_line(Vector2(x,y+15.),Vector2(1802.,y+15.),Color(LAMP,.142),1.,true)

func pause(h):
	if h.game.panel.opened:
		h.game.panel.draw(h)
		return
	var u=h.ui
	var game=h.game
	gradient(u,0,877.,Color(METAL,.951),Color(METAL,.57))
	gradient(u,877.,1920.,Color(METAL,.57),Color(METAL,.899))
	u.draw_polygon(PackedVector2Array([Vector2(0,631),Vector2(1920,631),Vector2(1920,1080),Vector2(0,1080)]),
		PackedColorArray([Color(METAL,.0),Color(METAL,.0),Color(METAL,.937),Color(METAL,.937)]))
	u.draw_texture_rect(BADGE,Rect2(102.,77.,121.,121.),false)
	h.word(MetroText.t("З А Т О Н","Z A T O N"),249,130,41,PAPER)
	h.word(MetroText.t("ПОСЛЕДНИЙ РЕЙС","LAST FERRY"),251,168,22,AMBER)
	h.word(MetroText.t("Пауза","Paused"),111,293,61,PAPER)
	var clock:=" %02d:%02d"%[int(game.elapsed)/60,int(game.elapsed)%60]
	h.word(clock,648.,290.,26,LAMP,2)
	for row in ROWS:option(h,row)
	h.word(h.game.guidance.objective(game),112,741,31,AMBER)
	h.word(h.game.guidance.advice(game),113,789,25,PAPER)
	help(h)
	itinerary(h)

func death(h):
	var u=h.ui
	var game=h.game
	u.draw_rect(h.FULL,Color(.012,.024,.031,.759))
	h.word(MetroText.t("СВЯЗЬ ПОТЕРЯНА","SIGNAL LOST"),960,445,62,HAZARD,1)
	h.word(MetroText.t("Время   %02d:%02d        Мутанты   %d        Выстрелы   %d","Time   %02d:%02d        Mutants   %d        Shots   %d")%[int(game.elapsed)/60,int(game.elapsed)%60,game.kills,game.player.total_shots],960,627,24,PAPER,1)
	for i in 2:
		var box:Rect2=LOST_BUTTONS[i]
		var row:=START if i==0 else LEAVE
		var hot:=active(row)
		if hot:u.draw_rect(box,Color(AMBER,.182 if pressed==row else .097))
		u.draw_rect(box,Color(AMBER,.981 if hot else .31),false,1.32,true)
		var name:=MetroText.t("R    Сыграть ещё раз","R    Play again") if i==0 else MetroText.t("Esc    Выйти","Esc    Quit")
		h.word(name,box.get_center().x,746.,27,AMBER if hot else PAPER,1)
