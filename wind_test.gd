extends RefCounted

var last_wire:=0
var last_leaf:=0
var wire:=-1
var leaf:=-1
var pause:=0
var held:=[]
var steps:=0
var issues:=[]
var plus:=.0
var coast:=.0
var inside:=.0
var moved:=.0
var earlier:=Vector3.ZERO
var first:=0
var witness:=0
var clips:=0

func snapshot(b):
	return [b.shelter,b.strength,b.interval,b.timer,b.swing,b.leaf_no,b.wire_no]

func teleport(t,at:Vector3):
	t.p.position=at
	t.p.velocity=Vector3.ZERO
	t.p.rotation.y=.0
	t.p.pitch=-.163

func tick(t):
	var g=t.game
	var p=t.p
	var a=g.sfx
	var b=a.breeze
	var w=g.world
	if g.mode==g.PAUSE:
		if snapshot(b)!=held:issues.append("changed during pause")
		pause+=1
		if pause==23:t.tap(KEY_ESCAPE)
		return
	var f:int=t.frame-pause
	if f==1:
		if not a.sounds.wind.stereo or a.sounds.wind.get_length()<23.:issues.append("stereo")
		for item in ["hawser0","hawser1","hawser2","hawser3","leafbuzz0","leafbuzz1","leafbuzz2","leafbuzz3","leafbuzz4"]:
			if not a.sounds.has(item):issues.append(item)
		if t.trace_preset.is_valid_int():b.rng.seed=t.trace_preset.to_int()
	if b.leaf_no!=last_leaf:
		if b.old_leaf==leaf or b.leaf_no!=last_leaf+1:issues.append("leaf sample")
		if b.speed<.77 or b.leaf_at.y>9.52 or b.leaf_at.distance_to(p.position)>9.31:issues.append("leaf coordinates")
		if not b.origin_leaf or b.origin_leaf.location.distance_to(b.leaf_at)>.245:issues.append("leaf lost")
		if first==0:first=f
		last_leaf=b.leaf_no
		leaf=b.old_leaf
		earlier=b.leaf_at
		print("DRIFT ",f," ",leaf," at ",earlier," speed ",b.speed)
	if is_instance_valid(b.selected) and b.origin_leaf and b.timer>2.12 and b.strength>.6:
		var x:Vector3=b.selected.global_position
		if x.distance_to(b.origin_leaf.location)>.247:issues.append("leaf drift")
		moved+=x.distance_to(earlier)
		earlier=x
		witness+=1
	if b.wire_no!=last_wire:
		if b.old_wire==wire or b.wire_no!=last_wire+1:issues.append("wire sample")
		if absf(sin(b.hinge_angle))>.056:issues.append("swing")
		var found:=false
		for row in w.overhead.drops:
			if row[0].global_position.distance_to(b.hinge)<.001:found=true
		if not found or p.position.distance_squared_to(b.hinge)>202.:issues.append("hanger")
		wire=b.old_wire
		last_wire=b.wire_no
		print("INSULATOR ",f," ",wire," at ",b.hinge," phase ",b.hinge_angle)
	match f:
		32:
			if a.wind.volume_db>-64. or b.strength>.003:issues.append("inside station")
			g.set_stage(g.COURT)
			g.wave=4
			teleport(t,Vector3(44.,7.753,-45.671))
		156:
			plus=a.wind.volume_db
			if b.shelter>.14 or b.strength<.813:issues.append("street")
		194:
			held=snapshot(b)
			t.tap(KEY_ESCAPE)
		383:
			teleport(t,w.transit.fleet[0].to_global(Vector3(.0,.791,-1.34)))
		497:
			inside=a.wind.volume_db
			print("BUS at ",p.position," shelter ",b.shelter," volume ",inside," street ",plus)
			if b.shelter<.61 or inside>plus-4.6:issues.append("bus shelter")
		532:
			teleport(t,Vector3(43.654,7.764,-69.68))
			t.key(KEY_W,true)
		648:
			t.key(KEY_W,false)
			teleport(t,Vector3(31.844,7.738,-89.922))
		1061:
			teleport(t,Vector3(30.42,7.748,-137.512))
			clips=last_wire+last_leaf
		1189:
			coast=a.wind.volume_db
			if b.shelter>.01 or b.strength<.614 or b.strength>.737:issues.append("pier")
			if last_wire+last_leaf!=clips:issues.append("off street")
			teleport(t,Vector3(0.,.09,4.632))
		1214:
			if b.strength>.001 or a.wind.volume_db> -63.:issues.append("return")
			if moved<.25 or first<36 or last_leaf<2 or last_wire<1 or pause!=23 or witness<21:issues.append("event count")
			print("GALE wires ",last_wire," turns ",b.swing," leaves ",last_leaf," follow ",witness," metres ",moved," gain ",plus," ",inside," ",coast," paused ",pause," issues ",issues.slice(0,7))
			t.done(issues.is_empty(),"street and sheltered air, wire reversals, leaf positions and pause")
	if f in [109,223,494,611,963,1120]:t.picture("flurry"+str(f))
