extends RefCounted

## The two torn lengths of the red scarf stream from the knot on the
## forward bollard. Centreline positions, widths and cuts are boat-local.
const HOOK:=Vector3(.027,3.359,8.663)
const SPANS:=24
const TWILL:=10
const STRANDS=preload("res://shaders/tails.gdshader")
const PIECES:=[.503,.349]
const HALF:=[.0337,.0226]
var tails:=[]
var simulated:=0.
var total:=0
var clock:=.0
var resting:=true
var previous:=Vector3.ZERO

func create(ship):
	for i in 2:
		var s:=SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in SPANS+1:
			for k in TWILL+1:
				var uv:=Vector2(float(j)/SPANS,float(k)/TWILL)
				s.set_uv(uv)
				s.set_normal(Vector3.FORWARD)
				s.add_vertex(Vector3(uv.x*PIECES[i],(uv.y-.5)*HALF[i]*2.,.0))
		for j in SPANS:
			for k in TWILL:
				var first:=j*(TWILL+1)+k
				for f in [first,first+1,first+TWILL+1,first+1,first+TWILL+2,first+TWILL+1]:s.add_index(f)
		var silks:=s.commit()
		var shade:=ShaderMaterial.new()
		shade.shader=STRANDS
		shade.set_shader_parameter("twill",ship.gear.Fabric)
		shade.set_shader_parameter("fields",ship.gear.Fields)
		shade.set_shader_parameter("fray",float(i))
		silks.surface_set_material(0,shade)
		var art:MeshInstance3D=ship.prefab(ship,silks,HOOK)
		art.name="Лента"+str(i+1)
		art.extra_cull_margin=.831
		art.visibility_range_end=63.
		art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		var m:=PackedVector3Array()
		m.resize(SPANS+1)
		tails.append({"now":m,"old":m.duplicate(),"span":m.duplicate(),"cloth":shade,"piece":art})
	reset(Vector3(.5,.0,-.071))

func reset(flow:Vector3):
	for j in 2:
		var cord=tails[j]
		var line:PackedVector3Array=cord.now
		var forward:=flow.normalized()
		for i in SPANS+1:
			var u:=float(i)/SPANS
			var direction:=Vector3(forward.x,-.181-u*.24,forward.z-.16)
			if j==1:direction=Vector3(.504,-.831,-1.47+u*.247)
			line[i]=direction.normalized()*PIECES[j]*u
			cord.old[i]=line[i]
		hem(j,flow.length(),.0)
	previous=flow
	resting=false

func hem(j:int,speed:float,time:float):
	var cord=tails[j]
	var line:PackedVector3Array=cord.now
	var spans:PackedVector3Array=cord.span
	for i in SPANS+1:
		var u:=float(i)/SPANS
		var d:Vector3=line[mini(i+1,SPANS)]-line[maxi(i-1,0)]
		d=d.normalized()
		var width:float=HALF[j]*lerpf(.221,1.,smoothstep(.0,.394,u))
		var tangent:=Vector3.UP if j==0 else Vector3(.3,1.,-.06)
		var billow:=.756*sin(time*6.37-u*7.235+.493*j)-.372*cos(time*9.519-u*11.86+1.072*j)
		var wrinkle:=.297*sin(u*25.761-time*11.243+.67)
		var turn:=.142+1.77*u+.097*speed+u*(billow+wrinkle)
		if j==1:turn=-.245+1.998*u+.72*u*(wrinkle-billow)
		var face:Vector3=(tangent-d*tangent.dot(d)).normalized().rotated(d,turn)
		spans[i]=face*(width*(1.+.037*sin(22.84*u+4.12*time)))
	cord.cloth.set_shader_parameter("path",line)
	cord.cloth.set_shader_parameter("ribs",spans)
	cord.cloth.set_shader_parameter("age",time)

const HORN_A:=Vector3(.4904,3.239,8.3377)
const HORN_B:=Vector3(.3238,3.272,8.4588)
const CLAMP:=Vector3(.403,3.211,8.402)
const ALONG:=Vector3(-.8015,.1408,.5811)
func outside(p:Vector3,obstacle:Vector3,radius:float)->Vector3:
	var d:=p-obstacle
	if d.length_squared()<radius*radius:
		if d.length_squared()<.00001:d=Vector3.UP
		return obstacle+radius*d.normalized()
	return p

func restrict_to_deck(p:Vector3,i:int,j:int)->Vector3:
	# Round throat of the brass stem. The scarf cannot pass through it.
	var a:=p+HOOK
	var r:=Vector2(a.x,a.z-8.677)
	var gap:=.031+minf(.018,float(i)*.002)
	if a.y>3.218 and (a.y<3.41 or r.length_squared()<.003066):
		if a.y>3.365:gap+=.018
		if r.length_squared()<gap*gap:
			r=r.normalized()*gap if r.length_squared()>.00001 else Vector2(gap,0.)
			a.x=r.x
			a.z=8.677+r.y
	var z:=a.z-8.684+.714*absf(a.x)
	var deck:=3.253-.169*absf(a.x)
	var thickness:=.157 if j==0 else .144
	if absf(z)<thickness and a.y<deck:
		if deck-a.y<thickness-absf(z):
			a.y=deck
		else:a.z+=(-thickness if z<.0 else thickness)-z
	if a.x>.191 and a.z<8.614 and a.y<3.389:
		# Include the turn of the heaving line, and allow for the folded
		# outside edge of each strip dipping below its centreline.
		var margin:float=HALF[j]*1.217
		var q:=Geometry3D.get_closest_point_to_segment(a,CLAMP-ALONG*.048,CLAMP+ALONG*.048)
		a=outside(a,q,.046+margin)
		q=Geometry3D.get_closest_point_to_segment(a,HORN_A,HORN_B)
		a=outside(a,q,.026+margin)
	return a-HOOK

func loosen(j:int,flow:Vector3,speed:float,time:float,dt:float):
	var cord=tails[j]
	var line:PackedVector3Array=cord.now
	var trailing:PackedVector3Array=cord.old
	var length:float=PIECES[j]/SPANS
	var ahead:=flow.normalized()
	var wind:=flow*minf(19.,5.73+speed*3.073)
	var lift:=minf(6.11,1.67+2.142*speed)
	if j==1:wind=wind*.411+Vector3(.21,-2.31,-13.711)
	var side:=Vector3(-ahead.z,.0,ahead.x).normalized()
	var weight:=Vector3.DOWN*(10.11-lift if j==0 else 10.77)
	var damping:=exp(-dt*(6.61+speed*2.07))
	var time2:=time+1.916*j
	for i in range(1,SPANS+1):
		var u:=float(i)/SPANS
		var snap:=sin(time2*9.841-u*9.490)+.791*cos(time2*17.562-u*18.94)+.431*sin(time2*13.450+u*5.019)
		var whip:=cos(time2*7.61-u*14.311)+.673*sin(time2*16.1-u*13.481)
		var flutter:Vector3=(Vector3.UP*snap+side*whip)*u*minf(20.86,speed*5.191)
		var force:Vector3=wind+weight+flutter
		var v:Vector3=(line[i]-trailing[i])*damping
		trailing[i]=line[i]
		line[i]+=v.limit_length(.037)+force*dt*dt
	for pass_index in 5:
		for i in range(SPANS,0,-1):
			var delta:Vector3=line[i]-line[i-1]
			var scale:=1.-length/maxf(.000001,delta.length())
			var offset:=delta*scale
			if i==1:line[i]-=offset
			else:
				line[i-1]+=offset*.466
				line[i]-=offset*.534
		for i in range(1,SPANS+1):
			var a:Vector3=line[i-1]
			var b:Vector3=line[i]
			if i<SPANS:b=b.lerp((a+line[i+1])*.5,.237)
			b=a+(b-a).normalized()*length
			if pass_index==1 or pass_index==4:b=restrict_to_deck(b,i,j)
			line[i]=b

func tick(ship,time:float,dt:float,force:=false):
	if not force and (not ship.w.game.player or ship.w.game.player.cam.global_position.distance_squared_to(ship.global_position)>74.*74.):
		resting=true
		return
	var wind:=Vector3(-2.127-.417*cos(time*1.521),.107*sin(time*2.138),-2.46+.734*sin(time*.969))
	var velocity:Vector3=ship.pilot.velocity
	var drift:Vector3=ship.global_basis.transposed()*(wind-velocity)
	if resting or previous.normalized().dot(drift.normalized())<-.139:reset(drift)
	clock+=dt
	previous=drift
	var speed:=drift.length()
	simulated+=dt
	var step:=1./90.
	while simulated>=step:
		for j in 2:loosen(j,drift,speed,clock-simulated,step)
		simulated-=step
		total+=1
	for j in 2:hem(j,speed,clock)
