extends CanvasLayer

var game
var rim=preload("res://bruise.gd").new()
var ui:Control
var font:Font
const INK=Color("090e12c4")
const PALE=Color("ece7d9")
const HONEY=Color("ffbf64")
const RED=Color("e0563b")
const CENTER=Vector2(960,540)
const FULL=Rect2(0,0,1920,1080)

func setup(context):
	game=context
	add_child(rim)
	rim.setup(context)
	ui=Control.new()
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	font=ThemeDB.fallback_font
	ui.draw.connect(paint)

func _process(_dt):
	if ui: ui.queue_redraw()

func word(text:String,x:float,y:float,size:int,col:=PALE,align:=0):
	var p:=Vector2(x,y)
	if align!=0:
		p.x-=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*(.5 if align==1 else 1.0)
	ui.draw_string_outline(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(0,0,0,col.a*.56))
	ui.draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)


func caption(y:float):
	if game.line_t<=.0:return
	var alpha:=smoothstep(.0,.154,game.line_t)
	var fade:=smoothstep(.0,.092,game.elapsed-game.dialogue.received)
	alpha*=fade
	if alpha<=.001:return
	var size:=31
	var length:=font.get_string_size(game.line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var left:=960.-length*.5-21.
	var right:=960.+length*.5+21.
	var ink:=Color(.025,.038,.045,.528*alpha)
	var clear:=Color(ink,.0)
	var top:=y-37.
	ui.draw_rect(Rect2(left,top,right-left,53.),ink)
	game.dispatch.gradient(ui,left-67.,left,clear,ink,top,top+53.)
	game.dispatch.gradient(ui,right,right+67.,ink,clear,top,top+53.)
	word(game.line,960.,y,size,Color(PALE,alpha),1)

func action_hint(label:String,y:float,alpha:float):
	var press:=label.begins_with("E    ")
	var text:=label.trim_prefix("E    ")
	var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
	var edge:=960.-.5*(width+(56. if press else .0))
	var ink:=Color(.025,.038,.045,.667*alpha)
	var clear:=Color(ink,.0)
	var pale:=Color(PALE,alpha)
	var honey:=Color(HONEY,alpha)
	ui.draw_rect(Rect2(edge-13.,y-28.,1946.-edge*2.,56.),ink)
	game.dispatch.gradient(ui,edge-63.,edge-13.,clear,ink,y-28.,y+28.)
	game.dispatch.gradient(ui,1933.-edge,1983.-edge,ink,clear,y-28.,y+28.)
	if press:
		ui.draw_rect(Rect2(edge,y-19.,38.,38.),honey,false,1.52,true)
		word("E",edge+19.,y+9.,23,honey,1)
		edge+=56.
	word(text,edge,y+9.,25,pale)

func quiet(p):
	var reading:bool=p.arms.letter.active or p.arms.fare.active or p.arms.promise.active
	var answering:float=p.arms.answer.display
	var y:=974.
	if answering>.02:
		action_hint(MetroText.t("E    Помахать в ответ","E    Wave back"),968.,answering)
		y=895.
	elif game.prompt!="" and not p.shove.moving:
		action_hint(game.prompt,997. if reading else 777.,1.)
		if reading:y=909.
	caption(y)

func paint():
	var p=game.player
	if game.mode==game.PLAY:
		if game.boarding.active:
			if game.boarding.fade>.0:ui.draw_rect(FULL,Color(.012,.017,.024,game.boarding.fade))
			if game.line_t>0 and not game.hide_text:
				if game.story_view:caption(934.)
				else:word(game.line,960,934,29,PALE,1)
			return
		if game.hide_text and not game.guidance.active:return
		if game.guidance.active:game.guidance.draw(self)
		elif game.story_view:
			quiet(p)
			return
		if p.arms.answer.display>.02:
			var a:float=p.arms.answer.display
			var black:=Color(INK,a*.79)
			ui.draw_rect(Rect2(781,949,358,57),black)
			ui.draw_rect(Rect2(794,958,38,38),Color(HONEY,a),false,1.31)
			word("E",813,986,24,Color(HONEY,a),1)
			word(MetroText.t("Помахать в ответ","Wave back"),979,986,25,Color(PALE,a),1)
		if p.at_rest>.783 or p.arms.answer.active:
			if game.boarding.ready:
				if game.prompt!="":
					ui.draw_rect(Rect2(731,758,458,62),INK)
					word(game.prompt,960,799,27,HONEY,1)
				elif game.objective_t>0 and not game.guidance.active:word("◆   "+game.guidance.objective(game),74,96,26,HONEY)
			if game.line_t>0:word(game.line,960,926,29,PALE,1)
			return
		var radius:float=(7.0 if p.weapon!=1 else 26.0)+p.kick*185.0
		if p.reload_time<=0 and not game.busy and p.at_rest<.161 and p.arms.view.weight<.079:
			ui.draw_circle(CENTER,3.8,INK)
			ui.draw_circle(CENTER,1.96,PALE)
			for i in 4:
				var v:=Vector2.from_angle(PI*.5*i)
				if p.zoom<.88 and not p.shove.moving:
					ui.draw_line(CENTER+v*radius,CENTER+v*(radius+6),Color(1,1,1,.75),1.82,true)
				if game.hit_time>0:
					v=v.rotated(PI*.25)
					ui.draw_line(CENTER+v*9,CENTER+v*19,HONEY,2.4,true)
		var hp:float=p.hp*.01
		ui.draw_rect(Rect2(73,993,152,8),INK)
		ui.draw_rect(Rect2(73,993,152*hp,8),PALE if hp>.39 else RED)
		word("+   %d"%ceili(p.hp),72,979,25,PALE if hp>.39 else RED)
		word("%02d"%p.ammo[p.weapon],1770,1007,48,PALE if p.ammo[p.weapon]>0 else RED,2)
		word(" / %02d"%p.reserve[p.weapon],1848,1005,25,PALE,2)
		word(p.NAMES[p.weapon],1846,947,17,HONEY,2)
		if p.reload_time>0:
			ui.draw_arc(CENTER,19,-PI/2,-PI/2+TAU*p.reload_fraction(),40,PALE,3.0,true)
		elif p.ammo[p.weapon]==0 and not p.shove.moving and not game.busy:
			var helper:=empty_advice(p)
			if not helper.is_empty():word(helper,960,647,24,HONEY,1)
		if game.prompt!="" and not p.shove.moving:
			var yy:=984. if p.arms.letter.active or p.arms.fare.active or p.arms.promise.active else 734.
			ui.draw_rect(Rect2(743,yy,434,62),INK)
			word(game.prompt,960,yy+40.,27,HONEY,1)
		if game.objective_t>0 and not game.guidance.active:
			word("◆   "+game.guidance.objective(game),74,96,26,HONEY)
		if game.line_t>0:
			var reading:bool=p.arms.letter.active or p.arms.fare.active or p.arms.promise.active
			var baseline:=926. if reading or p.arms.answer.display>.02 else 1024.
			word(game.line,960,baseline,29,PALE,1)
	elif game.mode==game.END:
		homeward(p)
	elif game.mode==game.PAUSE:game.dispatch.pause(self)
	else:game.dispatch.death(self)

func empty_advice(p)->String:
	if p.reserve[p.weapon]>0:return MetroText.t("R    Перезарядить","R    Reload")
	var slots:=PackedStringArray()
	for i in 3:
		if p.reserve[i]+p.ammo[i]>0:slots.append(str(i+1))
	var hand:=MetroText.t("V    Удар оружием","V    Melee strike") if game.stage!=game.RESCUE else ""
	if slots.is_empty():return hand
	var guns:="  /  ".join(slots)+MetroText.t("    Сменить оружие","    Switch weapon")
	return guns+"       "+hand if hand else guns

func home_key(key:String,caption:String,x:float,size:float,alpha:float):
	var item:=0 if key=="R" else 1
	var menu=game.dispatch
	var id:int=menu.START if item==0 else menu.LEAVE
	if menu.active(id):
		var area:Rect2=menu.END_BUTTONS[item]
		ui.draw_rect(area,Color(.055,.041,.017,.527*alpha))
		ui.draw_rect(area,Color(HONEY,(.921 if menu.pressed==id else .517)*alpha),false,1.316,true)
	ui.draw_rect(Rect2(x,966,size,44),Color(.051,.046,.039,.461*alpha))
	ui.draw_rect(Rect2(x,966,size,44),Color(HONEY,.856*alpha),false,1.31,true)
	word(key,x+size*.5,996,23,Color(HONEY,alpha),1)
	word(caption,x+size+15,996,25,Color(PALE,alpha))

func homeward(p):
	var t:float=game.state_t
	var reveal:=smoothstep(.172,1.271,t)
	if reveal<1.:ui.draw_rect(FULL,Color(.012,.017,.024,1.-reveal))
	var actions:=smoothstep(.464,.911,t)
	if actions<.001 or game.hide_text:return
	var caption:=smoothstep(.741,1.924,t)*(1.-smoothstep(17.68,22.58,t))
	var keys:=actions*(1.-.226*smoothstep(18.,23.,t))
	var area:=PackedVector2Array([Vector2(0,751),Vector2(1920,784),Vector2(1920,1080),Vector2(0,1080)])
	var clear:=Color(.017,.022,.024,.0)
	var shadow:=Color(.017,.022,.024,.749*caption)
	ui.draw_polygon(area,PackedColorArray([clear,clear,Color(.017,.022,.024,keys*.783),shadow]))
	if caption>.001:
		word(MetroText.t("Н А   Б О Р Т У","O N   B O A R D"),74,887,44,Color(HONEY,caption))
		word(MetroText.t("Затон остался за кормой.","Zaton fades into the distance."),76,940,30,Color(PALE,caption))
		var stats:=MetroText.t("Время   %02d:%02d       Мутанты   %d       Выстрелы   %d","Time   %02d:%02d       Mutants   %d       Shots   %d")%[int(game.elapsed)/60,int(game.elapsed)%60,game.kills,p.total_shots]
		word(stats,76,998,23,Color(PALE,caption*.841))
		if p.arms.fare.taken:
			var width:=font.get_string_size(stats,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
			ui.draw_line(Vector2(111+width,978),Vector2(111+width,1001),Color(HONEY,caption*.667),1.31)
			word(MetroText.t("Счастливый билет   •   705 426","Lucky ticket   •   705 426"),149+width,998,23,Color(HONEY,caption))
	home_key("R",MetroText.t("Сыграть ещё раз","Play again"),1353,45.,keys)
	home_key("Esc",MetroText.t("Выйти","Quit"),1676,65.,keys)

