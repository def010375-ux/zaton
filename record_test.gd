extends RefCounted

## Toggle all three overlays while a live line and an interaction are
## pending. Equipment must keep working. Tab only borrows the full view.
var faults:=[]
var froze:=.0
var length:=.0
var scans:=0
var cached:=-1.

func fault(title:String):
	if not faults.has(title):faults.append(title)

func state(g,small:bool,off:bool):
	if g.hide_text!=off or g.story_view!=small:fault("overlay "+str(scans))
	scans+=1

func tick(t):
	var n:int=t.frame
	var g=t.game
	var p=t.p
	var a=g.dialogue
	if n==2:
		state(g,false,false)
		t.tap(KEY_F3)
		state(g,true,false)
		t.tap(KEY_F2)
		state(g,true,true)
		t.tap(KEY_F3)
		state(g,true,false)
		t.tap(KEY_F3)
		state(g,false,false)
	if n==11:t.picture("full")
	if n==22:t.tap(KEY_F3)
	if n==36:t.picture("bare")
	if n==91:
		if a.recorded[a.CALL]!=1:fault("call")
		length=g.hud.font.get_string_size(g.line,HORIZONTAL_ALIGNMENT_LEFT,-1,31).x
		if length<400. or length>1380.:fault("safe title area")
		t.picture("heard")
	if n==101:
		t.tap(KEY_ESCAPE)
		froze=g.elapsed
		cached=g.line_t
	if n==110:t.picture("menu")
	if n==116:
		if g.elapsed!=froze or g.line_t!=cached:fault("pause")
		t.tap(KEY_F2)
		state(g,true,true)
		t.tap(KEY_F2)
		state(g,true,false)
		t.tap(KEY_TAB)
		t.tap(KEY_F3)
		if not g.panel.opened:fault("settings")
		state(g,true,false)
		t.tap(KEY_ESCAPE)
		t.tap(KEY_ESCAPE)
	if n==119 or n==141:
		if g.mode!=g.PLAY or g.hide_text or not g.story_view:fault("close")
	if n==122:t.tap(KEY_F2)
	if n==133:t.picture("muted")
	if n==138:t.tap(KEY_F2)
	if n==142:t.tap(KEY_TAB)
	if n==162:
		if not g.guidance.active:fault("show path")
		t.picture("map")
	if n==171:t.mouse(true)
	if n==172:t.mouse(false)
	if n==212 and p.total_shots!=1:fault("input")
	if n==307:
		if g.guidance.active or a.recorded[a.CALL]!=1:fault("recover")
		state(g,true,false)
		p.position=Vector3(17.998,.746,-11.537)
		p.velocity=Vector3.ZERO
	if n>=307 and n<349:t.face(g.world.relay.ball())
	if n==338:
		if not g.prompt.begins_with("E    "):fault("lever")
		t.picture("available")
	if n==345:t.tap(KEY_E)
	if n==410:
		if g.stage!=g.POWER or g.line_t>.0 or g.world.lit_count!=1:fault("power")
		t.picture("pull")
	if n==601:t.picture("animal")
	if n==613:
		t.tap(KEY_F3)
		state(g,false,false)
		t.tap(KEY_F2)
		state(g,false,true)
		t.tap(KEY_F3)
		state(g,true,false)
		if g.kills or p.total_shots!=1 or g.world.lit_count!=5:fault("encounter")
		print("RECORD scans ",scans," width ",length," lamps ",g.world.lit_count," problems ",faults)
		t.done(faults.is_empty(),"clean view, interaction and speech, changing overlays during pause and combat")
