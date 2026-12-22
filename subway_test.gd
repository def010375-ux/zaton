extends RefCounted

var prior:=0
var last:=-1
var failures:=[]
var clock:=0
var pause:=[]
var direct:=.0
var distant:=.0
var rise:=0
var dry:=0
var at_fall:=0
var arch:=.0
var switch:=0

func snapshot(u):
	return [u.damp,u.near,u.current,u.last,u.contacts,u.strikes,u.ring,u.next]

func tick(t):
	var g=t.game
	var p=t.p
	var a=g.sfx
	var u=a.basement
	var w=g.world
	if g.mode==g.PAUSE:
		if snapshot(u)!=pause:failures.append("pause")
		clock+=1
		if clock==19:t.tap(KEY_ESCAPE)
		return
	var f:int=t.frame-clock
	if f==1:
		seed(401938)
		if a.sounds.vault.get_length()<19. or not a.sounds.vault.stereo:failures.append("vault")
		for k in ["cascade","ironhum","droplet0","droplet1","droplet2","droplet3","droplet4"]:
			if not a.sounds.has(k):failures.append(k)
		return
	if f<=8:return
	if not u.fall or not u.mains:failures.append("missing")
	if u.contacts!=prior:
		if u.contacts!=prior+1 or u.last==last:failures.append("repeated")
		if w.water.ready_tex:
			var recent:=false
			for r in w.water.ripples:
				if Vector2(r.x,r.y).distance_to(Vector2(u.stream_at.x,u.stream_at.z))<.007:recent=true
			if not recent:failures.append("detached")
		prior=u.contacts
		last=u.last
	match f:
		25:
			distant=u.near
			t.key(KEY_W,true)
		219:
			t.key(KEY_W,false)
			t.face(Vector3(-.78,.53,-3.31))
		251:
			direct=u.near
			at_fall=u.strikes
			pause=snapshot(u)
			t.tap(KEY_ESCAPE)
		321:
			arch=u.fall.volume_db
			p.position=Vector3(7.43,.731,-3.38)
			p.rotation.y=.0
			p.pitch=-.142
		387:
			if u.fall.volume_db>arch-6.46:failures.append("coach")
			t.key(KEY_W,true)
		441:t.key(KEY_W,false)
		509:
			p.position=Vector3(18.,.739,-11.519)
			p.rotation.y=.0
			t.face(w.relay.ball())
		555:
			if u.damp<.921:failures.append("pump bleed")
			t.face(w.relay.ball())
			t.tap(KEY_E)

		615:
			t.face(Vector3(18.,2.554,-27.1))
		808:
			if not w.relay.connected or w.lit_count<4:failures.append("switch")
			p.position=Vector3(44.,7.867,-45.113)
			p.rotation.y=.0
			g.wave=4
			g.set_stage(g.COURT)
		959:
			if u.mains.volume_db> -65. or a.vault.volume_db> -62. or u.damp<.815:failures.append("outside")
			if direct<.91 or distant>.21 or at_fall<6 or u.contacts<3:failures.append("water range")
			if clock!=19 or switch<=555 or switch>594 or rise<115 or dry<540:failures.append("switching")
			if u.mains.bus!=a.VAULT_BUS or u.fall.bus!=a.RAIL_BUS:failures.append("room")
			print("SHAFT water ",distant," -> ",direct," cascade ",at_fall," drops ",u.contacts," arch ",arch," switch ",switch," energized ",rise," silent ",dry," lamps ",w.lit_count," issues ",failures.slice(0,7))
			t.done(failures.is_empty(),"fall across spaces, relay hum and pause")
			return
	if f<555:
		if u.current!=.0 or u.mains.volume_db> -70.:failures.append("early power")
		else:dry+=1
	elif u.current>.0:
		if switch==0:switch=f
		if u.current>.91 and u.mains.volume_db> -37.:rise+=1
	if f in [17,249,422,554,591,624,689,785]:t.picture("quiet"+str(f))