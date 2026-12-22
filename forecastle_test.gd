extends RefCounted

var fails:=[]
var rays:=0
var checked:=0
var poses:=[]

func hits(t,hull,a:Vector3,b:Vector3,lower:float,upper:float):
	var from:Vector3=hull.to_global(a)
	var to:Vector3=hull.to_global(b)
	var contact:Dictionary=t.p.trace(from,from.direction_to(to))
	rays+=1
	if contact.is_empty() or contact.collider!=hull.details:
		fails.append("miss "+str(a))
		return
	var actual:Vector3=hull.to_local(contact.position)
	if actual.y<lower or actual.y>upper or actual.distance_to(b)>a.distance_to(b):
		fails.append("wrong hit "+str(actual))

func tick(t):
	var hull=t.game.world.ferry
	var player=t.p
	var i:int=t.frame
	if i==1:
		t.game.set_stage(t.game.RIVER)
		t.game.elapsed=79.17
		t.game.objective_t=0.
		t.game.wave=4
		player.collision_mask=0
		player.velocity=Vector3.ZERO
		player.arms.visible=false
		t.game.hud.visible=false
		for k in ["NoseCapping","NoseBolts","NoseStem"]:
			if not hull.parts.has(k):fails.append(k)
		var cap:Mesh=hull.parts.NoseCapping
		for j in cap.get_surface_count():
			if cap.surface_get_material(j)==hull.paint.mahogany:
				var sets=cap.surface_get_arrays(j)
				var uvs=sets[Mesh.ARRAY_TEX_UV]
				if not uvs or uvs.size()<512:fails.append("teak UVs")
				else:
					var spans:=Rect2(uvs[0],Vector2.ZERO)
					for uv in uvs:spans=spans.expand(uv)
					if spans.size.x<4. or spans.size.y<.34:fails.append("stretch")
					checked+=1
	hull.position=Vector3(24.47+.012*i,7.06,-155.64-.041*i)
	hull.rotation=Vector3(-.011*cos(i*.06),PI-.046,.018*sin(i*.051))
	var eye:=Vector3(-.283,3.519,7.661)
	var gaze:=Vector3(-.374,2.411,19.5)
	if i>66:
		eye=Vector3(-.14,3.524,7.947)
		gaze=Vector3(-.21,3.201,8.621)
	if i>114:
		eye=Vector3(.34,3.724,6.619)
		gaze=Vector3(.001,2.714,9.615)
	player.position=hull.to_global(eye)-Vector3.UP*1.63
	player.velocity=Vector3.ZERO
	t.face(hull.to_global(gaze))
	if i in [31,65,112,159]:t.picture("bow"+str(i))
	if i in [6,41,95,142]:
		for s in [-1,1]:
			hits(t,hull,Vector3(s*.574,4.,8.277),Vector3(s*.574,2.97,8.277),3.12,3.177)
			hits(t,hull,Vector3(.0,2.554,8.277),Vector3(s*.674,2.554,8.277),2.553,2.555)
		hits(t,hull,Vector3(.0,3.412,8.085),Vector3(.0,3.412,8.694),3.411,3.413)
		poses.append(hull.global_position)
	if i>=160:
		if poses[0].distance_to(poses[-1])<4.:fails.append("underway")
		print("CAPPING stations ",poses.size()," hits ",rays," boards ",checked," faults ",fails)
		t.done(fails.is_empty() and rays==20 and checked==1,"rail joins, UV span, washboards and moving stem")
