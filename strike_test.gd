extends RefCounted

const CHECKS:=[
	[Vector3(3.887,.739,5.25),Vector3(4.899,2.127,5.261),0,0],
	[Vector3(5.123,.739,3.223),Vector3(6.11,1.447,3.175),1,0],
	[Vector3(30.084,7.749,-136.47),Vector3(30.084,7.72,-137.338),2,0],
	[Vector3(3.674,.749,5.29),Vector3(4.893,2.03,5.284),0,1],
	[Vector3(5.169,.737,3.192),Vector3(6.113,1.421,3.142),1,2]]
var stopped:=0
var paused_at:=Vector3.ZERO
var snapshot:=0
var words:=[]
var inspected:=0
var verified:=0
var errors:=0
var actual:={}
func cue(k:String):
	if k in ["pock","ding","splinter"]:words.append(k)

# Compare the live physics result with the triangle's own vertex paint
# selector, independent of the cumulative ranges used at run time.
func grouped(t):
	var test:=preload("res://struck_face.gd").new()
	var space:PhysicsDirectSpaceState3D=t.p.get_world_3d().direct_space_state
	var seen:={}
	for body in t.game.world.find_children("*","StaticBody3D",true,false):
		if body.collision_layer!=16:continue
		for child in body.get_children():
			if child is not CollisionShape3D or not child.shape or not child.shape.has_meta(&"source_mesh"):continue
			var mesh:Mesh=child.shape.get_meta(&"source_mesh")
			if seen.has(mesh) or not mesh.has_meta(&"end_indices"):continue
			seen[mesh]=true
			var m:Material=mesh.surface_get_material(0)
			var paints:Array=m.get_meta(&"recipes")
			var data:=mesh.surface_get_arrays(0)
			var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
			var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
			for i in range(0,indices.size(),maxi(1,floori(indices.size()/75.))*3):
				var a:Vector3=child.to_global(vertices[indices[i]])
				var b:Vector3=child.to_global(vertices[indices[i+1]])
				var c:Vector3=child.to_global(vertices[indices[i+2]])
				var n:Vector3=(c-a).cross(b-a)
				if n.length()<.00043:continue
				n=n.normalized()
				var point:Vector3=(a+b+c)/3.
				var q:=PhysicsRayQueryParameters3D.create(point+n*.0121,point-n*.0063,16)
				var result:=space.intersect_ray(q)
				if not result or result.collider!=body:continue
				if body.shape_owner_get_owner(body.shape_find_owner(result.shape))!=child:continue
				if point.distance_to(result.position)>.00036:continue
				inspected+=1
				var ix:int=result.get("face_index",-1)
				if ix!=i/3:continue
				test.pick(result,-n)
				var expected:Material=paints[roundi(colors[indices[i]].a*255.)]
				if test.surface(mesh,ix)!=expected:
					errors+=1
				else:
					verified+=1
					actual[test.last]=actual.get(test.last,0)+1
			if seen.size()>=26:break
		if seen.size()>=26:break
	print("INDEX seen ",seen.size()," requests ",inspected," unique ",actual.size()," correct ",verified," wrong ",errors," recovered ",test.picked," grouped ",test.grouped," keys ",actual.keys())

func tick(t):
	var f:int=t.frame
	var p=t.p
	var game=t.game
	var tools=game.impacts
	if f==1:
		game.sfx.event.connect(cue)
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		seed(27011)
		t.tap(KEY_F)
	if f==3:grouped(t)
	var slot:=floori((f-1)/118.)
	var time:=posmod(f-1,118)
	if slot<CHECKS.size():
		var row:Array=CHECKS[slot]
		var material:int=row[2]
		var label:=str(slot)+"_"+String(tools.face.NAMES[material])
		if time==0:
			p.position=row[0]
			t.tap(KEY_1+row[3])
			if p.torch.visible==(slot==2):t.tap(KEY_F)
			snapshot=game.marks.size()
		if time==3:t.face(row[1])
		if time==27:t.picture(label+"_before")
		if time==28:t.mouse(true)
		if time==29:
			t.mouse(false)
			print("STRIKE #",slot," key ",tools.face.last," body ",tools.face.object," medium ",tools.face.kind," normal ",tools.face.normal," grain ",tools.face.axis," shots ",p.total_shots," marks ",game.marks.size()," sounds ",words)
			if tools.face.kind!=material or game.marks.size()==snapshot:
				t.done(false,label+" selection")
				return
			var mark:Decal=tools.most_recent
			if not mark.texture_normal or not mark.texture_albedo or mark.global_basis.y.dot(tools.face.normal)<.999 or mark.global_basis.determinant()<.999:
				t.done(false,"unprojected or inverted mark")
				return
			if tools.shards.is_empty() or tools.clouds.is_empty() or words.is_empty() or words.back()!=tools.KEYS[material]:
				t.done(false,"missing material response")
				return
		if slot==0:
			if time==34:
				paused_at=tools.shards.front().at
				t.tap(KEY_ESCAPE)
			if time>34 and time<=45:
				if paused_at!=tools.shards.front().at:
					t.done(false,"fleck advanced in pause")
					return
				stopped+=1
				if time==45:t.tap(KEY_ESCAPE)
		if time in [28,30,31,33,49,59,68,82,106]:t.picture(label+"_"+str(time-28))
		if time==115:
			if tools.grains.visible_instance_count or tools.slivers.visible_instance_count:
				t.done(false,"particles failed to expire")
				return
	elif time==0:
		print("IMPRINT marks ",game.marks.size()," strikes ",tools.strikes," chips ",tools.fragments," sparks ",tools.sparks," clouds ",tools.airborne," recovered ",tools.face.picked," unknown ",tools.face.missing," triggers ",words)
		t.done(verified>80 and actual.size()>=4 and errors==0 and tools.face.missing==0 and tools.face.picked>0 and tools.echoes==7 and tools.strikes==[12,4,1] and stopped==11 and game.marks.size()==17 and tools.sparks>25,"live material indices, stone, metal, wood, three shots and two spreads")