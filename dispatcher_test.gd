extends RefCounted

var problems:=[]
var first:=.0
var focus:=.0
var stopped:=Vector3.ZERO
var controls:=0
var seen:=0
var calls:=0
var touched:=-1
var replay:=false
var frozen:=.0
var count:=0

func fault(key:String):
	if not problems.has(key):problems.append(key)

func motion(g,point:Vector2):
	var e:=InputEventMouseMotion.new()
	e.position=point
	e.screen_relative=Vector2(11.,5.)
	g._input(e)

func click(g,point:Vector2,down:bool):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.position=point
	g._input(e)

func screen(t):
	var g=t.game
	var p=t.p
	var i:int=t.frame
	var m=g.dispatch
	var keys:Array=m.ROWS
	var open:Vector2=m.row_area(m.RESUME).get_center()
	if i==10:
		if m.stop_index(g)!=0:fault("station")
		var pos:Vector3=p.position
		var journey:=[Vector3(18,.72,-11.3),Vector3(43,7.77,-80),Vector3(30,7.82,-119.),Vector3(30,7.77,-140.)]
		for k in 4:
			p.position=journey[k]
			if m.stop_index(g)!=k+1:fault("stop "+str(k))
		p.position=pos
		if t.trace_preset in ["court","sun"]:
			var dock:bool=t.trace_preset=="sun"
			g.set_stage(g.RIVER if dock else g.COURT)
			g.wave=4
			g.objective="Подайте красный сигнал на конце настила" if dock else "Дойдите до причала у моста"
			g.elapsed=281.37 if dock else 81.51
			p.position=Vector3(30.,7.78,-132.84) if dock else Vector3(44.,7.78,-64.58)
			p.velocity=Vector3.ZERO
	if i==29:
		t.tap(KEY_ESCAPE)
		frozen=g.elapsed
		stopped=p.position
		if g.mode!=g.PAUSE or not g.get_tree().paused:fault("pause")
		if not m.active(m.RESUME):fault("default")
	if i>=30 and i<126:
		if not g.get_tree().paused or p.position!=stopped or g.elapsed!=frozen:fault("time")
		if i==41:t.picture("menu")
		if i==45:t.tap(KEY_UP)
		if i==46 and not m.active(m.LEAVE):fault("wrap")
		if i==47:t.tap(KEY_DOWN)
		if i==48 and not m.active(m.RESUME):fault("wrap back")
		if i==49:
			for n in keys.size():
				var box:Rect2=m.row_area(keys[n])
				motion(g,box.get_center())
				if m.hover!=keys[n] or not m.active(keys[n]):fault("hover")
				controls+=1
				click(g,box.get_center(),true)
				motion(g,Vector2(833.,818.))
				click(g,Vector2(833.,818.),false)
				if m.pressed!=-1 or g.restarting or g.mode!=g.PAUSE:fault("drag")
		if i==53:
			var reset:Vector2=m.row_area(m.START).get_center()
			motion(g,reset)
			click(g,reset,true)
		if i==61:t.picture("down")
		if i==65:
			g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			if m.pressed!=-1:fault("focus")
			click(g,m.row_area(m.START).get_center(),false)
			if g.restarting:fault("stray click")
		if i==76:
			motion(g,open)
			click(g,open,true)
		if i==89:t.picture("touch")
		if i==99:
			motion(g,m.row_area(m.SCREEN).get_center())
			click(g,m.row_area(m.SCREEN).get_center(),false)
		if i==110:t.picture("display")
		if i==120:click(g,open,true)
	if i==126:click(g,open,false)
	if i==131:
		if g.mode!=g.PLAY or g.get_tree().paused or g.elapsed<=frozen:fault("play")
		if p.primary or p.press or p.total_shots!=0 or p.look!=Vector2.ZERO:fault("leaked button")
		t.picture("resumed")
	if i==135:t.tap(KEY_F2)
	if i==138:
		if not g.hide_text:fault("clean view")
		t.picture("bare")
	if i==139:
		t.tap(KEY_ESCAPE)
		t.tap(KEY_ENTER)
		if g.mode!=g.PLAY:fault("enter")
	if i==141:t.tap(KEY_TAB)
	if i==152:
		if not g.guidance.active or not g.hide_text:fault("peek")
		t.picture("peek")
	if i==157:
		g.kills=4
		g.elapsed=281.36
		p.total_shots=35
		if t.trace_preset in ["court","sun"]:
			g.finish()
		else:g.die()
	if i>=158 and i<=271:
		var list:Array=m.END_BUTTONS if g.mode==g.END else m.LOST_BUTTONS
		if i==163:
			if g.hide_text:fault("reveal prompt")
			for rect in list:
				if m.hit(g,rect.get_center())!=-1:fault("too early")
		if i==225:
			for j in 2:
				motion(g,list[j].get_center())
				var expected:int=m.START if j==0 else m.LEAVE
				if m.hover!=expected:fault("end buttons")
				else:seen+=1
		if i==236:t.picture("quit")
		if i==242:motion(g,list[0].get_center())
		if i==266:t.picture("again")
	if i==269 and g.mode==g.END:t.tap(KEY_F2)
	if i==278 and g.mode==g.END:
		t.picture("bow")
		if m.hit(g,m.END_BUTTONS[1].get_center())!=-1 or not g.hide_text:fault("exit still active")
	if i==284 and g.mode==g.END:t.tap(KEY_F2)
	if i==285:
		if g.hide_text:fault("end controls recovery")
		print("DISPATCH stopped ",frozen," menu ",controls," finish ",seen," faults ",problems)
		t.done(problems.is_empty() and controls==keys.size() and seen==2,"navigation, elapsed time, hover, release, loss of focus and click regions")


func check_transition(t):
	var game=t.game
	var p=t.p
	var i:int=t.frame
	var m=game.dispatch
	if Engine.has_meta("menu_replay"):
		var before:int=Engine.get_meta("menu_replay")
		if i<8:return
		var active:bool=game.mode==game.PLAY and not game.hide_text and not game.get_tree().paused
		var fresh:bool=game.get_instance_id()!=before and p.total_shots==0 and p.position.z>9.671 and not p.primary
		Engine.remove_meta("menu_replay")
		t.done(active and fresh and p.hp==100. and m.pressed==-1,"restart on mouse release")
		return
	if i==10:
		game.kills=3
		game.elapsed=15.4
		p.total_shots=12
		match t.trace_preset:
			"click_pause":t.tap(KEY_ESCAPE)
			"click_end":game.finish()
			"click_death":game.die()
	if i==123:
		var region:Rect2=m.row_area(m.START)
		if game.mode==game.END:region=m.END_BUTTONS[0]
		if game.mode==game.DEATH:region=m.LOST_BUTTONS[0]
		var point:=region.get_center()
		motion(game,point)
		click(game,point,true)
		if game.restarting or m.pressed!=m.START:
			t.done(false,"restart on press")
			return
		Engine.set_meta("menu_replay",game.get_instance_id())
		click(game,point,false)
		if not game.restarting:t.done(false,"restart ignored")
	if i>=140:t.done(false,"fresh scene not reached")

func tick(t):
	if t.trace_preset.begins_with("click_"):check_transition(t)
	else:screen(t)
