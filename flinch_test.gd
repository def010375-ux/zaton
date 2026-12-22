extends RefCounted

var c
var hit:Dictionary
var shots:=0
var moving:=0
var paused_at:=Vector3.ZERO
var paused_pos:=Vector3.ZERO
var frame_held:=0
var largest:=.0
var chalk:=0
var cue:=0
var target:Vector3
var key_time:=-1
var took:=[]
var max_arms:=.0
var max_head:=.0
var quiet:=false

func sound(k:String):
	if k.begins_with("shellcrack"):chalk+=1
	if k.begins_with("thump"):cue+=1

func tick(t):
	var f:int=t.frame
	var game=t.game
	var p=t.p
	var effects=game.trauma
	if f==1:
		game.sfx.event.connect(sound)
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		seed(9216)
		for j in 5:game.world.gallery.illuminate(j,true)
		var stage:=Vector3(18.,.72,-19.45)
		p.position=stage+Vector3.BACK*3.94
		c=game.spawn(0,stage,true)
		c.phase=3.271
		c.rig.breath=2.12
		c.animate(.016)
		t.tap(KEY_F)
	var brace=c.rig.brace
	var local_step:=0
	for key in [26,101,186,306]:
		if f>=key-3:
			key_time=key
			local_step+=1
	if key_time<0:return
	var time:=f-key_time
	var tag:="impact"+str(local_step)+"_"
	if time==-3:
		match local_step:
			1:target=c.rig.to_global(c.rig.warped("Head",Vector3(-.564,1.43,-.82)))
			2:target=c.rig.to_global(c.rig.warped("ForeR",Vector3(.986,.674,-.246)))
			3:target=c.rig.to_global(c.rig.warped("Head",Vector3(.104,1.566,-1.286)))
			4:target=c.rig.to_global(c.rig.warped("Head",Vector3(.0,1.497,-1.3)))
		t.face(target)
	if time==0:
		t.mouse(true)
		t.mouse(false)
		shots+=1
	if time in [-1,0,1,2,3,4,6,9,13,16,24,27,42,58]:
		t.picture(tag+str(time))
	if time==1:
		if p.hits!=local_step:
			t.done(false,"shot missed "+tag)
			return
		hit=c.zones.closest
		took.append([local_step,hit.part,hit.tissue,hit.force])
		if local_step==1 and (not hit.plate or effects.broken==0 or effects.launched or c.rig.wounds[0].w>=0.):
			t.done(false,"plate generated a soft hit")
			return
		if local_step==2 and (brace.side!=1 or effects.launched==0 or c.rig.wounds[1].w<=0.):
			t.done(false,"no right wrist response")
			return
		if c.rig.dirty or not c.rig.wound_count:
			t.done(false,"marks not applied on animation tick")
			return
	if local_step==2 and time==4:
		if effects.drops.is_empty():
			t.done(false,"no particles")
			return
		paused_at=effects.drops.front().at
		paused_pos=brace.paws[1].offset
		t.tap(KEY_ESCAPE)
	if local_step==2 and time>4 and time<=18:
		if paused_at!=effects.drops.front().at or paused_pos!=brace.paws[1].offset:
			t.done(false,"hit advanced during pause")
			return
		frame_held+=1
		if time==18:t.tap(KEY_ESCAPE)
	if local_step==2:max_arms=maxf(max_arms,brace.paws[1].offset.length())
	if local_step==3:max_head=maxf(max_head,brace.skull.offset.length())
	if brace.active:moving+=1
	if effects.beads.visible_instance_count!=effects.drops.size() or effects.drops.size()>effects.LIMIT:
		t.done(false,"drop budget")
		return
	for spring in [brace.trunk,brace.skull,brace.ribs,brace.jaw,brace.tail,brace.paws[1]]:
		var v:Vector3=spring.offset
		largest=maxf(largest,v.length())
		if not v.is_finite() or v.length()>spring.cutoff+.0001:
			t.done(false,"overdriven joint after blast")
			return
	if f==261:
		quiet=not brace.active and not effects.drops.size() and cue==2 and chalk==1
		t.tap(KEY_2)
	if f==422:
		print("IMPULSES ",took," arm ",max_arms," head ",max_head," active ",moving," worst ",largest," particles ",effects.launched," fragments ",effects.broken," mist ",effects.mist," cues ",effects.cues," fired ",shots," contacts ",brace.struck," stains ",c.rig.wound_count," pause ",frame_held)
		t.done(quiet and moved_enough() and not brace.active and effects.drops.is_empty() and effects.cues==[cue,chalk] and largest<.533 and brace.struck>=10 and game.kills==1 and chalk<=2 and cue==3 and frame_held==14,"shell, arm, head, fatal spread, limited forces and sound, paused particles")

func moved_enough()->bool:
	return max_arms>.117 and max_head>.091 and moving>115
