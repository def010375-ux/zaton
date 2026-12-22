extends RefCounted

## Place each hunter before approaching. No direct damage injection. Exercise
## the input path even when alerting an animal through a nearby miss.
var g
var p
var den
var who:=0
var pack
var step_in:=false
var fire_away:=false
var covered:=false
var profile:=""
var frozen:=[]
var freeze:=0
var errors:=[]
var min_muzzle:=INF
var drift:=.0
var start:=Vector3.ZERO
var moved:=.0
var touched:=0
var observed:=false

func setup(t):
	g=t.game
	p=t.p
	g.set_stage(g.COURT)
	g.wave=4
	g.line_t=.0
	g.objective_t=.0
	if OS.get_cmdline_user_args().has("--clean"):g.hud.visible=false
	profile=t.trace_preset
	fire_away="miss" in profile or "sound" in profile
	covered="cover" in profile
	step_in=fire_away or covered or "close" in profile or "trigger" in profile
	if "bell" in profile:who=1
	if "pair" in profile:who=2
	if "last" in profile:who=3
	seed(68826)
	pack=g.pack
	pack.lay_out(g)
	pack.lay_out(g)
	if pack.nests.size()!=4 or g.enemies.size()!=4:errors.append("duplicate")
	den=pack.nests[who]
	for place in pack.nests:
		var c=place.c
		var grid=g.world.hunt
		var tile=grid.cell(Vector2(c.position.x,c.position.z))
		if not grid.open(tile,c.kind):errors.append("obstacle")
	p.position=[Vector3(44.,7.75,-51.71),Vector3(43.615,7.743,-75.66),Vector3(43.615,7.743,-75.66),Vector3(30.6,7.75,-95.771)][who]
	if step_in:
		var target:Vector3=den.home
		var at:Vector3=target+Vector3(-1.83,.0,2.673)
		if who==3:at=target+(Vector3(2.,.0,2.73) if covered else Vector3(3.276,.0,.317))
		if who==2:at=target+Vector3(-2.,.0,2.07)
		# Keep the approach far until the close-up has a clean setup.
		start=at
	p.velocity=Vector3.ZERO
	t.face(den.home+Vector3.UP*.631)

func snapshot():
	var frames:=[]
	for place in pack.nests:frames.append([place.c.global_transform,place.c.rig.focus,place.elapsed,place.low,place.c.state])
	return frames

func sample():
	for place in pack.nests:
		var c=place.c
		if place.calm and not place.stirring:
			drift=maxf(drift,c.position.distance_to(place.home))
			var snout:Vector3=c.rig.to_global(c.rig.focus)
			min_muzzle=minf(min_muzzle,snout.y-g.world.street.grade(snout))
			if c.state!=c.STAGED or not c.visible or c.hurt_collider.disabled:errors.append("den")
	var guest=den.c
	if not den.calm:
		moved=maxf(moved,guest.position.distance_to(den.home))
		touched=guest.maul.contacts

func finish(t):
	if not den.reason:errors.append("not alerted")
	if min_muzzle<.096 or drift>.003 or freeze!=16:errors.append("rest")
	if g.enemies.size()!=4 or pack.nests.size()!=4:errors.append("repeated crossing")
	if not observed and not ("trigger" in profile):errors.append("no warning")
	if "trigger" in profile:
		if p.total_shots!=1 or p.hits<1 or den.reason!="wound":errors.append("ambush shot")
	elif fire_away or covered:
		var expect:="ricochet" if "miss" in profile else "gunshot"
		if p.total_shots!=1 or p.hits or den.reason!=expect:errors.append("sound or protective cover")
	elif not step_in and moved<6.:errors.append("never approached")
	if den.c.state!=den.c.DEAD and not step_in:
		if den.raised<den.started or den.raised-den.started<.166:errors.append("no release")
		if p.hp>=99.99 and den.c.attack_count<1:errors.append("never threatened")
	print("DENRESULT ",who," alert ",den.reason," start ",den.started," release ",den.raised," head ",min_muzzle," drift ",drift," travelled ",moved," contacts ",touched," hp ",p.hp," issues ",errors.slice(0,8))
	t.done(errors.is_empty(),"quiet ambush, warning, motion, contact, repeat and pause")

func tick(t):
	var n:int=t.frame
	if n==1:setup(t)
	if g.mode==g.PAUSE:
		if snapshot()!=frozen:errors.append("pause")
		freeze+=1
		if freeze==16:t.tap(KEY_ESCAPE)
		return
	if g.mode==g.DEATH:
		finish(t)
		return
	sample()
	if n==52:
		if not den.calm or den.stirring:errors.append("early rise")
		if step_in:
			p.position=start
			p.velocity=Vector3.ZERO
			if fire_away:
				# Isolate bullet whizz from the muzzle report of this group.
				if "miss" in profile:
					g.wave=-1
					t.face(den.home+Vector3.UP*(2.71 if den.c.kind==0 else 2.163))
				else:t.face(p.cam.global_position+Vector3(.0,7.3,1.3))
				t.mouse(true)
	if n==53 and fire_away:
		g.wave=4
		t.mouse(false)
	if n==54 and ("trigger" in profile or covered):
		t.face(den.c.rig.to_global(den.c.rig.joint_at(&"Spine")))
		t.mouse(true)
	if n==55:t.mouse(false)
	if n==93:
		if not step_in:pack.advance(g,den.group)
	if den.stirring and den.calm and den.elapsed>=.047:
		observed=true
		if freeze==0:
			frozen=snapshot()
			t.tap(KEY_ESCAPE)
			return
	var c=den.c
	if "stationary" not in profile and not (n==54 and ("trigger" in profile or covered)) and not (n==52 and fire_away):
		t.face(c.rig.to_global(c.rig.focus.lerp(c.rig.joint_at(&"Spine"),.489)))
	if n in [28,54,67,92,118,134,147,164,188,216,231,256,279,302,331,362,406,452,506]:t.picture("watch"+str(n))
	if n==242:pack.advance(g,den.group)
	if n==627:finish(t)
