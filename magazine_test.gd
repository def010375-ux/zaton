extends RefCounted

var sleeve=preload("res://cuff_test.gd").new()
var events:={}
var holds:=0
var frame:=0
var last:=0
var track:=[]
var last_angle:=Quaternion.IDENTITY
var turn:=.0
var turn_at:=0
var last_tip:=Vector3.ZERO
var slip:=.0
var slip_at:=0
var home:=.0
var firm:=.0
var cycles:=0
var swaps:=0
var magazine_contact:=.0
var progress:=.0

func cue(key:String):
	if key.begins_with("mag_") or key=="pull_back":
		events[key]=events.get(key,0)+1
		track.append([key,frame])

func matches_count(rig,big:bool,rounds:int)->bool:
	var want:=[1,9,18,27] if big else [1,3,6,10]
	if rig.shells.size()!=4 or rig.shown!=rounds:return false
	for i in 4:
		if (rounds>=want[i])!=rig.shells[i].visible:return false
	return true

func tick(t):
	frame=t.frame
	var f:=(frame-1)%562+1
	var big:=frame>562
	var i:=2 if big else 0
	var key:="long" if big else "short"
	var p=t.p
	var a=p.arms
	var s=p.magazines
	var rig=a.swap_hands[i]
	var cap:int=p.CAPACITY[i]
	var burst:=3 if big else 1
	var total:=cap*2+3
	t.game.objective_t=0.
	t.game.line_t=0.
	if frame==1:
		t.game.sfx.event.connect(cue)
		if t.trace_preset=="outside":
			p.position=Vector3(31.,7.753,-88.4)
			t.face(Vector3(29.72,8.874,-131.))
		elif t.trace_preset=="dark":
			p.position=Vector3(18.,.743,-12.1)
			t.face(Vector3(18.47,2.,-31.))
			t.tap(KEY_F)
	if f==1:
		t.tap(KEY_1+i)
		p.ammo[i]=0
		p.reserve[i]=total
		last=p.total_shots
		progress=.0
		return
	sleeve.sample(p,frame)
	if p.ammo[i]+p.reserve[i]+p.total_shots-last!=total:
		t.done(false,"ammunition conservation")
		return
	if p.weapon==i:
		if rig.pieces.size()!=6 or not matches_count(rig,big,s.round_count(p)):
			t.done(false,"loaded cartridge and witness holes")
			return
		var amount:float=p.arms.slots[i].to_local(rig.glove.to_global(rig.cup)).distance_to(rig.desired)
		if s.active:
			if p.reload_fraction()+.00001<progress:
				t.done(false,"reload dial runs backwards")
				return
			progress=p.reload_fraction()
			var q:Quaternion=rig.glove.quaternion
			if last_tip!=Vector3.ZERO:
				var change:=rad_to_deg(q.angle_to(last_angle))
				if change>turn:
					turn=change
					turn_at=frame
				var distance:float=last_tip.distance_to(rig.desired)
				if distance>slip:
					slip=distance
					slip_at=frame
			last_angle=q
			last_tip=rig.desired
			if s.motion>.238 and s.motion<.644:
				holds+=1
				magazine_contact=maxf(magazine_contact,amount)
				for tip in rig.pieces:
					if tip.get_blend_shape_value(rig.at)<.998:
						t.done(false,"finger slipped")
						return
			if s.dry and s.motion>.73 and s.motion<.901:
				firm=maxf(firm,a.actions[i].position.z)
			if f<163 and s.dry:
				var rank:=roundi(s.motion*30.)
				t.picture(key+str(rank))
			if f>176 and f<302 and not s.dry:
				var rank:=roundi(s.motion*10.)
				t.picture(key+"partial"+str(rank))
		else:
			progress=.0
			last_tip=Vector3.ZERO
			home=maxf(home,(a.mags[i].position-rig.base).length())
			if not a.palms[i].transform.is_equal_approx(Transform3D.IDENTITY) or rig.close>.001:
				t.done(false,"reset support hand")
				return
	if f==24:
		if p.ammo[i]!=0 or (not big and a.actions[i].position.z<.051):
			t.done(false,"dry slide")
			return
		t.picture(key+"dry")
	if f==26:t.tap(KEY_R)
	if f==154:
		print("DRY ",key," bolt ",firm," events ",track)
		if p.ammo[i]!=cap or s.needs_rack[i] or s.active or firm<(.059 if big else .051) or events.get("mag_snap"+str(i),0)!=1:
			t.done(false,"dry reload")
			return
		firm=.0
		cycles+=1
	if f==157:t.mouse(true)
	if f==158:t.mouse(false)
	if f==178:
		if p.ammo[i]!=cap-burst:
			t.done(false,"fire before top up")
			return
		t.tap(KEY_R)
	if f==291:
		if p.ammo[i]!=cap or s.active or events.get("mag_snap"+str(i),0)!=1 or events.get("mag_lock"+str(i),0)!=2:
			t.done(false,"partial reload should leave the bolt closed")
			return
		cycles+=1
		# Simulate a dry gun while retaining the same inventory total.
		p.reserve[i]+=cap
		p.ammo[i]=0
	if f==301:t.tap(KEY_R)
	if f==328:
		if s.seated or p.ammo[i]!=0 or not s.active or rig.draw<=.0:
			t.done(false,"early interruption")
			return
		t.tap(KEY_2)
		progress=.0
		last_tip=Vector3.ZERO
		swaps+=1
	if f==348:t.tap(KEY_1+i)
	if f==376:
		if p.ammo[i]!=0 or s.active:
			t.done(false,"keep original magazine on early interruption")
			return
		t.tap(KEY_R)
	if f==(457 if big else 436):
		if not s.seated or p.ammo[i]!=cap or not s.needs_rack[i]:
			t.done(false,"late interruption")
			return
		t.tap(KEY_2)
		progress=.0
		last_tip=Vector3.ZERO
		swaps+=1
	if f==481:
		t.tap(KEY_1+i)
		if not s.active or not s.rack_only or not s.dry:
			t.done(false,"no finishing stroke")
			return
	if f==549:
		print("RETAIN ",key," ammo ",p.ammo[i]," left ",p.reserve[i]," counts ",events," grip ",magazine_contact)
		if s.active or p.ammo[i]!=cap or s.needs_rack[i] or events.get("mag_lock"+str(i),0)!=3 or events.get("mag_snap"+str(i),0)!=2:
			t.done(false,"return, chamber, ready")
			return
	if f==560 and big:
		print("FLOW swing ",turn," deg at ",turn_at," reach ",slip," at ",slip_at)
		print("SWAP ",cycles," cancels ",swaps," contact ",magazine_contact," at rest ",home," shown ",holds," samples. ",track)
		t.done(sleeve.report() and turn<36. and slip<.177 and home<.0001 and magazine_contact<.0005 and holds>171 and swaps==4 and cycles==4 and events.get("pull_back",0)==2,"magazines follow fingers, dry and partial, pre- and post-seat cancellation, charging handle")
