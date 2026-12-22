extends RefCounted

## In-game settings. Changes apply while the simulation is paused. The
## user file is touched only on normal runs and only after an adjustment.
const FILE:="user://preferences.json"
enum {MOUSE,LEVEL,DIALOGUE,LIGHT,BOB,SCALE,PILOT,DEFAULTS,BACK}
var LABEL:=[MetroText.t("Чувствительность мыши","Mouse sensitivity"),MetroText.t("Общая громкость","Master volume"),MetroText.t("Громкость речи","Voice volume"),MetroText.t("Яркость сцены","Brightness"),MetroText.t("Покачивание при ходьбе","Head bob"),MetroText.t("Разрешение 3D","3D resolution"),MetroText.t("Взгляд на паром","Ferry camera")]
const KEY:=["mouse","level","dialogue","exposure","bob","render_scale","auto_look"]
const LOWER:=[20,0,0,65,0,60,0]
const UPPER:=[300,100,125,175,100,100,1]
const DELTA:=[5,5,5,5,5,5,1]
const FACTORY:=[100,100,100,100,100,100,1]
var EXPLAIN:=[
	MetroText.t("Скорость разворота и точного прицеливания.","Turn speed and aiming sensitivity."),
	MetroText.t("Громкость всех звуков игры, включая музыку.","Volume of all game audio, including music."),
	MetroText.t("Голос Нади по рации и у трапа. Субтитры сохраняются.","Nadya on the radio and the ramp. Subtitles stay on."),
	MetroText.t("Справа видна сцена без затемнения меню.","Preview the scene at full brightness on the right."),
	MetroText.t("Меняет вертикальный шаг и наклон камеры.","Controls camera movement while walking."),
	MetroText.t("Снизьте для более плавной игры. Текст останется чётким.","Lower for smoother play. Text stays sharp."),
	MetroText.t("Движение мышью сразу вернёт ручной обзор.","Move the mouse to take back control.")]
const SCREEN:=Rect2(102.,140.,872.,75.)
const SLIDER:=Rect2(576.,152.,249.,51.)
const RESET:=Rect2(102.,899.,398.,71.)
const CLOSE:=Rect2(533.,899.,443.,71.)
var value:=FACTORY.duplicate()
var dirty:=false
var opened:=false
var row:=MOUSE
var drag:=-1
var down:=-1
var over:=-1
var look:=true
var sway:=1.
var command:=false
var error:=""

func load_values(parsed):
	if not parsed is Dictionary:return
	for i in KEY.size():
		var entry=parsed.get(KEY[i])
		if not entry is float and not entry is int:continue
		if not is_finite(float(entry)):continue
		value[i]=snap(i,entry)

func snap(key:int,v:float)->int:
	return roundi(snappedf(clampf(v,LOWER[key],UPPER[key]),float(DELTA[key])))

func as_text()->String:
	var state:={}
	for i in KEY.size():state[KEY[i]]=value[i]
	return JSON.stringify(state,"\t",true)+"\n"

func setup(game):
	command=OS.get_cmdline_user_args().has("--manual-look")
	if not game.is_qa and FileAccess.file_exists(FILE):
		var source:=FileAccess.open(FILE,FileAccess.READ)
		if source and source.get_length()<8192:
			var document:=JSON.new()
			if document.parse(source.get_as_text())==OK:load_values(document.data)
	apply(game)

func commit(game):
	if not dirty:return
	if game.is_qa:
		dirty=false
		return
	var f:=FileAccess.open(FILE,FileAccess.WRITE)
	if not f:
		error=MetroText.t("Не удалось сохранить параметры.","Could not save settings.")
		return
	f.store_string(as_text())
	f.flush()
	if f.get_error()!=OK:
		error=MetroText.t("Не удалось сохранить параметры.","Could not save settings.")
		return
	dirty=false
	error=""

func apply(game):
	game.sensitivity=float(value[MOUSE])*.01
	sway=float(value[BOB])*.01
	look=not command and value[PILOT]!=0
	game.dialogue.adjust(float(value[DIALOGUE])*.01)
	game.world.env.tonemap_exposure=float(value[LIGHT])*.01
	var level:=float(value[LEVEL])*.01
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,level*level)))
	AudioServer.set_bus_mute(0,level<=0.)
	var scale:float=float(value[SCALE])*.01
	if not is_equal_approx(game.get_viewport().scaling_3d_scale,scale):
		game.get_viewport().scaling_3d_scale=scale

func adjust(game,key:int,v:float):
	if key<0 or key>=KEY.size():return
	if key==PILOT and command:return
	var new_value:=snap(key,v)
	if new_value==value[key]:return
	value[key]=new_value
	dirty=true
	apply(game)

func cancel():
	drag=-1
	down=-1
	over=-1

func show():
	cancel()
	row=MOUSE
	opened=true

func hide(game):
	commit(game)
	opened=false
	cancel()
	game.dispatch.reset()

static func strip(rect:Rect2,i:int)->Rect2:
	var index:=rect
	index.position.y+=float(i)*83.
	return index

func hit(point:Vector2)->int:
	if RESET.has_point(point):return DEFAULTS
	if CLOSE.has_point(point):return BACK
	for i in KEY.size():
		if strip(SCREEN,i).has_point(point):return i
	return -1

func set_from_pointer(game,index:int,x:float):
	var f:=clampf((x-SLIDER.position.x)/SLIDER.size.x,.0,1.)
	adjust(game,index,lerpf(LOWER[index],UPPER[index],f))

func button(game,index:int):
	if index==DEFAULTS:
		value=FACTORY.duplicate()
		dirty=true
		apply(game)
		commit(game)
	elif index==BACK:hide(game)
	elif index==PILOT:
		adjust(game,PILOT,1-value[PILOT])
		commit(game)

func pointer(game,e:InputEvent):
	var point:Vector2=game.hud.ui.get_global_transform_with_canvas().affine_inverse()*e.position
	over=hit(point)
	if drag<0 and over>=0:row=over
	if e is InputEventMouseMotion:
		if drag>=0:set_from_pointer(game,drag,point.x)
		return
	if not e is InputEventMouseButton:return
	var wheel:int=e.button_index
	if e.pressed and wheel in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and over>=0 and over<KEY.size():
		adjust(game,over,value[over]+DELTA[over]*(1 if wheel==MOUSE_BUTTON_WHEEL_UP else -1))
		commit(game)
		return
	if e.button_index!=MOUSE_BUTTON_LEFT:return
	if e.pressed:
		down=over
		if over>=0 and over<PILOT and absf(point.x-SLIDER.get_center().x)<SLIDER.size.x*.5+22.:
			drag=over
			set_from_pointer(game,drag,point.x)
	else:
		var old:=down
		down=-1
		if drag>=0:
			set_from_pointer(game,drag,point.x)
			drag=-1
			commit(game)
		elif old>=PILOT and old==over:button(game,old)

func key(game,code:int):
	if code in [KEY_ESCAPE,KEY_TAB]:
		hide(game)
		return
	if code==KEY_UP or code==KEY_DOWN:
		cancel()
		row=posmod(row+(1 if code==KEY_DOWN else -1),BACK+1)
	elif code in [KEY_LEFT,KEY_RIGHT] and row<KEY.size():
		adjust(game,row,value[row]+DELTA[row]*(1 if code==KEY_RIGHT else -1))
		commit(game)
	elif code in [KEY_ENTER,KEY_SPACE]:
		if row>=PILOT:button(game,row)
		else:hide(game)
	elif code==KEY_HOME:button(game,DEFAULTS)

func draw(h):
	var u=h.ui
	var menu=h.game.dispatch
	var warm:Color=menu.AMBER
	var paper:Color=menu.PAPER
	var steel:Color=menu.METAL
	var calm:Color=menu.LAMP
	var thin:=Color(calm,.351)
	u.draw_rect(Rect2(.0,.0,1023.,1080.),Color(steel,.938))
	menu.gradient(u,1023.,1264.,Color(steel,.938),Color(steel,.0))
	h.word(MetroText.t("Настройки","Settings"),106,96,55,paper)
	h.word(MetroText.t("П А У З А","P A U S E D"),955,89,21,calm,2)
	for i in KEY.size():
		var box:=strip(SCREEN,i)
		var bar:=strip(SLIDER,i)
		var y:=box.get_center().y
		var hot:=i==row
		var tone:=warm if hot else paper
		if hot:
			menu.gradient(u,box.position.x,box.end.x,Color(warm,.163),Color(warm,.023),box.position.y,box.end.y)
			u.draw_rect(Rect2(box.position,Vector2(4.,box.size.y)),warm)
		else:
			u.draw_line(Vector2(111.,box.end.y),Vector2(box.end.x-17.,box.end.y),Color(calm,.138),1.,true)
		h.word(LABEL[i],126.,y+9.,26,tone)
		if i==PILOT:
			h.word(MetroText.t("Авто","Auto") if look else MetroText.t("Вручную","Manual"),949.,y+9.,26,tone,2)
			continue
		var f:=inverse_lerp(LOWER[i],UPPER[i],value[i])
		var base:=inverse_lerp(LOWER[i],UPPER[i],FACTORY[i])
		var a:=Vector2(bar.position.x,y)
		var b:=Vector2(bar.end.x,y)
		var c:=a.lerp(b,f)
		var mark:=a.lerp(b,base)
		u.draw_line(a,b,thin,3.8,true)
		u.draw_line(a,c,warm if hot else calm,4.14,true)
		u.draw_line(mark+Vector2.UP*9.,mark+Vector2.DOWN*9.,Color(paper,.573),1.32,true)
		u.draw_circle(c,9.5 if drag==i else 7.3,tone,true,-1.,true)
		if hot:u.draw_arc(c,14.,.0,TAU,32,tone,1.51,true)
		h.word(str(value[i])+" %",949.,y+9.,25,tone,2)
	var detail:String=EXPLAIN[row] if row<KEY.size() else (MetroText.t("Вернуть все настройки игры к начальным значениям.","Reset all settings to defaults.") if row==DEFAULTS else MetroText.t("Вернуться в меню паузы.","Return to the pause menu."))
	if row==PILOT and command:detail=MetroText.t("Запуск с --manual-look. Ручной обзор включён.","Manual camera enabled with --manual-look.")
	if error!="":detail=error
	h.word(detail,123.,781.,24,calm)
	h.word(MetroText.t("Меняйте мышью или стрелками. Изменения сохраняются сразу.","Use the mouse or arrows. Changes save instantly."),123.,833.,22,paper)
	for i in 2:
		var action:=DEFAULTS+i
		var box:=RESET if i==0 else CLOSE
		var tone:=warm if row==action else paper
		if row==action:u.draw_rect(box,Color(warm,.18 if down==action else .107))
		u.draw_rect(box,Color(tone,.826 if row==action else .371),false,1.32,true)
		var name:=MetroText.t("Home    По умолчанию","Home    Defaults") if i==0 else MetroText.t("Esc    Назад","Esc    Back")
		h.word(name,box.get_center().x,944.,26,tone,1)
