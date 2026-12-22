extends Node3D
## Nesting cable between the grille of the lamp and the next roof brace.
## Give the wire the individual impulse of each departure. The feet read
## the identical wave, including the portion of the second bird's wait
## after the first has left.
const A:=Vector3(-3.078,3.119,6.24)
const B:=Vector3(5.23,3.868,10.55)
const AT:=[.239,.302]
const ARC:=1.285
const S:=97
const SIDES:=10
const STEEL:=.00837
var material:=ShaderMaterial.new()
var harmonics:=Vector4.ZERO
var wire:=MeshInstance3D.new()
var line:=ImmediateMesh.new()
var game
var pushed:=PackedFloat32Array([-1.,-1.])
var elapsed:=.0
var leaving:=-1.
var reason:=&""
var birds:=[]
var starts:=[.0,.0]
var calls:=0
var loft:=0
var held:=true
var empty:=false
var last_motion:=.0

func base(u:float)->Vector3:
	return A.lerp(B,u)-Vector3.UP*(4.*u*(1.-u)*ARC)

func resonate():
	harmonics=Vector4.ZERO
	for i in 2:
		var t:=elapsed-pushed[i]
		if pushed[i]<.0 or t<.0 or t>2.436:continue
		for j in range(1,5):
			var weight:=sin(PI*j*AT[i])*exp(-t*2.731)
			harmonics[j-1]+=weight*sin((17.86+.372*j)*j*t)/pow(float(j),1.267)
	material.set_shader_parameter("harmonics",harmonics)

func cable(u:float)->Vector3:
	var h:=base(u)
	if harmonics==Vector4.ZERO:return h
	var sway:=.0
	for j in range(1,5):sway+=sin(PI*j*u)*harmonics[j-1]
	return h+Vector3(-.0043,.0186,.0083)*sway

func wireframe():
	line.clear_surfaces()
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	var span:=(B-A)
	var side:=Vector3(span.z,.0,-span.x).normalized()
	var prev:=PackedVector3Array()
	var pdir:=PackedVector3Array()
	for i in S+1:
		var u:=float(i)/S
		var point:=cable(u)
		var chord:=(cable(u+.003)-cable(u-.003)).normalized()
		var up:=chord.cross(side).normalized()
		var rim:=PackedVector3Array()
		var norm:=PackedVector3Array()
		for q in SIDES+1:
			var a:=TAU*float(q)/SIDES
			var direction:=side*cos(a)+up*sin(a)
			rim.append(point+direction*STEEL)
			norm.append(direction)
			if not i or not q:continue
			for c in [0,1,2,2,3,0]:
				var s:=q if c>=2 else q-1
				var next:bool=c==1 or c==2
				line.surface_set_uv(Vector2(u if next else u-1./S,float(s)/SIDES))
				line.surface_set_normal(norm[s] if next else pdir[s])
				line.surface_add_vertex(rim[s] if next else prev[s])
		prev=rim
		pdir=norm
	line.surface_end()

func mount(owner_game):
	game=owner_game
	material.shader=preload("res://shaders/tension.gdshader")
	wire.extra_cull_margin=.085
	wire.mesh=line
	wire.name="Кабель"
	add_child(wire)
	wireframe()
	for i in 2:
		var b=preload("res://hirundo.gd").new()
		add_child(b)
		b.attach(i)
		birds.append(b)
		release_point[i]=base(AT[i])
		perch(i,-1.,.0)

func perch(i:int,age:float,song:float):
	var b=birds[i]
	var q:float=AT[i]
	var chord:Vector3=cable(q+.001)-cable(q-.001)
	var yaw:=atan2(-chord.z,chord.x)
	if i==0:yaw+=PI
	var side:=Basis(Vector3.UP,yaw)
	side*=Basis(Vector3.BACK,atan2(chord.y*(1. if i else -1.),Vector2(chord.x,chord.z).length()))
	var leave:=smoothstep(-.116,.153,age)
	b.position=cable(q)
	b.basis=side
	if leave>.0:b.basis=side.slerp(orient(i,maxf(.0,age)),leave)
	b.pose(elapsed,age,song)

var pace:=1.
func start(why:StringName):
	if leaving>=.0:return
	reason=why
	leaving=elapsed
	held=false
	var sudden:bool=game.player.sprint or why==&"fire"
	if sudden:pace=1.236
	starts[0]=elapsed+(.046 if sudden else .089)
	starts[1]=elapsed+(.124 if sudden else .212)
	last_motion=float(starts[1])+2.47

func animate(i:int,dt:float):
	var b=birds[i]
	var t:float=elapsed-starts[i] if leaving>=.0 else -1.
	if t>.0:t*=pace
	var first:=elapsed-(.271 if i==0 else .704)
	var song:=.0
	if t<.0 and first>.0 and first<.217:
		if first<=dt:
			game.sfx.at("twitter"+str(i),b.position,-16.53,1.076 if i==0 else .948,2.51)
			calls+=1
		song=sin(smoothstep(.0,.176,first)*PI)*(.616+.381*cos(101.*first))
	if t<.0:
		perch(i,t,song)
		return
	if t>TRAIL[i][-1].w-.14:
		if b.visible:loft+=1
		b.visible=false
		return
	if pushed[i]<.0:
		pushed[i]=elapsed
		release_point[i]=cable(AT[i])
		b.flutter=game.sfx.at("flick"+str(i),b.position,-12.1,(1.046-.107*i)*lerpf(1.,pace,.472),2.117)
	b.position=curve(i,t)
	var launch:=smoothstep(-.116,.153,t)
	var yaw:=atan2(A.z-B.z,B.x-A.x)+(PI if i==0 else .0)
	b.basis=Basis(Vector3.UP,yaw).slerp(orient(i,t),launch)
	b.pose(elapsed,t,.0)
	if is_instance_valid(b.flutter):b.flutter.global_position=b.position
	var eye:Vector3=game.player.cam.global_position
	closest=minf(closest,b.position.distance_to(eye))
	height=maxf(height,b.position.y)

func tick(dt:float):
	if empty:return
	elapsed+=dt
	var p=game.player
	if leaving<.0:
		if p.total_shots>0:start(&"fire")
		elif p.torch.visible:start(&"lamp")
		elif p.position.z<9.804 or absf(p.position.x)>.373:start(&"step")
		elif elapsed>8.096:start(&"roost")
	if leaving>=.0 and elapsed<last_motion:resonate()
	for i in 2:animate(i,dt)
	if loft>=2 and elapsed>=last_motion:empty=true

const TRAIL:=[
	[Vector4(-.922,2.217,6.907,.116),Vector4(.022,2.129,5.767,.336),
	Vector4(1.411,2.567,3.319,.793),Vector4(1.153,2.744,.876,1.116),
	Vector4(.039,2.371,-1.364,1.47),Vector4(-.217,2.283,-3.597,1.834),
	Vector4(1.191,3.177,-5.612,2.186),Vector4(1.986,5.436,-6.963,2.576),
	Vector4(1.671,8.448,-7.819,3.041),Vector4(.081,11.632,-8.311,3.442)],
	[Vector4(-.297,2.106,7.296,.135),Vector4(.272,2.075,6.264,.354),
	Vector4(.678,2.472,4.323,.705),Vector4(.113,2.417,2.54,1.008),
	Vector4(-.617,2.243,.334,1.326),Vector4(-.14,2.471,-1.993,1.683),
	Vector4(1.489,3.052,-3.794,2.013),Vector4(2.346,4.188,-5.831,2.363),
	Vector4(2.552,6.663,-7.667,2.819),Vector4(1.299,9.221,-8.781,3.268),
	Vector4(-.083,11.924,-9.491,3.699)]]
var release_point:=[Vector3.ZERO,Vector3.ZERO]
var closest:=INF
var speed:=.0
var height:=.0

func knot(i:int,k:int)->Vector3:
	if k<0:return release_point[i]
	var p:Vector4=TRAIL[i][k]
	return Vector3(p.x,p.y,p.z)

func key_time(i:int,k:int)->float:
	return .0 if k<0 else TRAIL[i][k].w

func derivative(i:int,k:int)->Vector3:
	var a:=maxi(-1,k-1)
	var b:=mini(TRAIL[i].size()-1,k+1)
	var dt:=key_time(i,b)-key_time(i,a)
	var v:=(knot(i,b)-knot(i,a))/dt
	if k<.0:v*=.783
	return v

func curve(i:int,t:float)->Vector3:
	var j:=0
	while j<TRAIL[i].size()-1 and TRAIL[i][j].w<t:j+=1
	var first:=key_time(i,j-1)
	var span:=key_time(i,j)-first
	var u:=clampf((t-first)/span,.0,1.)
	var p:=knot(i,j-1).lerp(knot(i,j),smoothstep(.0,1.,u))
	return p+(derivative(i,j-1)*(1.-u)-derivative(i,j)*u)*(u*(1.-u)*span)

func orient(i:int,t:float)->Basis:
	var p:=curve(i,t)
	var a:=curve(i,t-.037)
	var b:=curve(i,t+.037)
	var looking:=(b-a).normalized()
	var upright:=Basis.looking_at(looking,Vector3.UP)
	var acceleration:=((a-p)+(b-p))/(.037*.037)
	var roll:=clampf(-atan2(acceleration.dot(upright.x),9.81),-1.11,1.11)
	speed=maxf(speed,pace*b.distance_to(a)/.074)
	var turn:=smoothstep(.0,.162,t)*(1.-smoothstep(2.49,3.27,t))
	return upright*Basis(Vector3.BACK,turn*roll*.929)
