extends Node
## Opt-in frametime instrumentation for the QA driver. Never created during ordinary play.
var collector
var location:=""
var skip:=.0
var min_frames:=0
var last_stamp:=0
var ms:=PackedFloat64Array()
var warm:=PackedFloat64Array()
var calls:=PackedFloat64Array()
var triangles:=PackedFloat64Array()
var wall:=.0
var stream:FileAccess
var first:=true

func setup(driver):
	collector=driver
	if collector.out!="":
		stream=FileAccess.open(collector.out+"/frametimes.csv",FileAccess.WRITE)
		if stream:stream.store_line("view,frame,milliseconds,warmup,draws,triangles,physics,game_t,stage_t,canvas,mesh,surface,draw,specialization")
	print("SURVEY pixels=",get_viewport().get_texture().get_size()," vsync=",DisplayServer.window_get_vsync_mode()," max_fps=",Engine.max_fps," gpu=",RenderingServer.get_video_adapter_name())
	last_stamp=Time.get_ticks_usec()

func _process(_dt):
	var t:=Time.get_ticks_usec()
	var elapsed:=(t-last_stamp)*.001
	last_stamp=t
	var key:String=collector.sample_key if collector.mode=="views" else "stage_"+str(collector.game.stage)
	if key!=location:
		close_sample()
		location=key
		skip=521. if collector.mode=="views" else (1041. if first else .0)
		wall=0.
		first=false
	if location=="":return
	wall+=elapsed
	var c:=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris:=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var warming:=skip>0.
	if warming:
		skip-=elapsed
		warm.append(elapsed)
	else:
		ms.append(elapsed)
		calls.append(c)
		triangles.append(tris)
	if stream:
		stream.store_csv_line(PackedStringArray([location,str(Engine.get_frames_drawn()),"%.3f"%elapsed,str(int(warming)),str(int(c)),str(int(tris)),
			str(collector.frame),"%.4f"%collector.game.elapsed,"%.4f"%collector.game.stage_t,
			str(int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS))),
			str(int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))),
			str(int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE))),
			str(int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))),
			str(int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)))]))

func sample(a:PackedFloat64Array,q:float)->float:
	return a[roundi(clampf(q,.0,1.)*(a.size()-1))] if a.size()>0 else 0.

func close_sample():
	if location!="" and not ms.is_empty():
		ms.sort()
		warm.sort()
		triangles.sort()
		calls.sort()
		var total:=.0
		var slower:=0
		for v in ms:
			total+=v
			if v>16.667:slower+=1
		print("BENCH %s n=%d fps=%.2f median=%.3f p95=%.3f p99=%.3f max=%.3f over=%.2f%% warmmax=%.3f calls=%d tris=%d"%[location,ms.size(),ms.size()*1000./total,sample(ms,.50),sample(ms,.95),sample(ms,.99),sample(ms,1.),100.*slower/ms.size(),sample(warm,1.),int(sample(calls,.5)),int(sample(triangles,.5))])
	if stream: stream.flush()
	ms.clear()
	warm.clear()
	triangles.clear()
	calls.clear()

func finish():
	close_sample()
	location=""
	set_process(false)
	if stream:stream.close()
