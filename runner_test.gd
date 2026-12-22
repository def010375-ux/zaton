extends RefCounted

## Follow the running and turning inputs through a chase. The same test
## also exercises the reverse path all the way through the carriage.
var g
var p
var profile:=""
var after_signal:=-1.
var after_health:=-1.
var resting:=0
var best_return:=-1.
var recalls:=0
var under_fire:=false
var alerted:=-1.
var flare_pause:=0
var frozen:=[]
var circuits:=0
var minimum_chase:=INF
var reactive:=0
var paths:=[]
var last_point:=Vector2.ZERO
var last_dist:=.0
var rapid:=false
var evade:=false
var back:=false
var nearest:=INF
var overlap:=INF
var pairs:={}
var nearest_border:=INF
var previous:=Vector2.ZERO
var actual:=.0
var last_progress:=.0
var reached:=0
var failures:=[]
var opening:=-1.
var hits:=0
var counter:=0
var slash:=.0
var side:=1.
var gate:=-1.
var stall:=false
var opening_hp:=.0
var shore:=-1.
var seed_key:=0

func plane(v:Vector3)->Vector2:
	return Vector2(v.x,v.z)

func setup(t):
	g=t.game
	p=t.p
	profile=t.trace_preset
	if not profile:profile="fullback" if t.mode=="homeward" else ("dodgereturn" if t.mode=="hunt_again" else "dodge")
	seed_key=profile.get_slice("-",1).to_int()
	if not seed_key:seed_key=468
	seed(seed_key)
	p.position=Vector3(38.,7.74,-39.)
	g.world.open_gate()
	g.world.gate.position.y=g.world.DECK+3.46
	g.set_stage(g.ASCENT)
	g.stage_t=3.
	back="back" in profile
	rapid=not "walk" in profile
	evade="dodge" in profile
	for i in range(11,t.ROUTE.size()):paths.append(plane(t.ROUTE[i]))
	if "left" in profile:
		for k in range(1,4):paths[k].x=42.837
	if "right" in profile:
		for k in range(1,4):paths[k].x=45.08
	if "bypass" in profile:
		paths.insert(1,Vector2(45.019,-45.37))
		paths[2].x=43.307
		paths[3].x=42.893
		paths[5]=Vector2(30.496,-82.317)
		paths[6]=Vector2(29.647,-100.781)
	if "end" in profile:
		p.position=Vector3(30.73,7.77,-99.)
		g.wave=4
		g.set_stage(g.COURT)
		paths=paths.slice(5)
		g.spawn(1,Vector3(26.,7.76,-112.75))
	if "two" in profile:
		p.position=Vector3(43.51,7.77,-75.621)
		g.wave=4
		g.set_stage(g.COURT)
		paths=paths.slice(4)
		g.spawn(0,Vector3(32.75,7.76,-94.25))
		g.spawn(1,Vector3(42.5,7.76,-106.25))
	if "tail" in profile:
		p.position=Vector3(30.69,7.77,-113.575)
		g.wave=4
		g.set_stage(g.COURT)
		paths=paths.slice(6)
		g.spawn(1,Vector3(30.57,7.76,-106.73))
		if "heavy" in profile:g.spawn(0,Vector3(30.63,7.76,-105.08))
	if back:
		var retreat:=[Vector2(44.,-39.),Vector2(38.,-39.),Vector2(22.5,-39.),Vector2(18.,-39.),Vector2(18.,-19.)]
		paths=[paths[0],Vector2(44.,-47.77)]+retreat
		if "deep" in profile:
			paths=[paths[0],Vector2(44.,-58.33)]+retreat
		if "late" in profile:
			paths=retreat
			p.position=Vector3(44.,7.741,-57.)
			g.wave=4
			g.set_stage(g.COURT)
			g.spawn(1,Vector3(44.,7.77,-66.43))
		if "full" in profile or "car" in profile:
			paths+=[Vector2(18.,-9.83),Vector2(12.,-9.83),Vector2(7.556,-9.736),Vector2(7.57,-1.98)]
			if "full" in profile:paths+=[Vector2(0.,-1.97),Vector2(.0,10.)]
			if "round" in profile:
				paths+=[Vector2(.0,-1.97),Vector2(7.57,-1.98),Vector2(7.556,-9.736),Vector2(12.,-9.83),Vector2(18.,-9.83),Vector2(18.,-39.),Vector2(43.,-39.)]
	if "clean" in profile:g.hud.visible=false
	last_point=plane(p.position)
	previous=last_point
	print("TRACK ",profile," paths ",paths)

func course(t,dt:float)->Vector2:
	var pos:=plane(p.position)
	if reached>=paths.size():return Vector2.ZERO
	var target:Vector2=paths[reached]
	var travel:Vector2=target-last_point
	var dist:float=pos.distance_to(target)
	var behind:bool=(pos-last_point).dot(travel)>=travel.length_squared() and dist<2.2
	if dist<.335 or behind:
		last_point=target
		reached+=1
		t.index=reached
		last_progress=g.elapsed
		last_dist=199.
		print("MARK ",reached," t ",snappedf(g.elapsed,.01)," hp ",p.hp," pos ",p.position)
		if reached>=paths.size():return Vector2.ZERO
		target=paths[reached]
		dist=pos.distance_to(target)
	if dist<last_dist-.041:
		last_dist=dist
		last_progress=g.elapsed
	var dir:=pos.direction_to(target)
	if not evade:return dir
	slash=maxf(.0,slash-dt)
	if slash<.018:
		for i in g.enemies.size():
			var c=g.enemies[i]
			var delta:=plane(c.position)-pos
			var toward:=dir.dot(delta)
			if toward<.04 or toward>4.63 or c.state==c.DEAD or c.state==c.STAGED:continue
			var s:=Vector2(-dir.y,dir.x)
			if absf(s.dot(delta))>1.911:continue
			var offset:float=1. if s.dot(delta)<.0 else -1.
			if not g.world.hunt.straight(pos,pos+dir*.84+s*offset*1.71,1):offset*=-1.
			side=offset
			slash=.337
			break
	if slash>.0:dir=dir.rotated(side*.846*minf(1.,slash*11.74))
	return dir


func audit(t):
	var here:=plane(p.position)
	var distance:=here.distance_to(previous)
	actual+=distance
	previous=here
	if g.stage==g.RIVER and shore<.0:shore=g.elapsed
	if g.stage==g.RESCUE and opening<.0:
		opening=g.elapsed
		opening_hp=p.hp
	if p.position.y<1.88 and gate<.0:gate=g.elapsed
	if distance>.172 or p.position.y<-.123:failures.append("motion")
	var locations:=[]
	var stalking:=0
	var a:=INF
	for i in g.enemies.size():
		var c=g.enemies[i]
		if c.state==c.DEAD:continue
		if c.den and c.den.calm:continue
		if c.entrance and c.entrance.active:continue
		if c.position.y<-.371 or not c.position.is_finite():failures.append("fall")
		stalking+=1
		var delta:Vector3=c.position-p.position
		var r:float=c.hurt_collider.shape.radius
		a=minf(a,delta.length())
		if delta.length()<nearest:
			nearest=delta.length()
		nearest_border=minf(nearest_border,delta.length()-.32-r)
		for k in range(i):
			var other=g.enemies[k]
			if other.state==other.DEAD or other.state==other.STAGED:continue
			var separation:float=c.position.distance_to(other.position)-r-other.hurt_collider.shape.radius
			overlap=minf(overlap,separation)
			if separation<-.053:
				counter+=1
				var pair:=str(k)+"_"+str(i)
				pairs[pair]=int(pairs.get(pair,0))+1
				if separation<-.151:t.picture("bump"+pair)
		if t.frame%30==5:
			locations.append([i,c.state,snappedf(c.position.x,.01),snappedf(c.position.y,.01),snappedf(c.position.z,.01),snappedf(c.pace,.01),c.attack_count,c.maul.contacts,c.reroutes])
	circuits=maxi(circuits,stalking)
	if back and p.position.z> -13.1 and p.position.x<8.9:minimum_chase=minf(minimum_chase,a)
	if t.frame%30==5 and not locations.is_empty() and t.trace_fire:
		print("TRACK ",snappedf(g.elapsed,.01)," ",reached," ",p.position," ",p.hp," actors ",locations)
	if t.capture:
		if t.frame%63==31:t.picture("runner"+str(t.frame))
		if a<3.1:t.picture("pass"+str(reached))
	if stall or p.hp<=.0:return
	if reached<paths.size() and g.elapsed-last_progress>5.3:
		stall=true
		t.picture("blocked")
	if p.hp<100.-hits*17.99:hits+=1

func flight_pose():
	var state_values:=[]
	for run in g.pack.runners:
		state_values.append([run.elapsed,run.c.global_transform,run.c.rig.focus,run.c.state])
	return state_values

func flare_audit(t)->bool:
	if g.mode==g.PAUSE:
		if frozen!=flight_pose():failures.append("unfrozen")
		flare_pause+=1
		if flare_pause>=17:t.tap(KEY_ESCAPE)
		return true
	if not g.pack.scattered:return false
	if after_signal<.0:
		after_signal=g.elapsed
		after_health=p.hp
	if flare_pause==0 and g.elapsed-after_signal>.231 and not "clean" in profile:
		frozen=flight_pose()
		t.tap(KEY_ESCAPE)
		return true
	resting=0
	recalls=0
	for run in g.pack.runners:
		if run.resting:resting+=1
		if run.called_back:
			recalls+=1
			if alerted<.0:alerted=g.elapsed
		elif run.c.state!=run.c.DEAD:
			if run.c.maul.open or run.c.state!=run.c.RETREAT:failures.append("active attack under flare")
		if run.waypoint>0.:best_return=maxf(best_return,run.waypoint)
	if not "return" in profile:
		if p.hp!=after_health and not g.boarding.active:failures.append("hit after launch")
	elif g.elapsed-after_signal>8.38:
		under_fire=true
		var end:=Vector3(30.58,7.77,-108.02)
		t.face(end+Vector3.UP*1.14)
		t.key(KEY_W,p.position.z<end.z)
		t.key(KEY_SHIFT,true)
		if p.hp<after_health:
			finish(t,"recalled")
		elif g.elapsed-after_signal>21.:
			failures.append("no response on return")
			finish(t,"lost")
		return true
	return false

func finish(t,outcome:String):
	if counter>0 or nearest_border<-.045:failures.append("penetration")
	if outcome=="blocked":failures.append("blocked")
	var creatures:=[]
	for c in g.enemies:
		reactive+=c.spacing.turns+c.spacing.yields
		creatures.append([c.maul.attempts,c.maul.contacts,c.reroutes,str(c.position)])
	if t.mode=="homeward" and profile=="fullback":
		if outcome!="death" or reached!=paths.size() or minimum_chase>2.12 or gate<0. or actual<110.:
			failures.append("incomplete pursuit")
	elif t.mode=="stampede" and profile=="dodge":
		if opening<0. or circuits<5 or reached!=paths.size() or actual<103. or reactive==0:
			failures.append("pack never reached pier")
	if not back and after_signal>=.0 and outcome!="death":
		if "return" in profile:
			if not recalls or not under_fire or outcome!="recalled":failures.append("no second approach")
		elif outcome!="aboard" or resting!=g.pack.runners.size() or recalls or best_return>15.:
			failures.append("retreat")
		if not "clean" in profile and flare_pause!=17:failures.append("no pause under flash")
	if t.mode in ["stampede","hunt_again"] and profile in ["dodge","dodgereturn"] and (after_signal<.0 or after_health<1. or g.pack.runners.size()!=5):
		failures.append("unlit")
	var result:={"profile":profile,"fled":g.pack.runners.size(),"resting":resting,"health_after":after_health,"turn_sec":best_return,"return":recalls,"circuits":circuits,"avoid":reactive,"end":outcome,"time":g.elapsed,"hp":p.hp,"mark":reached,"shore":shore,"signal":opening,"hp_signal":opening_hp,"gate":gate,
		"motion":actual,"closest":nearest,"shell":nearest_border,"gap":overlap if is_finite(overlap) else null,"overlap_ticks":counter,"at":str(p.position),"enemies":creatures,"pair":pairs,"fail":failures.slice(0,5)}
	print("RUNNER ",JSON.stringify(result))
	t.done(failures.is_empty(),"escape "+profile+" outcome "+outcome)

func tick(t):
	if t.frame==1:setup(t)
	if t.frame<3:return
	if flare_audit(t):return
	audit(t)
	if g.mode==g.DEATH:
		finish(t,"death")
		return
	if stall:
		finish(t,"blocked")
		return
	if g.mode==g.END:
		finish(t,"aboard")
		return
	if g.elapsed>69.:
		finish(t,"waiting")
		return
	var move:=course(t,1./60.)
	if not move.is_zero_approx():
		t.key(KEY_SHIFT,rapid)
		t.key(KEY_W,true)
		t.face(p.cam.global_position+Vector3(move.x,-.088,move.y)*7.24)
		return
	t.key(KEY_W,false)
	t.key(KEY_SHIFT,false)
	if back:
		if g.elapsed-last_progress>11.:
			finish(t,"lost")
			return
		t.face(Vector3(18.,2.214,-38.6))
		return
	if g.stage==g.RIVER:
		t.face(g.world.SIGNAL)
		t.tap(KEY_E)
		return
	if g.stage==g.RESCUE:
		if "look" in profile and g.stage_t<23.:
			t.face(Vector3(30.166,8.574,-136.07))
			if t.capture and t.frame%12==1:t.picture("stern"+str(t.frame))
			return
		var board=g.boarding
		if board.ready and not board.active:
			t.face(Vector3(30.128,9.313,-145.412))
			t.key(KEY_W,true)
			if board.near:
				t.key(KEY_W,false)
				t.tap(KEY_E)
