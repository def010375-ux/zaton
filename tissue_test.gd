extends RefCounted

var inspected:=0
var skin:=0
var fixed:=0
var tissue:={}
var bones:={}
var plate:=0
var mouth:=0
var shots:=0
var guard:=0
var totals:=[]
var chosen:=[]
var target:Vector3
var initial:=.0
var c
var lens:=0
const STAGE:=[Vector3(18.,.72,-19.45),Vector3(44.,7.737,-49.)]
const SHOTS:=[30,66,103,145,187]

func examine(t,kind:int):
	# A front view through the real level. Include gaps and thin features.
	var p=t.p
	var origin:Vector3=p.cam.global_position
	var w:=1.333 if kind==0 else .722
	var h:=2.17 if kind==0 else 1.24
	for row in 24:
		for col in 32:
			var point:Vector3=STAGE[lens]+Vector3(lerpf(-w,w,(col+.25)/32.),lerpf(.039,h,(row+.44)/24.),-.337)
			var direction:=origin.direction_to(point)
			var hit:Dictionary=p.trace(origin,direction)
			if not hit or hit.collider!=c:continue
			inspected+=1
			if hit.blend:skin+=1
			else:fixed+=1
			bones[hit.part]=bones.get(hit.part,0)+1
			tissue[hit.tissue]=tissue.get(hit.tissue,0)+1
			if hit.plate:plate+=1
			if hit.tissue in ["lip","maw","gums","fang","tongue"]:mouth+=1
			if direction.dot(hit.normal)>.001 or not hit.rest.is_finite() or not hit.position.is_finite() or hit.normal.length()<.983:
				t.done(false,"invalid surface basis")
				return
			var stop:=origin.distance_to(hit.position)-.0047
			if c.zones.ray(c.rig,origin,direction,stop):
				t.done(false,"intersection before surface under shortening")
				return
	print("SILHOUETTE ",kind," rays ",inspected," deform ",skin," rigid ",fixed," plate ",plate," mouth ",mouth," joints ",bones," tags ",tissue)

func pick(i:int)->Vector3:
	var h:bool=c.kind==0
	var key:StringName=["Head","ForeR","Head","Head","Head"][i] if h else ["Head","Spine","Spine","Head","Head"][i]
	var points:=[Vector3(-.564,1.43,-.82),Vector3(.986,.674,-.246),Vector3(.104,1.566,-1.286),Vector3(.0,1.03,-.784),Vector3(.0,1.55,-1.226)]
	if not h:points=[Vector3(.0,.693,-1.218),Vector3(.16,.631,-.456),Vector3(.0,.74,-.24),Vector3(.0,.723,-1.),Vector3(.0,.683,-1.)]
	return c.rig.to_global(c.rig.warped(key,points[i]))

func tick(t):
	var f:int=t.frame
	var game=t.game
	var p=t.p
	game.line_t=.0
	game.objective_t=.0
	var kind:=0 if f<=312 else 1
	var tick_id:=posmod(f-1,312)
	if f==1:
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		seed(9216)
		for j in 5:game.world.gallery.illuminate(j,true)
	if tick_id==0:
		lens=kind if not "swap" in t.trace_preset else 1-kind
		var distance:=3.46 if kind==0 else 2.92
		p.position=STAGE[lens]+Vector3.BACK*distance
		c=game.spawn(kind,STAGE[lens],true)
		c.phase=3.271
		c.rig.breath=2.12
		c.animate(.016)
		if not c.zones.prepared:
			t.done(false,"skin table unavailable")
			return
		if p.torch.visible!=(lens==0 and not "dark" in t.trace_preset):t.tap(KEY_F)
		if "full" in t.trace_preset:p.arms.visible=false
		t.face(c.rig.to_global(c.rig.focus))
		initial=c.hp
		shots=0
	if tick_id==9:
		examine(t,kind)
		if t.ended:return
	var label:="bell" if kind==0 else "skimmer"
	if tick_id==18:t.picture(label+"_ready")
	if c.state==c.DEAD:
		var frame:=roundi(c.death_t*60.)
		if frame in [1,3,7,10,15,20,28,32,41,57,79,107]:t.picture(label+"_down"+str(frame))
		if tick_id==311:
			if game.kills!=kind+1:
				t.done(false,"kill repeated")
				return
			totals.append(shots)
			if kind==0:
				game.enemies.erase(c)
				c.queue_free()
			else:
				print("CONTACT ",inspected," points, plates ",plate," maw ",mouth," blend ",skin," rigid ",fixed," shots ",totals," headshots ",p.headshots," keys ",chosen)
				t.done(plate>7 and mouth>8 and skin>78 and fixed>78 and tissue.size()>11 and bones.size()>6 and guard>=1 and p.headshots>=2 and p.hits==p.total_shots and game.kills==2,"deformed and rigid surfaces, plate, jaw, limbs, damage, death")
		return
	if tick_id==311:
		t.done(false,"still standing "+label)
		return
	for i in SHOTS.size():
		var age:int=tick_id-SHOTS[i]
		var step:=label+str(i)
		if age==-6:
			target=pick(i)
			t.face(target)
		if age==-2:t.picture(step+"_aim")
		if age==0:
			t.mouse(true)
			t.mouse(false)
			shots+=1
		if age==1:
			var hit:Dictionary=c.zones.closest
			if not hit.has("force") or initial<=c.hp:
				t.done(false,"miss on "+step)
				return
			var amount:=initial-float(c.hp)
			if hit.plate:guard+=1
			chosen.append([step,hit.part,hit.tissue,hit.blend,snappedf(amount,.01)])
			if absf(amount-38.*hit.scale)>.01:
				t.done(false,"score does not reflect contact")
				return
			initial=c.hp
		if age in [0,2,4,7,12,16,24,29]:t.picture(step+"_"+str(age))
