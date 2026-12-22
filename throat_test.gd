extends RefCounted

var beast
var base:=Vector3(18.,.72,-19.45)
var min_heat:=INF
var max_heat:=.0
var min_swell:=INF
var max_swell:=.0
var sites:=[]
var left:=.0
var hurt:=0
var latch:=Transform3D.IDENTITY
var exposure:=.0
var kept:=0

func sample(t)->bool:
	var eye:Vector3=t.p.cam.global_position
	var marks:=PackedVector3Array()
	var center:=Vector3.ZERO
	for x in range(-9,10):
		for y in range(19):
			var dest:=base+Vector3(x*.039,.461+y*.041,.85)
			var h:Dictionary=t.p.trace(eye,eye.direction_to(dest))
			if h.get("collider")!=beast or h.get("tissue","")!=&"lure":continue
			if not h.blend or h.plate or h.scale<2.1:return false
			marks.append(h.position)
			center+=h.position
	sites.append(marks.size())
	if marks.size()<11:return false
	center/=marks.size()
	var nearest:=INF
	var focus:=Vector3.ZERO
	for pt in marks:
		var d:=pt.distance_squared_to(center)
		if d<nearest:nearest=d;focus=pt
	t.face(focus)
	left=beast.hp
	return true

func tick(t):
	var game=t.game
	var p=t.p
	var f:int=t.frame
	if f==1:
		seed(6171)
		for j in 5:game.world.gallery.illuminate(j,true)
		var yard:bool="road" in t.trace_preset
		if yard:base=Vector3(44.,7.737,-49.)
		p.position=base+Vector3.BACK*(3.74 if "near" in t.trace_preset else (8.06 if "far" in t.trace_preset else 4.65))
		beast=game.spawn(0,base,true)
		beast.phase=2.922
		beast.rig.breath=1.712
		beast.animate(.001)
		if not yard and "dark" not in t.trace_preset:t.tap(KEY_F)
		if "full" in t.trace_preset:p.arms.visible=false
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		t.face(base+Vector3.UP*1.182)
	var rig=beast.rig
	var r=rig.resonator
	if f<=166:
		min_heat=minf(min_heat,r.heat)
		max_heat=maxf(max_heat,r.heat)
		min_swell=minf(min_swell,r.swell)
		max_swell=maxf(max_swell,r.swell)
		if not r.light.visible or r.light.light_energy<.009 or not is_finite(r.swell):
			t.done(false,"unlit gills")
			return
	if f==34:
		latch=rig.pose.Hyoid
		exposure=r.light.light_energy
		t.tap(KEY_ESCAPE)
	if f>=35 and f<=46:
		kept+=1
		if rig.pose.Hyoid!=latch or r.light.light_energy!=exposure:
			t.done(false,"breathing during pause")
			return
		if f==46:t.tap(KEY_ESCAPE)
	for event in [62,120,186]:
		var age:int=f-event
		if age==-5 and not sample(t):
			t.done(false,"no clear throat "+str(sites))
			return
		if age==0:
			t.mouse(true)
			t.mouse(false)
		if age==1:
			var loss:float=left-beast.hp
			if absf(loss-80.94)>.02 or beast.zones.closest.get("tissue")!=&"lure":
				t.done(false,"hit "+str(beast.zones.closest.get("tissue"))+" health change "+str(loss))
				return
			hurt+=1
		if age in [-2,1,6,9,16,24,42]:t.picture("cry"+str(event)+"_"+str(age))
	if f in [17,32,89,101,169,231,275]:t.picture("bellows"+str(f))
	if f==296:
		print("RESONATOR ",sites," heat ",min_heat," to ",max_heat," swelling ",max_swell-min_swell," hit ",hurt," held ",kept," after ",r.light.light_energy)
		t.done(hurt==3 and kept==12 and game.kills==1 and max_heat-min_heat>.31 and max_swell-min_swell>.076 and r.heat==.0 and not r.light.visible and r.light.light_energy==.0,"exposed moving throat, pulse, three critical hits, pause and extinction")
