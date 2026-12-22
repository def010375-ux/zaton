extends RefCounted

## From the residential blocks, the riverside below the roofline can
## only be seen through both mouths of the stone barrel vault.
const CENTRE:=30.725
const HALFWAY:=3.374
const FRONT:=-120.315
const BACK:=-130.43
var world
var objects:=[]
var areas:Array[AABB]=[]
var old:=Vector3.ZERO
var active:=false
var bypass:=false
var hidden:=0
var work:=0
var measured:=0
var hull_hidden:=false
var detail:=false

func install(w):
	world=w
	var flags:=OS.get_cmdline_user_args()
	bypass=flags.has("--open-port")
	detail=flags.has("--port-report")
	if bypass:return
	for area in [w.reeds,w.quay,w.harbor,w.breakwater,w.pontoon,w.drowned,w.bridge,w.uplands]:
		var kept:=0
		for obj in area.get_children():
			if not (obj is MultiMeshInstance3D and obj.visible and (obj.layers&3)):continue
			var box:AABB=obj.global_transform*obj.get_aabb()
			if not box.has_surface() and obj.has_meta("survey"):
				# The dummy renderer does not supply instance bounds.
				var points:Array=obj.get_meta("survey")
				var shell:AABB=obj.multimesh.mesh.get_aabb()
				if not points.is_empty():
					box=points[0]*shell
					for i in range(1,points.size()):box=box.merge(points[i]*shell)
					box=obj.global_transform*box
			if box.end.z> -126.97 or box.end.y<6.12 or not box.has_surface():continue
			if box.size.x>61.:continue
			var expanded:=box.grow(.62 if area==w.reeds else .19)
			# Include the ground projection of low casters near the quay.
			if obj.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and box.end.z> -184.:
				var h:=maxf(.0,expanded.end.y-7.029)
				expanded=expanded.expand(expanded.position+Vector3(-1.247*h,.0,.0))
				expanded=expanded.expand(expanded.end+Vector3(.0,.0,3.193*h))
			if expanded.end.z>=FRONT:continue
			objects.append(obj)
			areas.append(expanded)
			kept+=1
		if detail:print("CLIP ",area.name," ",kept,"/",area.get_child_count())

static func screened(eye:Vector3,box:AABB,plane:float)->bool:
	var tip:=box.end
	if tip.z>=plane:return false
	var a:=(eye.z-plane)/(eye.z-box.position.z)
	var b:=(eye.z-plane)/(eye.z-tip.z)
	var low:=box.position.x-eye.x
	var high:=tip.x-eye.x
	var left:=eye.x+minf(low*a,low*b)
	var right:=eye.x+maxf(high*a,high*b)
	if left<CENTRE+HALFWAY and right>CENTRE-HALFWAY:return false
	# In the second court the two perpendicular rows close the
	# outside ends of the wall all the way up to the roof.
	if left<12.97 or right>48.576:
		if eye.z> -75.738 or eye.x<17.12 or eye.x>48.934:return false
	var y:=tip.y-eye.y
	if eye.y+maxf(a*y,b*y)>16.423:return false
	return true

static func covered(eye:Vector3,box:AABB)->bool:
	return screened(eye,box,FRONT) or screened(eye,box,BACK)

func update(pos:Vector3):
	if bypass:return
	var inside:=pos.z< -59. and pos.z> -104.74 and pos.x>15.617 and pos.x<50.01 and pos.y>7.23 and pos.y<8.314
	if inside==active and (not active or pos.distance_squared_to(old)<.1024):return
	var stamp:=Time.get_ticks_usec()
	active=inside
	old=pos
	var eye:=Vector3(pos.x,10.177,pos.z)
	hidden=0
	for i in objects.size():
		var seen:=not active or not covered(eye,areas[i])
		if objects[i].visible!=seen:objects[i].visible=seen
		if not seen:hidden+=1
	var f=world.ferry
	var mask:=false
	if active and f.position.z< -202. and world.game.stage<=world.game.COURT:
		var hull:=AABB(f.position+Vector3(-5.641,-2.,-11.489),Vector3(11.282,12.92,22.978))
		mask=covered(eye,hull)
	if mask!=hull_hidden:
		hull_hidden=mask
		f.visible=not mask
	work+=1
	measured+=Time.get_ticks_usec()-stamp
	if detail:print("LIMIT ",pos," hidden ",hidden," / ",objects.size()," ship ",hull_hidden," mean us ",measured/float(work))
