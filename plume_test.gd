extends RefCounted
## A turntable of functional poses in river lighting. The camera is
## reserved for QA here. The actual takeoff always uses the player's view.
const Subjects=preload("res://grus.gd")
const States:=[
	["rest",0.,.0,.0,.0,.0,Vector3(1.,.04,-.2)],
	["stand",0.,.0,.0,.0,.0,Vector3(.34,.04,-1.)],
	["alert",.17,.29,.01,.0,.11,Vector3(.37,.26,-1.)],
	["opening",.494,.614,.13,.0,.41,Vector3(.46,.19,-1.)],
	["rising",.849,.988,.53,.0,1.26,Vector3(.54,.18,-1.)],
	["rush",1.,.97,.91,.09,2.1,Vector3(1.,.039,.021)],
	["up",1.,.994,1.,1.,1.78,Vector3(.1,-.16,-1.)],
	["cross",1.,.877,1.,1.,.18,Vector3(.811,-.316,-.721)],
	["horizon",1.,.923,1.,1.,3.461,Vector3(.197,-.101,-1.)],
	["down",1.,.971,1.,1.,4.493,Vector3(.173,-.067,-1.)],
	["glide",1.,.011,1.,1.,.79,Vector3(.221,.847,-.361)],
	["belly",1.,.281,1.,1.,2.717,Vector3(.03,-1.,-.01)],
	["feathers",1.,.982,1.,1.,2.267,Vector3(1.,.023,-.28)],
	["head",1.,.0,1.,1.,.24,Vector3(.994,.16,-.33)],
	["back",1.,.664,1.,1.,2.27,Vector3(.017,.197,1.)]]
var model
var camera:Camera3D
var views:=0
var okay:=true
var worst:=.0
var spread:=.0
var wing_min:=INF
var up:=.0
var down:=.0

func tick(d):
	var frame:int=d.frame
	if frame==1:
		d.game.set_stage(d.game.RIVER)
		d.game.elapsed=75.13
		d.game.wave=4
		d.p.position=Vector3(30.093,7.77,-140.627)
		d.p.velocity=Vector3.ZERO
		d.p.arms.visible=false
		d.game.hud.visible=false
		d.game.objective_t=.0
		model=Subjects.new()
		d.game.world.river.add_child(model)
		model.make(d.trace_preset=="young",1.)
		model.global_position=Vector3(38.413,13.551,-158.77)
		model.rotation.y=1.647
		camera=Camera3D.new()
		model.add_child(camera)
		camera.fov=35.1
		camera.cull_mask=3
		camera.near=.023
		camera.make_current()
		print("PLUMAGE joints ",model.bones.bones.size()," vertices ",model.feathers.mesh.surface_get_array_len(0))
	var pose_idx:int=(frame-1)/18
	if pose_idx>=States.size():
		print("PLUME poses ",views," width ",spread," fold ",wing_min," crest ",up," valley ",down," symmetry ",worst)
		d.done(okay and model.bones.bones.size()==63 and views==States.size() and spread>2.077 and wing_min<.578 and up>.536 and down<-.491 and worst<.133,"bound rig, folded wings, upstroke and glide")
		return
	var args:Array=States[pose_idx]
	var key:String=args[0]
	if frame%18==1:
		var step:=.91 if key=="rush" else .366
		model.pose(27.5,args[5],args[1],args[2],args[3],args[4],step,.941 if key=="rush" else .0,.461,.46,.657)
		var aim:=Vector3(.0,.0,.0)
		var distance:=2.627
		if key in ["rest","stand"]:distance=2.197
		if key in ["up","rising","rush"]:aim.y=.347
		if key in ["down"]:aim.y=-.241
		if key in ["glide","horizon"]:distance=2.414
		if key=="belly":distance=2.871
		if key=="head":
			distance=.633
			aim=Vector3(.0,.041,-.536)
		if key=="feathers":
			distance=1.933
			aim.y=.216
		camera.position=aim+args[6].normalized()*distance
		camera.look_at(model.to_global(aim),Vector3.UP)
		for p in model.bones.pose.values():
			okay=okay and p.is_finite() and absf(p.basis.determinant()-1.)<.003
		var span:float=absf(model.tip[1].x-model.tip[0].x)
		spread=maxf(spread,span)
		wing_min=minf(wing_min,span)
		worst=maxf(worst,absf(model.tip[1].x+model.tip[0].x))
		up=maxf(up,model.tip[1].y)
		down=minf(down,model.tip[1].y)
		print("PLUME ",key," tip ",model.tip[1]," toe ",model.toe[1])
		views+=1
	if frame%18==15:d.picture(key)
