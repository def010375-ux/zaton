extends RefCounted

var angular:=.0
var rear:=.0
var rebound:=.0
var rest:=-1
var exposure:=.0
var last:=0
var shown:=0
var count:=0
var fade:=.0
var held:=Vector3.ZERO
var centre:=.0
var flashes:=0
var smoke:=0
var record:=[]
var cuff=preload("res://cuff_test.gd").new()
var right=preload("res://sight_test.gd").new()

func tick(t):
	var f:int=(t.frame-1)%192+1
	var i:=floori((t.frame-1)/192.)
	var p=t.p
	var a=p.arms
	var result=a.action
	var light=a.firelight
	var name1:String=["pistol","shot","rifle"][mini(2,i)]
	t.game.objective_t=0.
	t.game.line_t=0.
	if t.frame==1:
		if t.trace_preset in ["outside","side"]:
			p.position=Vector3(31.,7.753,-88.4)
			t.face(Vector3(29.72,8.874,-131.))
		elif t.trace_preset in ["dark","torch"]:
			p.position=Vector3(18.,.743,-12.1)
			t.face(Vector3(18.47,2.,-31.))
			if t.trace_preset=="torch":t.tap(KEY_F)
	if i>2:
		print("PLUMES ",light.burnt," visible ",flashes," smoke ",smoke," barrel delta ",centre," still ",count," openings ",record)
		t.done(cuff.report() and record.size()==3 and p.total_shots==10 and light.burnt==52 and light.serial==10 and flashes>28 and centre<.00031 and smoke>190 and count==27 and not light.hot and light.points.is_empty() and light.residue.is_empty() and light.sparks.visible_instance_count==0 and light.kindled==58,"three recoil responses, bursts, smoke, sight recovery, pause")
		return
	if f==1:
		t.tap(KEY_1+i)
		angular=.0
		rear=.0
		rebound=.0
		rest=-1
		exposure=.0
		last=p.total_shots
		shown=0
		fade=.0
		return
	cuff.sample(p,t.frame)
	if f==23:t.picture(name1+"ready")
	if f in [27,103]:t.mouse(true)
	if f in [28,104]:t.mouse(false)
	# Pause after the final discharge. Esc deliberately clears input,
	# including a pending burst, during gameplay as well.
	var stop:=41 if i==2 else 29
	if f==stop:
		fade=light.held
		held=result.bump
		if not light.source.visible or light.points.is_empty():
			t.done(false,"delayed flare")
			return
		t.tap(KEY_ESCAPE)
	if f>stop and f<=stop+9:
		if fade!=light.held or result.bump!=held:
			t.done(false,"projectile effects ran during pause")
			return
		count+=1
		if f==stop+9:t.tap(KEY_ESCAPE)
	if t.game.mode==t.game.PAUSE:return
	var hip:=f-27-(9 if f>=stop+9 else 0)
	if hip in [0,1,2,3,4,5,6,9,13,19,26,34]:
		t.picture(name1+"hip"+str(hip))
	if f in [100,103,104,105,106,108,109,110,112,115,117,121,126,133]:
		t.picture(name1+"eye"+str(f-103))
	if light.source.visible:
		flashes+=1
		var forward:Vector3=light.source.global_transform*Vector3(.0,.0,.5)
		var origin:Vector3=a.slots[i].to_global(a.sockets[i])
		centre=maxf(centre,forward.distance_to(origin))
		if light.light.light_energy>0.:
			exposure=maxf(exposure,light.light.light_energy)
			shown+=1
	if light.smoke.visible_instance_count>0:smoke+=1
	if hip>0 and f<97:
		rear=maxf(rear,result.offset.z)
		angular=maxf(angular,result.bump.x)
		rebound=minf(rebound,result.bump.x)
		if hip>6 and angular>.02 and rest<0 and result.bump.length()<.0019 and result.offset.length()<.0012:
			rest=hip
	if f==90:
		print("RECOVERY ",name1," peak ",snappedf(rad_to_deg(angular),.01)," recoil ",rear," rebound ",rebound," frames ",rest," light ",exposure," frames ",shown)
		if rest<=6 or rest>=54 or angular<.033 or rear<.031 or exposure<2.1 or p.total_shots-last!=(3 if i==2 else 1):
			t.done(false,"pulse and release")
			return
		record.append(rest)
		right.shoulder(t,true)
	if f==155:right.shoulder(t,false)
	if f==187:
		if light.source.visible or light.light.visible or light.bounce.visible or not light.points.is_empty() or light.smoke.visible_instance_count>0 or light.sparks.visible_instance_count>0 or result.bump.length()>.0002:
			t.done(false,"combustion not reset")
			return
