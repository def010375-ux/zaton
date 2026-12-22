extends RefCounted

var issues:=[]
var prepared:=[]
var primed:=false
var counts:=[0,0]
var contacts:=.0
var hinge:=.0
var lowest:=1.
var highest:=-1.
var sight:=0
var peak:=.0
var deepest:=.0
var near_tip:=.0
var proof:=0
var edge:=.0

func fault(key:String):
	if not issues.has(key):issues.append(key)

func verify(paper,j:int,bird):
	var image:Texture2D=bird.shade.get_shader_parameter("ink")
	if image!=(paper.NOTE if j==0 else paper.STUB):fault("ink")
	if (j==1)!=bird.shade.get_shader_parameter("stub"):fault("transfer")
	for item in bird.wings:
		var mesh:Mesh=item.mesh
		if mesh.surface_get_material(0)!=bird.shade:fault("tint")
		var data:=mesh.surface_get_arrays(0)
		for index in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
			var coords=data[index]
			if not coords or coords.size()<8:
				fault("chart")
				continue
			var rect:=Rect2(coords[0],Vector2.ZERO)
			for q in coords:rect=rect.expand(q)
			if rect.size.x<.19 or rect.size.y<.153:fault("ink size")
			proof+=1

func view(t,ship,paper,j:int,bird):
	var camera:Camera3D=t.p.cam
	var root:Node3D=bird.root
	var point:Vector3=root.global_position
	var sz:Vector2=camera.get_viewport().get_visible_rect().size
	var pos:Vector2=camera.unproject_position(point)/sz
	if camera.is_position_in_frustum(point):sight+=1
	deepest=maxf(deepest,pos.y)
	var delta:Vector3=ship.to_local(point)-paper.PLACES[j]
	contacts=maxf(contacts,delta.length())
	if pos.y>.902 or pos.x<.399 or pos.x>.904:fault("anchor off rail")
	lowest=minf(lowest,bird.angle.x)
	highest=maxf(highest,bird.angle.x)
	counts[j]+=1
	for side in 2:
		var panel:Node3D=bird.wings[side]
		var at:Vector3=paper.ROOTS[side]
		var far:=Vector3(-.072,-.005,.0)
		var pin:Vector3=root.to_global(at+far)
		hinge=maxf(hinge,pin.distance_to(panel.to_global(far)))
		var tip:=Vector3(-.084,.133,.106*(-1. if side==0 else 1.))
		var lifted:=panel.to_global(tip-at)
		var disp:=root.to_local(lifted)
		near_tip=maxf(near_tip,disp.y)
		peak=maxf(peak,absf(bird.spin[side]))
		if disp.y<.061 or absf(disp.z)<.019:fault("overfold")
		if not camera.is_position_in_frustum(lifted):fault("wing out of frame")
		for split in [-1,1]:
			var fork:=root.to_global(Vector3(-.131,.049+.007*split,.048*split))
			var hit:=camera.unproject_position(fork)/sz
			edge=maxf(edge,hit.y)
			if hit.x>.689 and hit.y>.887:fault("keys cover tail")

func tick(t):
	var game=t.game
	var p=t.p
	var ship=game.world.ferry
	var i:int=t.frame
	var mode:String=t.trace_preset
	var collected:=mode!="miss"
	var library=game.voyage.papers
	if i==1:
		if not library.prepared or library.stowed.size()!=2 or library.birds.size()!=0:
			t.done(false,"paper props not ready")
			return
		for j in 2:
			var bird=library.stowed[j]
			if bird.root.visible:fault("premature swallow")
			prepared.append([bird.root.get_instance_id(),bird.body.mesh,bird.wings[0].mesh,bird.wings[1].mesh])
		primed=true
	if collected and i<216:
		t.test_ticket()
		return
	var jump:=216 if collected else 1
	if i==jump:
		if p.arms.fare.taken!=collected or p.arms.fare.active:
			t.done(false,"transfer state")
			return
		game.set_stage(game.RIVER)
		game.elapsed=128.47 if mode=="late" else 105.18
		game.kills=6
		game.wave=4
		p.total_shots=30
		p.position=Vector3(30.093,7.77,-140.627)
		p.velocity=Vector3.ZERO
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
	if game.mode!=game.END:
		t.face(game.world.SIGNAL)
		if i==jump+25:game.finish()
		return
	var sheets=game.voyage.papers
	var count:int=2 if collected else 1
	if sheets.birds.size()!=count:
		t.done(false,"fold count")
		return
	if counts[0]==0:
		if not primed:fault("allocation")
		for j in 2:
			var bird=sheets.stowed[j]
			if bird.root.visible!=(j<count):fault("unused transfer")
			if prepared[j]!=[bird.root.get_instance_id(),bird.body.mesh,bird.wings[0].mesh,bird.wings[1].mesh]:fault("new paper mesh")
		if ship.paint.mahogany.get_shader_parameter("aboard")!=count:fault("shadow")
		for j in count:verify(sheets,j,sheets.birds[j])
	if i in [jump+107,jump+181,jump+381,jump+466,jump+751]:t.picture("letter"+str(i-jump))
	for j in count:view(t,ship,sheets,j,sheets.birds[j])
	if game.state_t>=14.1:
		if highest-lowest<.134 or peak<.35:fault("flutter")
		if contacts>.00019 or hinge>.00022 or sight!=counts[0]*count:fault("paper hinge")
		if proof!=count*4 or p.arms.fare.taken!=collected:fault("printed")
		print("SWALLOWS ",counts," print ",proof," hinge ",hinge," position ",contacts," angle ",lowest,"..",highest," spin ",peak," height ",near_tip," screen ",deepest," tails ",edge," faults ",issues)
		t.done(issues.is_empty(),"letter, issued stub, UVs, two moving folds, camera and rail contact")
