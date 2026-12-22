extends RefCounted

var clicks:=0
var picks:=0
var pumps:=0
var seats:=[]
var fired:=[]
var previous:=14
var freeze:=.0
var paused:=0
var frame:=0
var pinches:=0
var travelled:=.0
var rounds_seen:={}
var worst_jump:=.0
var last_cup:=Vector3.ZERO
var sleeve=preload("res://cuff_test.gd").new()

func cue(key:String):
	if key=="click":clicks+=1
	if key=="pump":pumps+=1
	if key.begins_with("shell_lift"):picks+=1
	if key.begins_with("shell_seat"):seats.append(frame)
	if key=="shotgun":fired.append(frame)

func tick(t):
	frame=t.frame
	var f:int=t.frame
	var p=t.p
	var a=p.arms
	var l=p.loader
	if f==1:
		p.ammo[1]=0
		p.reserve[1]=14
		t.game.objective_t=.0
		if t.trace_preset=="outside":
			p.position=Vector3(31.,7.753,-88.4)
			t.face(Vector3(29.72,8.874,-131.))
		t.game.sfx.event.connect(cue)
		t.tap(KEY_2)
		return
	if f==4:
		print("MORPH ",a.insert.pieces.size()," sockets ",a.insert.pockets)
		if a.insert.pieces.size()!=6:
			t.done(false,"six moving panels required")
			return
	sleeve.sample(p,f)
	if p.ammo[1]+p.reserve[1]+p.total_shots!=14 or 14-p.reserve[1]!=seats.size():
		t.done(false,"rounds in hand, gun and belt must balance")
		return
	if p.reserve[1]!=previous:
		if previous!=p.reserve[1]+1 or a.mags[1].visible:
			t.done(false,"single transfer")
			return
		previous=p.reserve[1]
	if p.weapon==1:
		if a.mags[1].visible!=l.carrying():
			t.done(false,"round outside the fingers")
			return
		if l.carrying() and not l.closing and l.phase>.131 and l.phase<.48:
			pinches+=1
			for mesh in a.insert.pieces:
				if mesh.get_blend_shape_value(0)<.962:
					t.done(false,"loose grip "+str(mesh.name))
					return
		if l.closing and l.dry:travelled=maxf(travelled,a.actions[1].position.z)
	if f==23:t.mouse(true)
	if f==24:t.mouse(false)
	if f==53:
		freeze=l.elapsed
		t.tap(KEY_ESCAPE)
	if f>=54 and f<=70:
		if not l.carrying() or l.elapsed!=freeze or p.ammo[1]!=0:
			t.done(false,"feed clock running during pause")
			return
		paused+=1
		if f==70:t.tap(KEY_ESCAPE)
	if f in [39,45,47,50] or (f>=72 and f<=107) or (f>175 and f<=230 and f%4==0):
		t.picture("cycle"+str(f))
	if f==231:
		print("FILLED ",seats," pauses ",paused," closing stroke ",travelled," pumps ",pumps," dry ",clicks," pinched ",pinches)
		if p.ammo[1]!=5 or p.reserve[1]!=9 or p.reload_time>0 or clicks!=1 or pumps!=1 or picks!=5 or travelled<.071 or paused!=17 or pinches<37:
			t.done(false,"full tube and chamber")
			return
		for i in range(1,5):
			if seats[i]-seats[i-1] not in [27,28]:
				t.done(false,"cadence of fresh rounds")
				return
	if f in [234,288,343,397,451]:t.mouse(true)
	if f in [235,289,344,398,452]:t.mouse(false)
	if f==452:
		if p.ammo[1]!=0 or p.total_shots!=5:
			t.done(false,"empty tube")
			return
		t.tap(KEY_R)
	if f==462:t.mouse(true)
	if f==463:t.mouse(false)
	if f==617:
		if p.ammo[1]!=0 or p.reserve[1]!=8 or p.total_shots!=6 or l.active or fired[-1]>568:
			t.done(false,"one click asks for the first available shell")
			return
	if f==623:t.tap(KEY_R)
	if f==705:
		if p.ammo[1]!=2 or not l.carrying():
			t.done(false,"two seated, third in hand")
			return
		t.tap(KEY_1)
	if f==738:
		t.tap(KEY_2)
		if not l.needs_prime or not l.closing or l.maximum!=0:
			t.done(false,"chamber required after a dry swap")
			return
	if f==770:
		if p.ammo[1]!=2 or p.reserve[1]!=6 or l.active or l.needs_prime or pumps!=9:
			t.done(false,"retain seated rounds after switch")
			return
		t.tap(KEY_R)
	if f==797:t.mouse(true)
	if f==798:t.mouse(false)
	if f==845:
		if p.total_shots!=7 or p.ammo[1]!=1 or p.reserve[1]!=6 or fired[-1]>812:
			t.done(false,"immediate response with a round ready")
			return
	if f==869:t.tap(KEY_R)
	if f==915:t.mouse(true)
	if f==916:
		t.mouse(false)
		t.tap(KEY_ESCAPE)
	if f==930:t.tap(KEY_ESCAPE)
	if f==1012:
		print("TUBE fired ",fired," clicks ",clicks," pickups ",picks," fed ",seats," pumps ",pumps," reserve ",p.reserve[1])
		if p.total_shots!=7 or p.ammo[1]!=2 or p.reserve[1]!=5 or l.active or p.reload_time>.0 or pumps!=10 or a.insert.grip>=.0001:
			t.done(false,"pause clears buffered shot")
			return
	if f in [1016,1072]:t.mouse(true)
	if f in [1017,1073]:t.mouse(false)
	if f==1128:t.tap(KEY_R)
	if f>1128:
		var count:=0
		for loop in a.spares:
			if loop.is_visible_in_tree():count+=1
		var carried:=1 if l.carrying() else 0
		if count!=mini(3,p.reserve[1]-carried):
			t.done(false,"side loops out of sync")
			return
		rounds_seen[count]=true
		if l.active and l.loads>1.91 and l.loads<2.1:
			if last_cup!=Vector3.ZERO:
				worst_jump=maxf(worst_jump,last_cup.distance_to(a.insert.centre))
			last_cup=a.insert.centre
		if f>=1194 and f<=1234 and f%2==0:t.picture("mix"+str(f-1194))
	if f==1331:
		print("MIXED ",rounds_seen," largest change ",worst_jump," shots ",p.total_shots," racked ",pumps," inserted ",seats.size()," reserve ",p.reserve[1])
		t.done(sleeve.report() and rounds_seen.size()==4 and worst_jump<.041 and p.total_shots==9 and p.ammo[1]==5 and p.reserve[1]==0 and not l.active and pumps==13 and a.insert.grip<.0001,"partial load, switch during transfer, queued click, pause clears click, shell balance, belt to loops")
