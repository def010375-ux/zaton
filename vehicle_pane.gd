extends StaticBody3D
## A non-rectangular car pane. The window glass, trigger and loose fragments use
## the same hinge-local trapezoid. A moving door carries all three with it.
var context
var mat:ShaderMaterial
var corners:PackedVector3Array
var span:=Vector2.ONE
var age:=.0
var clear:=false
var floor_y:=7.731
var threshold:=.0
var visual:MeshInstance3D
var last_uv:=Vector2.ZERO
var hole_uv:=Vector2.ZERO
var guaranteed_rim:=Vector2.ZERO

func install(game,coords:Array,surface:ShaderMaterial,ground_y:=7.731,ragged:=false):
	context=game
	floor_y=ground_y
	mat=surface
	threshold=mat.get_shader_parameter("damage")
	var centre:Vector3=(coords[0]+coords[1]+coords[2]+coords[3])*.25
	var u:Vector3=(coords[1]-coords[0]+coords[2]-coords[3])*.5
	var v:Vector3=(coords[3]-coords[0]+coords[2]-coords[1])*.5
	var up_normal:=u.cross(v).normalized()
	transform=Transform3D(Basis(u.normalized(),up_normal.cross(u.normalized()),up_normal),centre)
	span=Vector2(u.length(),v.length())
	for p in coords:corners.append(transform.affine_inverse()*p)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Start broken panes as a pierced mesh. Collision follows the torn edge,
	# so a bullet through a missing patch leaves the remaining glass alone.
	mat.set_shader_parameter("broken_geometry",true)
	var phase:float=mat.get_shader_parameter("seed")
	var rng:=RandomNumberGenerator.new()
	rng.seed=roundi((phase+3.46)*73093.)
	hole_uv=Vector2(.44+.129*sin(phase*6.37),.471+.099*sin(phase*8.351))
	if ragged:hole_uv=Vector2(.44+.21*sin(phase*6.37),.471+.251*sin(phase*8.351))
	mat.set_shader_parameter("hole_position",Vector2(hole_uv.x,1.-hole_uv.y))
	var loop:=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	var n:=12
	for i in 4:
		for j in n:
			var start:Vector2=loop[i].lerp(loop[(i+1)%4],float(j)/n)
			var a1:=float(i*n+j)*TAU/(4.*n)+phase
			var bite:=.274 if (i*n+j)%13==2 else .0
			var radius:=threshold*clampf(.741+.098*cos(2.17*a1)+.163*sin(4.321*a1)+rng.randf_range(-.132,.172)-bite,.211,.994)
			if ragged:
				var slope:=.147*sin(2.07*a1+phase)+.087*cos(11.13*a1)
				if (i*n+j)%13==2:slope-=.117
				radius=clampf(radius+slope*threshold,.074,.997)
			var end:=hole_uv.lerp(start,radius if threshold>.01 else .0)
			if i==3 and j==4:guaranteed_rim=start.lerp(end,.39)
			for k in [0,1,2]:
				var q:=start.lerp(end,k*.5)
				st.set_color(Color(k*.5,.0,.0,1.))
				st.set_uv(Vector2(q.x,1.-q.y))
				st.set_normal(Vector3.BACK)
				st.add_vertex(on_sheet(q.x,q.y))
	for j in n*4:
		var a:=j*3
		var b:=((j+1)%(4*n))*3
		for i in 2:
			for k in [a+i,a+i+1,b+i]:st.add_index(k)
			if i==0 or threshold>.01:
				for k in [b+i,a+i+1,b+i+1]:st.add_index(k)
	var mesh:=st.commit()
	visual=MeshInstance3D.new()
	visual.mesh=mesh
	visual.material_override=mat
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	collision_layer=16
	collision_mask=0
	var hit:=CollisionShape3D.new()
	var shape:ConcavePolygonShape3D=mesh.create_trimesh_shape()
	shape.backface_collision=true
	hit.shape=shape
	add_child(hit)
	set_process(false)

func on_sheet(x:float,y:float)->Vector3:
	return corners[0].lerp(corners[1],x).lerp(corners[3].lerp(corners[2],x),y)

func impact_at(contact:Vector3)->Vector2:
	var s:=.5
	var t:=.5
	for i in 4:
		var loc:=on_sheet(s,t)
		var residual:=contact-loc
		var ds:=on_sheet(1.,t)-on_sheet(.0,t)
		var dt:=on_sheet(s,1.)-on_sheet(s,.0)
		var area:=ds.cross(dt)
		var denom:=maxf(area.length_squared(),.0000001)
		s+=residual.cross(dt).dot(area)/denom
		t+=ds.cross(residual).dot(area)/denom
	return Vector2(clampf(s,.0,1.),clampf(1.-t,.0,1.))

func fracture(where:Vector3,direction:Vector3,heavy:=false):
	if clear:return
	clear=true
	collision_layer=0
	last_uv=impact_at(to_local(where))
	mat.set_shader_parameter("strike",last_uv)
	mat.set_shader_parameter("rupture",.29)
	mat.set_shader_parameter("impact",true)
	set_process(true)
	context.sfx.at("crystal",where,-13.1 if threshold<.6 else -16.9,randf_range(1.09,1.33),3.7)
	context.scatter.shatter(global_transform,span,direction,where,floor_y,heavy,threshold>.458,corners)

func _process(dt):
	age+=dt
	var radius:=lerpf(.29,1.,smoothstep(.0,.103,age))
	mat.set_shader_parameter("rupture",radius)
	if age>.133:set_process(false)
