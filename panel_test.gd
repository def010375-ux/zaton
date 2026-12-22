extends RefCounted

var issues:=[]
var moving:=.0
var tilt:=.0
var held:=.0
var origin:=Vector3.ZERO
var angles:=.0
var chosen:=0
var clock:=.0
var taps:=0
var min_res:=1.
var max_bias:=.0

func fault(key:String):
	if not issues.has(key):issues.append(key)

func motion(g,point:Vector2):
	var e:=InputEventMouseMotion.new()
	e.position=point
	e.screen_relative=Vector2(1.,.0)
	g._input(e)

func press(g,point:Vector2,down:bool,button:=MOUSE_BUTTON_LEFT):
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=down
	e.position=point
	g._input(e)
	taps+=1

func click(g,point:Vector2):
	motion(g,point)
	press(g,point,true)
	press(g,point,false)

func ray(box:Rect2,f:float)->Vector2:
	return Vector2(box.position.x+box.size.x*f,box.get_center().y)

func codec(g,menu):
	var text:String=menu.as_text()
	var old:Array=menu.value.duplicate()
	menu.load_values({"mouse":-971,"bob":797,"level":"quiet","auto_look":false,"render_scale":74,"exposure":143.47,"ghost":124})
	if menu.value!=[20,old[1],old[2],145,100,75,old[6]]:fault("clamp")
	menu.load_values(null)
	menu.load_values([])
	menu.load_values({"mouse":INF,"bob":NAN})
	if menu.value[0]!=20 or menu.value[4]!=100:fault("invalid")
	menu.load_values(JSON.parse_string(text))
	if menu.value!=old:fault("round trip")
	menu.apply(g)

func tick(t):
	var g=t.game
	var p=t.p
	var i:int=t.frame
	var d=g.dispatch
	var s=g.panel
	var scaled:Rect2=s.strip(s.SLIDER,s.SCALE)
	var lit:Rect2=s.strip(s.SLIDER,s.LIGHT)
	var sound:Rect2=s.strip(s.SLIDER,s.LEVEL)
	var speech:Rect2=s.strip(s.SLIDER,s.DIALOGUE)
	var dip:Rect2=s.strip(s.SLIDER,s.BOB)
	if i==2:
		if s.value!=s.FACTORY or s.opened or s.dirty:fault("defaults")
		if t.trace_preset=="deck":
			g.set_stage(g.RIVER)
			g.wave=4
			p.position=Vector3(30.767,7.839,-125.783)
			p.pitch=.016
		if t.trace_preset=="gallery":
			p.position=Vector3(18.,.743,-11.35)
			p.pitch=.0
	if i==26:
		t.tap(KEY_ESCAPE)
		origin=p.position
		clock=g.elapsed
		click(g,d.row_area(d.OPTIONS).get_center())
	if i==27 and (not s.opened or g.mode!=g.PAUSE):fault("open by mouse")
	if i==38:t.picture("layout")
	if i>29 and i<180 and (g.elapsed!=clock or p.position!=origin or g.restarting):fault("pause")
	if i==42:
		codec(g,s)
		t.tap(KEY_RIGHT)
		t.tap(KEY_RIGHT)
		press(g,s.SLIDER.get_center(),true,MOUSE_BUTTON_WHEEL_UP)
		if not is_equal_approx(g.sensitivity,1.15):fault("sensitivity")
		press(g,ray(sound,.47),true)
		motion(g,ray(sound,-.317))
		if not AudioServer.is_bus_mute(0):fault("mute")
		press(g,ray(sound,.5),false)
		if AudioServer.is_bus_mute(0) or absf(AudioServer.get_bus_volume_db(0)+12.041)>.017:fault("master")
	if i==43:
		click(g,ray(speech,.0))
		if s.value[s.DIALOGUE]!=0 or g.dialogue.gain> -78. or AudioServer.is_bus_mute(0):fault("dialogue mute")
		press(g,ray(speech,.42),true)
		motion(g,ray(speech,.89))
		press(g,ray(speech,1.),false)
		if s.value[s.DIALOGUE]!=125 or absf(g.dialogue.gain-1.9382)>.043:fault("dialogue level")
		t.picture("voice")
	if i==44:
		click(g,ray(dip,.0))
		if not is_zero_approx(s.sway):fault("sway")
		press(g,ray(lit,.91),true)
		motion(g,ray(lit,.832))
	if i==61:t.picture("light")
	if i==66:
		if s.drag!=s.LIGHT or absf(g.world.env.tonemap_exposure-1.55)>.001:fault("bright preview")
		motion(g,ray(lit,.01))
	if i==79:t.picture("shade")
	if i==81:
		press(g,ray(lit,.55),false)
		if s.value[s.LIGHT]!=125 or s.dirty:fault("light commit")
		click(g,ray(scaled,.37))
		min_res=g.get_viewport().scaling_3d_scale
		if absf(min_res-.75)>.002:fault("scaling")
	if i==102:t.picture("resolution")
	if i==109:
		var old:bool=s.look
		click(g,s.strip(s.SCREEN,s.PILOT).get_center())
		if s.command:
			if s.look:fault("manual override")
		elif old==s.look:fault("automatic glance")
		t.tap(KEY_R)
		t.tap(KEY_Q)
		if g.restarting or not s.opened or g.mode!=g.PAUSE:fault("shortcuts")
		press(g,ray(lit,.53),true)
		g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		motion(g,ray(lit,.921))
		press(g,ray(lit,.921),false)
		if s.drag!=-1 or s.value[s.LIGHT]>130:fault("drag cancellation")
	if i==115:
		t.tap(KEY_ESCAPE)
		if g.mode!=g.PAUSE or s.opened:fault("back")
		t.tap(KEY_TAB)
		if not s.opened:fault("tab")
		t.tap(KEY_UP)
		if s.row!=s.BACK:fault("wrap")
		t.tap(KEY_UP)
		t.tap(KEY_ENTER)
		if s.value!=s.FACTORY or g.sensitivity!=1. or s.sway!=1.:fault("defaults button")
		if not is_equal_approx(g.get_viewport().scaling_3d_scale,1.):fault("scale reset")
	if i==125:
		press(g,ray(sound,.79),true)
		press(g,ray(sound,.79),false)
		click(g,s.RESET.get_center())
		if s.value[s.LEVEL]!=100:fault("defaults mouse")
		t.tap(KEY_DOWN)
		t.tap(KEY_DOWN)
		for j in 10:t.tap(KEY_RIGHT)
		click(g,ray(dip,.0))
		click(g,s.CLOSE.get_center())
		if s.opened or g.mode!=g.PAUSE:fault("click back")
		if not is_equal_approx(g.sensitivity,1.5):fault("precision")
	if i==129:t.picture("return")
	if i==181:
		t.tap(KEY_ESCAPE)
		angles=p.rotation.y
		var e:=InputEventMouseMotion.new()
		e.screen_relative=Vector2(103.,.0)
		e.relative=e.screen_relative
		g._input(e)
		t.key(KEY_W,true)
	if i==183:
		if absf(p.rotation.y-(angles-103.*1.5*p.SENSITIVITY))>.0005:fault("angle")
		if p.primary or p.total_shots!=0:fault("fire leak")
	if i>188 and i<216:
		max_bias=maxf(max_bias,absf(p.head.position.y-1.63))
		moving=maxf(moving,p.motion)
	if i==217:
		t.key(KEY_W,false)
		if max_bias>.0002 or moving<.39:fault("still view")
		t.tap(KEY_ESCAPE)
		t.tap(KEY_TAB)
		t.tap(KEY_HOME)
		t.tap(KEY_ESCAPE)
		t.tap(KEY_ESCAPE)
		if s.value!=s.FACTORY or s.opened or g.mode!=g.PLAY:fault("home")
	if i==225:
		print("SETTINGS taps ",taps," move ",moving," bob ",max_bias," scale ",min_res," faults ",issues)
		t.done(issues.is_empty(),"preview, sound, resolution, settings, movement and clean resume")
