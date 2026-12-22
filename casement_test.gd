extends RefCounted

## Each bay is sampled through its window, sill, lintel and jamb. A local
## signature allows a direct check against the unpartitioned estate.
func verify(t)->bool:
	var house=t.game.world.housing
	var bodies:=0
	var shapes:=0
	var largest:=0
	var registry:={}
	for body in house.get_children():
		if not body is StaticBody3D or body.collision_layer!=16:continue
		bodies+=1
		shapes+=body.get_child_count()
		largest=maxi(largest,body.get_child_count())
		for c in body.get_children():
			if c.disabled or not c.shape:return false
			if not registry.has(c.shape):registry[c.shape]=1
	if house.detail_limit>0 and largest>house.detail_limit:return false
	var depths:=PackedInt32Array()
	var hits:=0
	var behind:=0
	var space:PhysicsDirectSpaceState3D=house.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.new()
	ray.collision_mask=16
	var patch:=[Vector2(-1.336,.864),Vector2(.873,2.411),Vector2(-.171,1.418),Vector2(.511,1.932),Vector2(.0,.434),
		Vector2(-.623,.982),Vector2(-1.11,1.746),Vector2(.327,2.74),Vector2(1.452,1.21),
		Vector2(-.833,.926),Vector2(.453,1.517),Vector2(-.374,1.632),Vector2(1.342,2.961),Vector2(-1.454,.15),
		Vector2(.217,.822),Vector2(.382,1.527),Vector2(.13,2.218)]
	for address in house.houses:
		var b:Node3D=house.houses[address]
		var extent:Vector2=b.get_meta("extent")
		for i in roundi(extent.x/house.PW):
			for j in roundi(extent.y/house.PH):
				for sample in patch:
					var centre:=Vector3((i+.5)*house.PW-extent.x*.5+sample.x,j*house.PH+sample.y,.0)
					ray.from=b.to_global(centre+Vector3.BACK*2.293)
					ray.to=b.to_global(centre+Vector3.FORWARD*4.86)
					var hit:=space.intersect_ray(ray)
					var depth:=-1
					if hit and hit.collider.get_parent()==house:
						hits+=1
						depth=roundi(ray.from.distance_to(hit.position)*1000.)
						if depth>2800:behind+=1
					depths.append(depth)
	print("BAYS houses=",house.houses.size()," groups=",bodies," largest=",largest," shapes=",shapes," stock=",registry.size()," probes=",depths.size()," hits=",hits," inside=",behind," fingerprint=",hash(depths))
	if t.out!="" and OS.get_cmdline_user_args().has("--store-probes"):
		DirAccess.make_dir_recursive_absolute(t.out)
		var file:=FileAccess.open(t.out+"/bays.bin",FileAccess.WRITE)
		if file:
			file.store_buffer(depths.to_byte_array())
			file.close()
	return shapes==3113 and registry.size()>32 and behind>80 and hits>depths.size()*.652
