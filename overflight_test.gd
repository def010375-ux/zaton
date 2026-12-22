extends RefCounted

var swept:=0
var closest:=INF
var gap:=0
var first:=-1.
var final:=-1.
var pair:=INF
var sight:=[0,0,0,0,0]
var angular:=INF
var speed:=.0
var faults:=[]
var below:=INF
var impact:=0
var old_points:=[]
var straight:=0
var framed:=0
var offset:=0
var next:=0
var shadowed:=0
var checks:=0
const RECORD:=[3.642,4.217,4.63,5.111,5.525,5.864,6.163,6.451,6.819,7.14,7.441,7.722,8.061,8.372,8.76,9.183,9.72,10.36,11.21,12.325,13.512,15.021,15.91,16.56,17.2]

func clear(t,a:Vector3,b:Vector3):
	var q:=PhysicsRayQueryParameters3D.create(a,b,1|16)
	var hit=t.p.get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		if impact<3:
			print("OVERLAP ",offset,hit.collider.get_path()," at ",hit.position," segment ",a," -> ",b," time ",t.game.state_t)
		impact+=1
	checks+=1

func locate(t,fleet,bird,idx:int):
	offset=idx
	var now:float=t.game.state_t
	var at:Vector3=bird.global_position
	var bridge:Vector3=t.game.world.bridge.to_local(at)
	if absf(bridge.z)<8.7:
		gap+=1
		below=minf(below,bridge.y)
	var camera:Camera3D=t.p.cam
	var eye:Vector3=camera.global_position
	var dist:=eye.distance_to(at)
	closest=minf(closest,dist)
	var near:Vector3=bird.to_global(bird.tip[0])
	var far:Vector3=bird.to_global(bird.tip[1])
	var points:=[at,near,far]
	for i in idx:
		var mate:Node3D=fleet.family[i]
		pair=minf(pair,at.distance_to(mate.global_position))
	if t.frame%2==0:
		clear(t,at-Vector3.UP*.544,at+Vector3.UP*.591)
		clear(t,at-bird.global_basis.z*.994,at+bird.global_basis.z*1.188)
		clear(t,at,near)
		clear(t,at,far)
		if old_points[idx].size():
			for j in 3:clear(t,old_points[idx][j],points[j])
			speed=maxf(speed,old_points[idx][0].distance_to(at)*30.)
		old_points[idx]=points
	if camera.is_position_in_frustum(at):
		var query:=PhysicsRayQueryParameters3D.create(eye,at,1|16)
		if not t.p.get_world_3d().direct_space_state.intersect_ray(query):
			sight[idx]+=1
			if first<.0:first=now
			final=now
			var loc:=camera.unproject_position(at)/camera.get_viewport().get_visible_rect().size
			angular=minf(angular,loc.distance_to(Vector2(.63,.183)))
			if dist<24.:framed+=1
			if camera.is_position_in_frustum(near) and camera.is_position_in_frustum(far):straight+=1
		else:shadowed+=1
	swept+=1

func tick(t):
	var i:int=t.frame
	var game=t.game
	var p=t.p
	var ship=game.world.ferry
	var formation=game.voyage.flypast
	var fleet=game.world.migration
	if i==1:
		game.set_stage(game.RIVER)
		game.elapsed=108.134 if t.trace_preset!="dusk" else 164.265
		game.kills=6
		game.wave=4
		p.total_shots=26
		p.position=Vector3(30.093,7.77,-140.627)
		p.velocity=Vector3.ZERO
		p.arms.fare.taken=t.trace_preset!="miss"
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
		for n in fleet.family.size():old_points.append([])
	if i==19:game.finish()
	if game.mode!=game.END:return
	var time:float=game.state_t
	if next<RECORD.size() and time>=RECORD[next]:
		t.picture("family%02d"%next)
		next+=1
	if formation.living and not formation.departed:
		for n in fleet.family.size():locate(t,fleet,fleet.family[n],n)
		if i%120==0:
			print("BANK ",snappedf(time,.01)," at ",fleet.family[0].position," pair ",pair," projected ",sight)
	if time>=18.63:
		if formation.calls!=6 or formation.strokes<10:faults.append("calls")
		if impact!=0 or not formation.departed or fleet.visible:faults.append("clearance")
		if speed>15.1 or gap<371 or closest<4. or pair<2.33:faults.append("spacing")
		if framed<76 or straight<822 or sight.min()<131:faults.append("view")
		print("FLIGHT poses ",swept," tests ",checks," bridge ",gap," clearance ",below," speed ",speed," close ",closest," pair ",pair," hits ",impact," view ",sight," seen ",straight," near ",framed," obscured ",shadowed," first ",first," last ",final," sun ",angular," faults ",faults)
		t.done(faults.is_empty(),"cranes bank in formation, clear the break and pass the bow")
