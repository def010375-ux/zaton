extends RefCounted

var failures:=[]
var readings:=0
var hinge
var front
var guide:=Vector3.ZERO
var focus_point:=Vector3.ZERO
var first:=Vector3.ZERO
var swing:=.0
var gain:=.0
var hit:=[]
var early:=false
var area:=0
var repeated:=0
var test_uv:=Vector2.ZERO

func verify(w):
	var survey=w.glazing
	if survey.cars!=10 or survey.images.size()!=10:failures.append("positions")
	var unique:=[]
	var count:=0
	for pool in [w.wrecks,w.transit]:
		var bus:bool=pool==w.transit
		var panes:Dictionary=pool.glass if bus else pool.panes
		for g in pool.fleet:
			var map1=survey.images[count]
			if map1==null or unique.has(map1):
				failures.append("map")
				continue
			unique.append(map1)
			if map1.get_width()!=640 or map1.get_height()!=640:failures.append("size")
			var site:Vector3=g.to_global(Vector3(.0,2.273,.163) if bus else Vector3(.0,1.161,.0))
			for k in panes[g]:
				var obj=panes[g][k]
				var glass:ShaderMaterial=obj.visual.material_override
				var style:=1
				if bus:style=5 if k.begins_with("Screen") else 4
				elif k=="FrontPane":style=2
				elif k=="RearPane":style=3
				if not survey.panes.has(obj) or glass!=obj.mat:failures.append("record")
				if glass.get_shader_parameter("vehicle")!=style:failures.append("type")
				if glass.get_shader_parameter("skyline")!=map1:failures.append("title")
				var location:Vector3=glass.get_shader_parameter("vantage")
				if location.distance_to(site)>.001:failures.append("origin")
				if obj.threshold>.015:area+=1
				readings+=1
			count+=1
	if readings!=survey.panes.size() or area<18:failures.append("count")

func tick(t):
	var f:int=t.frame
	var p=t.p
	var g=t.game
	var w=g.world
	var a=w.wrecks.hero
	if f==1:
		verify(w)
		if failures:
			t.done(false,"glazing "+str(failures.slice(0,8)))
			return
		hinge=w.wrecks.shutters[a].Left
		front=w.wrecks.panes[a].FrontLeft
		g.set_stage(g.COURT)
		g.wave=4
		p.position=a.to_global(Vector3(-2.401,.037,.193))
		p.velocity=Vector3.ZERO
		test_uv=front.guaranteed_rim
		guide=hinge.to_global(Vector3(.017,.433,.464))
		focus_point=front.to_global(front.on_sheet(test_uv.x,test_uv.y))
		first=front.global_basis.z
	if f<22:
		t.face(guide)
		if f==14:
			t.mouse(true)
			t.mouse(false)
	else:t.face(front.to_global(front.on_sheet(test_uv.x,test_uv.y)))
	if f>22 and f<163:
		var normal:Vector3=front.global_basis.z
		swing=maxf(swing,normal.angle_to(first))
		var at:Vector3=front.to_global(front.on_sheet(test_uv.x,test_uv.y))
		gain=maxf(gain,focus_point.distance_to(at))
		var local:Dictionary=p.trace(at+normal*.037,-normal)
		if local and local.collider==front:hit.append(f)
		if front.clear:early=true
		var missing:Vector3=front.to_global(front.on_sheet(front.hole_uv.x,front.hole_uv.y))
		var absent:Dictionary=p.trace(missing+normal*.037,-normal)
		if absent and absent.collider==front:repeated+=1
	if f in [8,28,47,63,82,125,158,179,187]:t.picture("glaze"+str(f))
	if f==175:
		t.mouse(true)
		t.mouse(false)
	if f==203:
		if hinge.impacts!=1 or swing<.151 or gain<.026:failures.append("motion")
		if early or not front.clear:failures.append("fracture")
		if hit.size()<112 or repeated>0:failures.append("hole")
		print("GLASS panes ",readings," pierced ",area," sweep ",swing," travel ",gain," physical ",hit.size()," bad rays ",repeated," early ",early," fractured ",front.clear," shots ",p.total_shots," issues ",failures)
		t.done(failures.is_empty(),"local panoramas, moving pane, physical tear and remaining edge")
