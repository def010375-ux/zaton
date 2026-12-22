extends RefCounted

## Allow a miss, then a pair of swipes with a bite in between. Check the
## acoustic events on their actual frames and the return to a quiet scene.
const TURN:=124
var scene:=-1
var c
var tag:=""
var wet:=false
var home:=Vector3.ZERO
var impacts:=0
var heard:={}
var bad:=[]
var caught:=0
var missed:=0
var crest:=.0
var rate:=.0
var last:=.0
var first_beat:=-1
var held:=Vector4.ZERO
var held_beats:=0
var min_beat:=1000
var max_beat:=0
var last_hit:=0
var last_count:=0
var silence:=0
var flyby:=false
var flickers:=0

func note(key:String):
	for group in ["rush","thud","seam","gasp","heart","lungs"]:
		if key.begins_with(group):
			heard[group]=heard.get(group,0)+1
			break

func release(t):
	if not c:return
	t.game.enemies.erase(c)
	c.queue_free()
	c=null

func setup(t):
	release(t)
	var p=t.p
	scene+=1
	last_hit=impacts
	p.velocity=Vector3.ZERO
	p.position=home
	p.pitch=-.106
	p.rotation.y=.0
	t.key(KEY_S,false)
	var k:=1 if scene==2 else 0
	if "teeth" in t.trace_preset and scene==0:k=1
	c=t.game.spawn(k,home+Vector3.FORWARD*(1.921 if k else 2.37),true)
	c.phase=3.08
	c.tilt=.191
	if scene==3:c.attack_count=1
	tag="trial"+str(scene)
	flyby=false

func tick(t):
	var f:int=t.frame-1
	var local:=posmod(f,TURN)
	var p=t.p
	var v=p.vitals
	var game=t.game
	var rim=game.hud.rim
	if f==0:
		seed(737711)
		game.sfx.event.connect(note)
		wet="under" in t.trace_preset or "station" in t.trace_preset
		for i in 5:game.world.gallery.illuminate(i,true)
		if wet:t.tap(KEY_F)
		home=Vector3(18.,.72,-15.86) if wet else Vector3(44.,7.723,-45.745)
		if "station" in t.trace_preset:home=Vector3(.0,.004,6.51)
		if game.sfx.acoustic(Vector3(29.,.5,-144.))!=&"Master":bad.append("false reverb on river")
	if local==0 and f<4*TURN:setup(t)
	if f<4*TURN:
		t.face(c.rig.to_global(c.rig.focus))
		if local==17:
			c.alert=true
			c.state=c.CHASE
		if scene==0 and c.maul.locked and c.maul.open:t.key(KEY_S,true)
		if c.maul.passes>0:
			var air=c.maul.air
			if is_instance_valid(air) and c.maul.open and air.global_position.distance_to(c.maul.whoosh_at)>.005:
				bad.append([scene,"missing limb motion"])
			if not flyby:
				var bus:StringName=game.sfx.RAIL_BUS if "station" in t.trace_preset else (game.sfx.VAULT_BUS if wet else &"Master")
				if not is_instance_valid(air) or air.bus!=bus:bad.append([scene,"acoustics",bus])
				flyby=true
				if c.maul.phase_at>=-.105 or impacts>last_hit:bad.append([scene,"late rush"])
		if v.contacts>impacts:
			impacts+=1
			if scene==0 or not flyby:bad.append([scene,"unexpected hit"])
			if v.last_point.distance_to(c.maul.location)>.003:bad.append([scene,"material torn away from contact"])
			if v.contacts!=heard.get("thud",0) or v.contacts!=heard.get("seam",0) or v.contacts!=heard.get("gasp",0):
				bad.append([scene,"missing layer"])
			p.take_damage(15.,home+Vector3.RIGHT)
			if v.contacts!=impacts:bad.append([scene,"cooldown"])
			t.picture(tag+"_hit")
		if local==86:
			if not flyby or c.maul.passes!=1 or heard.get("rush",0)!=scene+1:bad.append([scene,"rush"])
			if scene==0:
				if impacts==0 and c.maul.dodges==1 and p.hp==100. and not rim.visible:missed+=1
				else:bad.append([scene,"failed dodge"])
			elif c.maul.contacts==1 and impacts-last_hit==1:caught+=1
			else:bad.append([scene,"failed hit"])
			t.key(KEY_S,false)
			c.state=c.STAGED
			c.pace=.0
		if local==91:t.picture(tag+"_fall")
	if f==4*TURN:
		held=Vector4(v.pulse,v.alarm,v.age,v.clock)
		held_beats=v.beats
		t.tap(KEY_ESCAPE)
	if f>4*TURN and f<=4*TURN+27:
		if Vector4(v.pulse,v.alarm,v.age,v.clock)!=held or v.beats!=held_beats or game.mode!=game.PAUSE:bad.append("did not freeze")
		if f==4*TURN+27:t.tap(KEY_ESCAPE)
		return
	if f==4*TURN+131:release(t)
	crest=maxf(crest,v.alarm)
	rate=maxf(rate,v.rate)
	if absf(rim.pulse-v.pulse)>.0001:bad.append(["film not in phase",f])
	if v.pulse>.412:
		flickers+=1
		t.picture("flutter")
	if v.beats!=last_count:
		if last_count:
			var interval:int=roundi((game.elapsed-last)*60.)
			max_beat=maxi(max_beat,interval)
			min_beat=mini(min_beat,interval)
		last_count=v.beats
		last=game.elapsed
		if first_beat<0:first_beat=f
	if f>=1031 and not rim.visible and v.alarm<.025:silence+=1
	if f==1154:
		print("VITALS ",heard," misses ",missed," caught ",caught," crest ",crest," rate ",rate," gaps ",min_beat," to ",max_beat," frames, first ",first_beat," pulses ",flickers," silence ",silence," frames, failures ",bad)
		var good:bool=missed==1 and caught==3 and impacts==3 and v.contacts==3 and p.hp==22.
		good=good and heard.get("lungs",0)>0 and v.beats==heard.get("heart",0) and v.beats>7 and crest>.74
		good=good and min_beat>=23 and max_beat<55 and flickers>19 and silence>88 and bad.is_empty()
		t.done(good,"air, coat, breath, heartbeat, synchronization, pause and recovery")
