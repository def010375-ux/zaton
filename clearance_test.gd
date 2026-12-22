extends RefCounted

## Walk all the way up to the corrugated steel of the closed floodgate.
## Use real hip and sighted shots, reload on the spot, then back away.
const SPAN:=419
const LABEL:=["pilot","burun","bosun"]
var cuff=preload("res://cuff_test.gd").new()
var sights=preload("res://sight_test.gd").new()
var max_error:=.0
var depth:=INF
var closest:=INF
var sighted:=0
var hip:=0
var empty:=0
var denied:=0
var smoked:=0
var sparkled:=0
var crossings:=0
var high:=.0
var late:=.0
var wall:=Plane()
var place:=""
var skin:=INF
var vertices:=0
var geo:=[]
var full:=false
var problems:=[]
var halt:=0
var freeze:=[]
var familiar:=false

func read_skin(body:Node3D):
	geo.clear()
	for child in body.find_children("*","MeshInstance3D",true,false):
		var handle:Mesh=child.mesh
		if not handle:continue
		for k in handle.get_surface_count():
			var array:PackedVector3Array=handle.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
			geo.append([child,array])

func skin_clearance(i:int,f:int):
	# Project every actual imported vertex onto the real plane of the gate.
	for elem in geo:
		var owner:MeshInstance3D=elem[0]
		if not owner.is_visible_in_tree():continue
		var shape:PackedVector3Array=elem[1]
		var tr:=owner.global_transform
		var front:Vector3=tr.basis.transposed()*wall.normal
		var base:float=wall.distance_to(tr.origin)
		var minimum:=skin
		for pos in shape:minimum=minf(minimum,base+pos.dot(front))
		if minimum<skin:
			skin=minimum
			place="%d @ %d %s"%[i,f,owner.name]
		vertices+=shape.size()

func state(p):
	var arm=p.arms
	var prop=arm.slots[p.weapon]
	var pulse=arm.firelight
	return [prop.global_transform,arm.brace.ratio,arm.brace.edge,pulse.held,pulse.source.global_transform,pulse.burnt]

func sample(p,i:int,f:int):
	var arms=p.arms
	var gun:Node3D=arms.slots[i]
	var gas=arms.firelight
	var tip:Vector3=gun.to_global(arms.sockets[i])
	var eye:Vector3=p.cam.global_position
	var ray:=PhysicsRayQueryParameters3D.create(eye,tip+(tip-eye).normalized()*.008,1|16)
	var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
	if space.intersect_ray(ray):
		denied+=1
		if denied<3 or f%6==0:print("CROSSING ",i," f=",f," eye ",eye," tip ",tip," load ",arms.brace.load_in," zoom ",p.zoom," reload ",p.reload_time)
	ray.to=tip+(tip-eye).normalized()*1.23
	var next:=space.intersect_ray(ray)
	if not next.is_empty():
		var room:float=eye.distance_to(next.position)-eye.distance_to(tip)
		closest=minf(closest,room)
		if f>=81 and f<=87:depth=minf(depth,room)
	if f>=81 and f<=87:
		if arms.brace.load_in>.814:hip+=1
		high=maxf(high,arms.brace.load_in)
	if f>=139 and f<=153:
		var v:Vector3=p.cam.to_local(sights.target.to_global(sights.bead))
		var err:=Vector2(v.x,v.y).length()*540./(-v.z*tan(deg_to_rad(p.cam.fov*.5)))
		max_error=maxf(max_error,err)
		if p.zoom>.999 and arms.brace.load_in<.0001:sighted+=1
	if f>=407:
		late=maxf(late,arms.brace.ratio)
		if arms.brace.load_in<.018:empty+=1
	if gas.source.visible:
		var actual:Vector3=gas.source.global_transform*Vector3(.0,.0,.5)
		if tip.distance_to(actual)>.00034:problems.append("muzzle ignition")
		if gas.barrier.normal.length_squared()>.73:
			var end:Vector3=gas.source.global_transform*Vector3(.0,.0,-.5)
			if gas.barrier.distance_to(end)<-.002 or gas.barrier.distance_to(gas.light.global_position)<-.002:crossings+=1
	for puff in gas.points:
		if puff.wall.normal.length_squared()<.73:continue
		smoked+=1
		if puff.wall.distance_to(puff.travel)<.012:crossings+=1
	for fleck in gas.residue:
		if fleck.wall.normal.length_squared()<.73:continue
		sparkled+=1
		if fleck.wall.distance_to(fleck.point)<-.001:crossings+=1

func finish(t):
	var p=t.p
	var arms=p.arms
	var gas=arms.firelight
	if full:
		print("HULL ",vertices," vertex samples. Minimum mm ",skin*1000.," near ",place)
		if skin<.002 or vertices<200000:problems.append("imported hull")
	if p.total_shots!=10 or p.ammo!=p.CAPACITY:problems.append("ammo")
	if not cuff.report() or denied or crossings or max_error>.5:problems.append("clearance")
	if halt!=13:problems.append("pause")
	if not familiar:
		if hip!=21 or sighted!=45 or empty<30:problems.append("stance")
		if gas.clipped<6 or gas.shunted<5 or gas.backdraft<3 or smoked<70 or sparkled<18:problems.append("front plane")
	print("COVER hip ",hip," sight ",sighted," reset ",empty," front mm ",1000.*depth," min ",1000.*closest," error_px ",max_error," rise ",high," back ",late," blocked ",denied," cut ",gas.clipped," flash/jet/sparks ",gas.echo_count,"/",gas.backdraft,"/",gas.shunted," traces ",smoked,"/",sparkled," crossing ",crossings," shots ",p.total_shots," ammo ",p.ammo," issues ",problems.slice(0,9))
	t.done(problems.is_empty(),"shoulder draw, bore clearance, contact flash, smoke and sight alignment")

func tick(t):
	var p=t.p
	var a=p.arms
	var n:int=t.frame
	var i:=floori((n-1)/float(SPAN))
	var f:=(n-1)%SPAN+1
	if n==1:
		seed(24122)
		t.game.objective_t=.0
		t.game.line_t=.0
		if "clean" in t.trace_preset:t.game.hud.visible=false
		full="geometry" in t.trace_preset
		familiar="coach" in t.trace_preset or "side" in t.trace_preset
	if i>2:
		finish(t)
		return
	if t.game.mode==t.game.PAUSE:
		if state(p)!=freeze:problems.append("pause movement")
		halt+=1
		if halt==13:t.tap(KEY_ESCAPE)
		return
	if f==1:
		t.tap(KEY_1+i)
		p.position=Vector3(19.22,.753,-39.)
		p.velocity=Vector3.ZERO
		p.rotation.y=-PI*.5
		if "left" in t.trace_preset:p.rotation.y+=.219
		if "right" in t.trace_preset:p.rotation.y-=.221
		if "coach" in t.trace_preset:
			p.position=Vector3(7.538,.759,-5.856+i*.277)
			p.rotation.y=PI*.5
		if "side" in t.trace_preset:
			p.position=Vector3(-.72,.07,4.422)
			p.rotation.y=PI*.5
		p.pitch=-.024 if not "pitch" in t.trace_preset else -.474
		if "torch" in t.trace_preset and not p.torch.visible:t.tap(KEY_F)
		if full:read_skin(a.guns[i])
		if not sights.find_marker(p,i):problems.append("missing bead")
		return
	if full and f==23:
		var origin:Vector3=p.cam.global_position
		var back:=PhysicsRayQueryParameters3D.create(origin,origin+Vector3.RIGHT*3.,1|16)
		var hit:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(back)
		if not hit:problems.append("gate missing")
		else:wall=Plane(hit.normal,hit.position)
	if full and f>46 and f<359 and (f%6==0 or (f>=57 and f<=63) or (f>=128 and f<=140) or (f>=154 and f<=178)):
		skin_clearance(i,f)
	cuff.sample(p,t.frame)
	sample(p,i,f)
	if f==27:t.key(KEY_W,true)
	if f==73:t.key(KEY_W,false)
	if f==93 or f==158:t.mouse(true)
	if f==94 or f==159:t.mouse(false)
	if f==95 and i==1:
		freeze=state(p)
		t.tap(KEY_ESCAPE)
	if f==123:t.sight(true)
	if f==179:t.sight(false)
	if f==194:t.tap(KEY_R)
	if f==343:t.key(KEY_S,true)
	if f==381:t.key(KEY_S,false)
	if f in [25,41,46,49,52,55,59,63,69,80,92,93,94,97,103,116,124,128,134,142,158,159,161,165,184,190,205,225,249,263,301,325,354,361,370,411]:
		t.picture(LABEL[i]+str(f))
