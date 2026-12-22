extends RefCounted

## Checks the very first controlled tick after the plate is removed, then
## redeploys a prepared rig at a new position, on a fresh game and a restart.
func verify(t):
	var g=t.game
	var p=g.player
	if t.frame==1:
		var graphical:=DisplayServer.get_name()!="headless"
		if g.loading or g.get_tree().paused or not g.get_parent().delivered:
			t.done(false,"handoff")
			return
		if g.elapsed!=.0 or g.stage_t!=.0 or g.mode!=g.PLAY or g.stage!=g.FIND or not g.enemies.is_empty() or g.first:
			t.done(false,"simulation advanced before ready")
			return
		if g.bench_views!=(5 if graphical else 0) or not g.world.station.visible or g.world.outdoors.visible or g.world.indoors.visible or g.world.river.visible:
			t.done(false,"visibility on first frame")
			return
		if not p.position.is_equal_approx(Vector3(0,.08,10)) or p.weapon or p.torch.visible or p.reload_time>0. or p.hp!=100 or p.total_shots or p.primary or p.use_pressed or p.look!=Vector2.ZERO:
			t.done(false,"starting position, input, weapon or vitals")
			return
		if graphical and (g.world.water.plane_index!=0 or not g.world.water.bodies[0].visible or g.world.water.bodies[1].visible):
			t.done(false,"water after preview")
			return
		if g.scatter.break_count!=0 or g.scatter.splinters.visible_instance_count!=0 or not g.world.exit_sign.shaded:
			t.done(false,"impact effects during preview")
			return
		if g.stowed[0].size()!=2 or g.stowed[1].size()!=4:
			t.done(false,"size of initial population")
			return
		for group in g.stowed:
			for c in group:
				if c.is_visible_in_tree() or not c.hurt_collider.disabled or (c.collision_layer|c.collision_mask)!=0 or c.attack_count>0 or c.alert:
					t.done(false,"non-dormant body")
					return
		var ray:=PhysicsRayQueryParameters3D.create(Vector3(-.69,.67,9),Vector3(-.69,.67,2),4)
		if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			t.done(false,"unseen collider on tracks")
			return
		var cached=g.stowed[0].front()
		var start:=Vector3(.34,.0,5.25)
		var fresh=g.spawn(0,start,true)
		if fresh!=cached or g.enemies!=[cached] or not fresh.visible or not fresh.position.is_equal_approx(start) or fresh.collision_layer!=4 or fresh.hurt_collider.disabled or fresh.state!=fresh.STAGED:
			t.done(false,"staged actor transfer")
			return
	elif t.frame==3:
		var query:=PhysicsRayQueryParameters3D.create(Vector3(.34,.67,9),Vector3(.34,.67,2),4)
		var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider!=g.enemies[0] or g.stowed[0].size()!=1 or g.stowed[1].size()!=4:
			t.done(false,"missing collision on activated body")
			return
		if t.restarted:
			t.done(true,"first frame, environment, sleeping bodies, pair of spawns and reload")
		else:
			Engine.set_meta("zaton_qa_restart",true)
			g.restart()
