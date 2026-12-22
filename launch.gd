extends Node

## Main scene stays resident through the loading plate. The large dependency
## tree loads on a worker. All scene changes are made on the main thread.
const TITLE=preload("res://beacon.png")
const GAME="res://main.gd"
const RESOURCES_SHARE:=.346
var jobs:=[]
var previous_limit:=0
var layer:CanvasLayer
var plate:Control
var session
var headless:=false
var marks:=[]
var segment:=-1
var ready_at:=.0
var broken:=false
var first_stamp:=0
var stamp:=0
var shots:=""
var debug:=false
var delivered:=false

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	first_stamp=Time.get_ticks_msec()
	stamp=first_stamp
	var args:=OS.get_cmdline_user_args()
	headless=DisplayServer.get_name()=="headless"
	debug=args.has("--qa") and (args.has("--frame-profile") or args.has("--launch-shots"))
	if not headless:
		get_tree().paused=true
		previous_limit=Engine.max_fps
		if previous_limit==0 or previous_limit>90:Engine.max_fps=90
		layer=CanvasLayer.new()
		layer.layer=121
		add_child(layer)
		plate=Control.new()
		layer.add_child(plate)
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
		plate.draw.connect(render)
		if debug and args.has("--launch-shots"):
			for a in args:
				if a.begins_with("--out="):
					shots=a.trim_prefix("--out=").replace("\\","/").trim_suffix("/")
					DirAccess.make_dir_recursive_absolute(shots)
		if ResourceLoader.load_threaded_request(GAME)!=OK:failure()
	else:
		create_session(load(GAME))
		if not broken:
			while segment<jobs.size():build_piece()
			deliver()

func failure():
	broken=true
	push_error(MetroText.t("Не удалось загрузить игровой уровень.","Failed to load the level."))
	if headless or OS.get_cmdline_user_args().has("--qa"):get_tree().quit(1)
	else:plate.queue_redraw()
	set_process(false)

func create_session(loaded):
	if not loaded or not loaded.can_instantiate():
		failure()
		return
	session=loaded.new()
	session.name=MetroText.t("Затон","Zaton")
	session.start_stamp=first_stamp
	add_child(session)
	jobs=session.loading_steps(not headless)
	segment=0
	measure("resources")

func build_piece():
	var build:Callable=jobs[segment][0]
	build.call()
	measure(build.get_method())
	ready_at=jobs[segment][1]
	segment+=1

func measure(piece:String):
	if not debug:return
	var now:=Time.get_ticks_msec()
	print("BUILDING ",piece," at=",now-first_stamp," delta=",now-stamp," mesh=",Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)," surface=",Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)," specialization=",Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))
	stamp=now

func _process(_delta):
	if broken or delivered:return
	if segment==-1:
		var status:=ResourceLoader.load_threaded_get_status(GAME,marks)
		if status==ResourceLoader.THREAD_LOAD_FAILED or status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			failure()
			return
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			create_session(ResourceLoader.load_threaded_get(GAME))
			ready_at=RESOURCES_SHARE
		elif not marks.is_empty():ready_at=maxf(ready_at,float(marks[0])*RESOURCES_SHARE)
	elif segment<jobs.size():
		build_piece()
		if shots!="" and segment in [1,6,9,17,18,19,20,21,22,23]:capture(segment)
	else:
		deliver()
		return
	plate.queue_redraw()

func deliver():
	delivered=true
	jobs.clear()
	if layer:
		Engine.max_fps=previous_limit
		layer.visible=false
		layer.queue_free()
	set_process(false)
	set_process_input(false)
	get_tree().paused=false
	session.begin()
	measure("live")

func _input(e):
	if delivered or not e is InputEventKey or not e.pressed or e.echo:return
	var key=e.physical_keycode if e.physical_keycode!=0 else e.keycode
	if broken and key==KEY_ESCAPE:get_tree().quit()
	if key==KEY_F11 or (key==KEY_ENTER and e.alt_pressed):
		var window:=get_window()
		window.mode=Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func capture(index:int):
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if img:img.save_png(shots+"/boot%02d.png"%index)

func render():
	plate.draw_texture_rect(TITLE,Rect2(0,0,1920,1080),false)
	if broken:
		plate.draw_string(ThemeDB.fallback_font,Vector2(350,894),MetroText.t("Не удалось открыть уровень.    Esc    Выйти","Could not open level.    Esc    Quit"),HORIZONTAL_ALIGNMENT_CENTER,1220,24,Color("f9d195"))
		return
	var y:=881.
	var from:=Vector2(762.,y)
	var to:=Vector2(1158.,y)
	var head:=from.lerp(to,ready_at)
	var ember:=Color("dc7b38")
	var oil:=Color("445153")
	var lit:=Color("ffcc82")
	plate.draw_line(from,to,oil,1.27,true)
	plate.draw_line(from,head,ember,2.,true)
	for i in 37:
		var a:=from.lerp(to,i/36.)
		var h:=Vector2.DOWN*(5 if i%6==0 else 2)
		plate.draw_line(a-h,a+h,lit if a.x<=head.x else oil,1.33,true)
	var pulse:=sin(Time.get_ticks_msec()*.005)
	for i in 10:
		plate.draw_circle(head,(29.-2.36*i)*(1.+pulse*.12),Color(ember,(.009+.0037*i)*(1.+pulse*.26)),true,-1.,true)
	plate.draw_circle(head,3.8,lit,true,-1.,true)
	plate.draw_circle(head,2.4,Color("fff1c0"),true,-1.,true)
