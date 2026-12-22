extends RefCounted
## Footprints of both animals across open gates, stairs and the street. Bake with --run=pawprint
## after changing walking collisions. Ballistic silhouettes are separate.
const FILE:="res://terrain/hunt.bin"
const ANCHOR:=Vector2(-5.,-145.)
const STEP:=.25
const WIDTH:=270
const ROWS:=663
const COUNT:=WIDTH*ROWS
const MASK:=1|8
const FLAGS:=[1,2]
const SIZE:=[Vector2(.65,1.94),Vector2(.44,1.01)]
var cells:=PackedByteArray()
var maps:=[]
var loaded:=false

static func cell(p:Vector2)->Vector2i:
	return Vector2i(((p-ANCHOR)/STEP).round())

static func point(id:Vector2i)->Vector2:
	return ANCHOR+Vector2(id)*STEP

static func valid(id:Vector2i)->bool:
	return id.x>=0 and id.y>=0 and id.x<WIDTH and id.y<ROWS

func open(id:Vector2i,kind:int)->bool:
	return valid(id) and (cells[id.y*WIDTH+id.x]&FLAGS[kind])!=0

func bake(world)->bool:
	var start:=Time.get_ticks_msec()
	var space:PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.DOWN,MASK)
	ray.hit_from_inside=true
	var body:=PhysicsShapeQueryParameters3D.new()
	body.collision_mask=MASK
	body.margin=.005
	var shapes:=[]
	for dim in SIZE:
		var s:=CapsuleShape3D.new()
		s.radius=dim.x+.044
		s.height=maxf(dim.y-.076,2.*s.radius)
		shapes.append(s)
	var ground:=PackedFloat32Array()
	ground.resize(COUNT)
	cells.resize(COUNT)
	for j in range(1,ROWS-1):
		for i in range(1,WIDTH-1):
			var at:=point(Vector2i(i,j))
			# The descent and station sit west of all playable road space.
			var stair:=at.x<37.881 and at.x>=23.98 and at.y>=-41.125 and at.y< -36.875
			var cellar:=stair or (at.x<24. and at.y>=-44.841)
			if not cellar and (at.y>-29.83 or at.x<15.):continue
			var ground_y:=7.72
			if cellar:ground_y=.72+(.5*(at.x-24.) if stair else .0)
			ray.from=Vector3(at.x,ground_y+1.923,at.y)
			ray.to=Vector3(at.x,ground_y-(1.061 if cellar else .584),at.y)
			var floor_hit:=space.intersect_ray(ray)
			if floor_hit.is_empty() or floor_hit.normal.y<.684:continue
			var foot:Vector3=floor_hit.position
			if cellar and foot.y>ground_y+.232:continue
			if not cellar and foot.y>7.93 and floor_hit.collider!=world.transit.walking and floor_hit.collider!=world.housing.foyer.walking:continue
			var index:=j*WIDTH+i
			ground[index]=foot.y
			for kind in 2:
				var capsule:CapsuleShape3D=shapes[kind]
				var rise:float=capsule.radius*(1./floor_hit.normal.y-1.)
				body.shape=capsule
				body.transform=Transform3D(Basis.IDENTITY,foot+Vector3.UP*(capsule.height*.5+.087+rise))
				if space.intersect_shape(body,1).is_empty():
					cells[index]|=FLAGS[kind]
	# Avoid disconnected rooms, sheer ledges and isolated pixels behind a fence.
	for k in COUNT:
		if cells[k]==0:continue
		for d in [1,-1,WIDTH,-WIDTH]:
			if cells[k+d] and ground[k]-ground[k+d]>.263:
				cells[k]=0
				break
	var entry:=cell(Vector2(44.,-43.))
	var id:=entry.y*WIDTH+entry.x
	for type in FLAGS:
		if not (cells[id]&type):return false
		var queue:=PackedInt32Array([id])
		var checked:=PackedByteArray()
		checked.resize(COUNT)
		checked[id]=1
		var first:=0
		while first<queue.size():
			var n:=queue[first]
			first+=1
			for d in [1,-1,WIDTH,-WIDTH]:
				var next:int=n+d
				if checked[next] or not (cells[next]&type):continue
				checked[next]=1
				queue.append(next)
		for k in COUNT:
			if not checked[k]:cells[k]&=~type
		print("PAWPRINT shape=",type," connected=",queue.size(),"/",COUNT)
		if queue.size()<14400:return false
	print("PAWPRINT ",Time.get_ticks_msec()-start," ms")
	var file:=FileAccess.open(FILE,FileAccess.WRITE)
	if not file:return false
	file.store_buffer(cells)
	file.close()
	return true

func prepare():
	if loaded:return
	cells=FileAccess.get_file_as_bytes(FILE)
	if cells.size()!=COUNT:
		push_error("Missing or incomplete street navigation")
		return
	for kind in 2:
		var field:=AStarGrid2D.new()
		field.region=Rect2i(0,0,WIDTH,ROWS)
		field.offset=ANCHOR
		field.cell_size=Vector2.ONE*STEP
		field.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		field.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		field.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		field.update()
		for j in ROWS:
			for i in WIDTH:
				var id:=Vector2i(i,j)
				if not open(id,kind):field.set_point_solid(id)
		maps.append(field)
	loaded=true


func nearest(p:Vector2,kind:int)->Vector2i:
	var here:=cell(p)
	here.x=clampi(here.x,1,WIDTH-2)
	here.y=clampi(here.y,1,ROWS-2)
	if open(here,kind):return here
	var best:=INF
	var found:=Vector2i(-1,-1)
	for radius in range(1,15):
		for dy in range(-radius,radius+1):
			for dx in range(-radius,radius+1,radius*2 if absi(dy)<radius else 1):
				var q:=here+Vector2i(dx,dy)
				if not open(q,kind):continue
				var distance:=point(q).distance_squared_to(p)
				if distance<best:
					found=q
					best=distance
		if best<pow((radius+.45)*STEP,2):break
	return found

func straight(a:Vector2,b:Vector2,kind:int)->bool:
	# Walk cells intersected by the line. An exact tie crosses a corner,
	# so both of its shoulder cells must be safe too.
	var f:=(a-ANCHOR)/STEP+Vector2(.5,.5)
	var g:=(b-ANCHOR)/STEP+Vector2(.5,.5)
	var travel:=g-f
	var start:=Vector2i(f.floor())
	var stop:=Vector2i(g.floor())
	if not valid(start) or not valid(stop):return false
	var dx:=signi(stop.x-start.x)
	var dy:=signi(stop.y-start.y)
	var x:=(1./absf(travel.x)) if dx else INF
	var y:=(1./absf(travel.y)) if dy else INF
	var ax:=(absf(f.x-start.x-(1 if dx>0 else 0))*x) if dx else INF
	var ay:=(absf(f.y-start.y-(1 if dy>0 else 0))*y) if dy else INF
	var index:=start.y*WIDTH+start.x
	var flag:int=FLAGS[kind]
	var u:=absi(start.x-stop.x)
	var v:=absi(start.y-stop.y)
	while u>0 or v>0:
		if (ax<ay and u>0) or v==0:
			index+=dx
			u-=1
			ax+=x
		else:
			if u>0 and absf(ay-ax)<.00001 and not cells[index+dx]&flag:return false
			index+=dy*WIDTH
			v-=1
			ay+=y
		if not cells[index]&flag:return false
	return true

func corner(p:Vector2,goal:Vector2,kind:int)->Vector2:
	if not loaded or straight(p,goal,kind):return goal
	var start:=nearest(p,kind)
	var end:=nearest(goal,kind)
	if start.x<0 or end.x<0 or start==end:return goal
	var steps:PackedVector2Array=maps[kind].get_point_path(start,end)
	if steps.is_empty():return goal
	# String-pull the first turn from the actual body position, never a
	# waypoint in a neighbouring cell. Recheck once the target has moved.
	var k:=1
	var furthest:=0
	while k<steps.size():
		if not straight(p,steps[k],kind):break
		furthest=k
		if k==steps.size()-1:break
		k=mini(k+5,steps.size()-1)
	for j in range(k-1,furthest,-1):
		if straight(p,steps[j],kind):
			furthest=j
			break
	if furthest==0 and p.distance_squared_to(steps[0])<.046:furthest=1
	return steps[furthest]