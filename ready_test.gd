extends RefCounted

## Each trial starts from the actual ready state. Break the gesture at
## different phases and check the first frame of the requested action.
const Cuff=preload("res://cuff_test.gd")
const TASK:=[&"fire",&"aim",&"run",&"swap",&"load",&"hurt",&"stop",&"melee"]
const TIMES:=[.378,.732,1.119,1.367,1.603,1.889,2.218,2.671]
var index:=0
var beat:=0
var gun:=0
var mark:=0
var cmd:=&""
var hits:=0
var begun:=0
var reasons:=[]
var aimed:=0
var fired:=0
var delay:=0
var arms:=0
var num:=0
var cuff=Cuff.new()
var sample:=false
var old_hp:=.0
var before:=0
var turns:=[]
var shoot_only:=false

func fault(key:String):
	var text:="%d %s %s"%[gun,cmd,key]
	if not reasons.has(text):reasons.append(text)

func interrupt(t):
	var p=t.p
	var v=p.arms.view
	if not v.active or v.time<.21:fault("never raised")
	else:begun+=1
	if v.release>.86:arms+=1
	if v.profile>.75:hits+=1
	old_hp=p.hp
	num=p.total_shots
	before=p.shove.efforts
	turns.append(snappedf(v.time,.001))
	match cmd:
		&"fire":t.mouse(true)
		&"aim":t.sight(true)
		&"run":
			t.key(KEY_SHIFT,true)
			t.key(KEY_W,true)
		&"swap":t.tap(KEY_1+(gun+1)%3)
		&"load":t.tap(KEY_R)
		&"hurt":p.take_damage(7.,p.position+Vector3.RIGHT)
		&"stop":t.tap(KEY_G)
		&"melee":t.tap(KEY_V)

func observe(t,s:int):
	var p=t.p
	var a=p.arms
	var v=a.view
	if v.active:delay=maxi(delay,s)
	if s==1:
		match cmd:
			&"fire":
				t.mouse(false)
				if p.total_shots!=num+1 or v.active:fault("lost trigger")
				elif not a.firelight.source.visible:fault("flash")
				else:fired+=1
			&"aim":
				if not p.aim:fault("missed aim")
			&"run":
				if not p.sprint:fault("missed sprint")
			&"swap":
				if p.weapon==gun or v.active:fault("switch")
			&"load":
				if p.reload_time<=.0:fault("reload")
			&"hurt":
				if p.hp>=old_hp:fault("damage")
			&"melee":
				if p.shove.efforts!=before+1:fault("missed shove")
	if s==14:
		if v.active or v.release>.0001 or v.weight>.0001:fault("slow")
		for item in v.cases:
			if item[1].get_blend_shape_value(item[2])>.002:fault("fingers")
		if cmd==&"aim":
			if p.zoom<.9994:fault("sight")
			else:aimed+=1
			t.sight(false)
		if cmd==&"run":
			t.key(KEY_W,false)
			t.key(KEY_SHIFT,false)
	if s in [1,6,14] and cmd in [&"fire",&"load",&"aim"]:t.picture("reset%d_%s_%d"%[gun,cmd,s])

func tick(t):
	var n:int=t.frame
	var p=t.p
	var v=p.arms.view
	if n==1:
		shoot_only=t.trace_preset.contains("fire")
		sample=t.trace_preset.contains("reverse")
		seed(921571)
	if index==24:
		print("CANCELLED ",begun," gestures, shots ",fired," aim ",aimed," peak ",delay," wrist ",arms," profile ",hits," times ",turns," issues ",reasons)
		if not shoot_only and aimed!=3:fault("aim total")
		var result:bool=v.starts==24 and v.cancelled==24 and begun==24 and fired==(24 if shoot_only else 3)
		t.done(result and cuff.report() and reasons.is_empty() and arms>=3 and hits>=5,"interrupt from wrist and weapon")
		return
	gun=floori(index/8.)
	var k:=index%8
	if beat==0:
		t.tap(KEY_1+gun)
		p.ammo[gun]=p.CAPACITY[gun]-1
		p.reserve[gun]=54
		cmd=&"fire" if shoot_only else TASK[k]
		var at:=posmod((7-k if sample else k)+gun*3,8)
		mark=43+roundi(TIMES[at]*60./v.TEMPO[gun])
	if beat==43:t.tap(KEY_G)
	if beat>43:cuff.sample(p,n)
	if beat==mark:
		interrupt(t)
	elif beat>mark:
		var s:=beat-mark
		observe(t,s)
		if s>=44 and p.shot_time<=.0 and p.reload_time<=.0 and not p.shove.moving and p.equip_time<=.0:
			if cmd==&"load" and p.ammo[gun]!=p.CAPACITY[gun]:fault("failed load")
			if cmd==&"fire" and p.total_shots!=num+(3 if gun==2 else 1):fault("lost burst")
			index+=1
			beat=0
			return
	beat+=1
