extends SceneTree
## Off-line material and action checks with the actual game meshes. No
## authoring tools, cut-scene cameras or thumbnails are needed at run time.
var subject
var eye:Camera3D
var gallery:Node3D
var light:DirectionalLight3D
var fill:DirectionalLight3D
var rim:DirectionalLight3D
var frame:=0
var folder:=""
var views:=[]
var index:=-1
var file:=""
var interval:=9
var waiting:=false
var colour:Environment
var warm:=false
var finish:=false

func lamp(col:String,energy:float,dir:Vector3,shadows:=false)->DirectionalLight3D:
	var source:=DirectionalLight3D.new()
	source.light_energy=energy
	source.light_color=Color(col)
	source.shadow_enabled=shadows
	source.directional_shadow_max_distance=6.1
	source.shadow_bias=.013
	source.shadow_normal_bias=.39
	gallery.add_child(source)
	source.position=dir
	source.basis=Basis.looking_at(-dir,Vector3.UP)
	return source

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):folder=arg.trim_prefix("--out=").replace("\\","/").trim_suffix("/")
		if arg.begins_with("--views="):views=arg.trim_prefix("--views=").split(",")
		if arg.begins_with("--interval="):interval=maxi(4,arg.trim_prefix("--interval=").to_int())
		if arg=="--warm":warm=true
	if views.is_empty():views=["front","smile","shut","profile","turn","happy"]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d=Viewport.MSAA_4X
	gallery=Node3D.new()
	root.add_child(gallery)
	colour=Environment.new()
	root.world_3d.environment=colour
	colour.background_mode=Environment.BG_COLOR
	colour.background_color=Color("645f58")
	colour.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	colour.ambient_light_color=Color("ffe5d9" if warm else "d3e2ef")
	colour.ambient_light_energy=.533
	colour.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	colour.tonemap_exposure=1.0
	light=lamp("ffbd69" if warm else "fff4e8",1.477,Vector3(-1.,1.414,1.58),true)
	fill=lamp("c3d5ff",.391,Vector3(1.,.04,1.))
	rim=lamp("ffbe83" if warm else "ffebdd",1.78,Vector3(1.,1.049,-1.83))
	eye=Camera3D.new()
	gallery.add_child(eye)
	eye.current=true
	eye.near=.012
	eye.far=16.
	subject=preload("res://nadya.gd").new()
	gallery.add_child(subject)
	subject.model()
	print("STUDY ",subject.keys," at ",root.size)
	if subject.keys.size()<4 or -1 in subject.keys.values():
		quit(1)
func pose(name:String):
	var movement:=Vector4.ZERO
	var gaze:=Vector2.ZERO
	var pitch:=.0
	var yaw:=.0
	var roll:=.0
	var width:=.331
	var body_turn:=.0
	var at_feet:=false
	var upside:=false
	var grasp:=.0
	var stretch:=.0
	var lift:=-1.
	var sweep:=.0
	var lean:=.0
	subject.figure.rest_pose()
	var focal:=Vector3(.0,.0,.031)
	var distance:=1.131
	match name:
		"front":pass
		"feet","toe","heel","knees","trousers","trouserback","greeting","uniform","profiles":
			at_feet=true
			focal=Vector3(.0,.182,.087)
			width=.581
			distance=1.428
			if name=="toe":body_turn=-.584
			if name=="heel":body_turn=2.773
			if name=="knees":
				focal=Vector3(.0,.542,.056)
			if name in ["trousers","trouserback"]:
				focal=Vector3(.0,.511,.003)
				width=1.116
				distance=2.414
				if name=="trouserback":body_turn=2.696
			if name in ["greeting","uniform","profiles"]:
				width=1.894
				distance=3.411
				focal=Vector3(.0,.867,.0)
				lift=1. if name=="greeting" else .0
				if name=="profiles":body_turn=1.487
				if name=="greeting":
					movement=Vector4(.924,.036,.091,.613)
					roll=.164
					yaw=.11
					pitch=.136
		"hello","hello3","welcome","farewell","inset","lean","hi","waveback","shoulder","armprofile":
			width=.664
			focal=Vector3(-.052,-.149,.128)
			lift=1.
			movement=Vector4(.908,.031,.083,.614)
			yaw=.108
			roll=.171
			pitch=.107
			gaze=Vector2(-.49,.136)
			lean=.21
			if name=="hello3":body_turn=.833
			if name=="welcome":
				sweep=.98
				roll=-.067
			if name=="farewell":sweep=-.98
			if name=="lean":lean=1.
			if name=="waveback":body_turn=2.789
			if name=="armprofile":body_turn=1.439
			if name=="inset":
				width=.288
				focal=Vector3(-.18,-.067,.33)
			if name=="hi":
				width=1.173
				distance=2.54
				focal=Vector3(.0,-.387,.133)
			if name=="shoulder":
				width=.46
				focal=Vector3(-.17,-.265,.137)
				body_turn=.633
		"palm","backhand","clench","relax","nails","gloved","glovedback","fist","apart":
			var gloved:=name in ["gloved","glovedback","fist"]
			var faceup:=name not in ["backhand","nails","glovedback"]
			focal=Vector3(.269 if gloved else -.269,-.79,.019)
			width=.227
			if faceup:
				body_turn=PI
				upside=true
			if name=="nails":
				width=.112
				focal=Vector3(-.275,-.856,.021)
			if name in ["clench","fist"]:
				grasp=.92
				body_turn-=.84
				stretch=-.339
			if name=="relax":
				grasp=.287
				body_turn-=.537
				stretch=-.277
			if name=="apart":
				grasp=.057
				stretch=1.
		"radio","belt","hem","buckle":
			focal=Vector3(-.011,-.467,.077)
			width=.517
			if name=="radio":
				body_turn=.572
				width=.37
				focal=Vector3(-.117,-.47,.113)
			if name=="buckle":width=.221
			if name=="hem":
				width=.48
				focal.y=-.577
		"jacket","jacket3","jacketrear","jacketleft":
			width=.974
			distance=1.99
			focal=Vector3(.0,-.309,.047)
			if name=="jacket3":body_turn=-.72
			if name=="jacketleft":body_turn=1.417
			if name=="jacketrear":body_turn=3.046
		"chest","chestleft","strip","chestup":
			width=.434
			focal=Vector3(.0,-.246,.112)
			if name=="chestleft":body_turn=.881
			if name=="chestup":pitch=-.274
			if name=="strip":
				width=.182
				focal=Vector3(.0,-.253,.091)
		"coat","coat3","coatback":
			width=.616
			focal=Vector3(.0,-.117,.076)
			if name=="coat3":body_turn=-.792
			if name=="coatback":body_turn=2.673
		"full","body","back","wide":
			width=1.921 if name!="wide" else 2.4
			distance=3.317
			focal=Vector3(.0,.879,.0)
			at_feet=true
			if name=="body":body_turn=-.691
			if name=="back":body_turn=3.139
		"left":
			yaw=1.097
		"reverse":
			yaw=PI
		"nape":
			yaw=2.329
			pitch=.442
		"pin":
			yaw=-.846
			width=.121
			focal=Vector3(.0,.053,.088)
		"helix":
			yaw=-1.372
			width=.129
			focal=Vector3(.0,-.021,.067)
		"smile":movement=Vector4(1.,0.,.0,.38)
		"shut":movement=Vector4(0.,1.,.0,.1)
		"half":movement=Vector4(.633,.48,.0,.517)
		"open":movement=Vector4(.19,.0,.916,.633)
		"turn":
			yaw=-.791
			gaze=Vector2(4.,.23)
		"profile":yaw=-PI*.5
		"side":
			yaw=-1.071
			movement=Vector4(1.,.0,.0,.611)
		"happy","beam":
			movement=Vector4(.976,.083,.167,.543)
			gaze=Vector2(2.237,-.717)
			yaw=-.347
			roll=.168
			pitch=.114
			if name=="beam":width=.453
		"down":
			pitch=.412
			gaze.y=-2.661
		"iris","squint","lashes":
			width=.083
			focal=Vector3(-.0315,.0,.081)
			if name=="squint":movement=Vector4(.5,.52,.0,.462)
			if name=="lashes":movement=Vector4(.0,1.,.0,.0)
		"jaw","lips":
			width=.096
			focal=Vector3(.0,-.069,.082)
			if name=="jaw":movement=Vector4(1.,.0,.061,.0)
		_:
			if name.begins_with("lift"):
				lift=clampf(name.trim_prefix("lift").to_float()/10.,.0,1.)
				width=1.146
				focal=Vector3(.0,-.367,.123)
				distance=2.47
				body_turn=.521
				movement=Vector4(.943*lift,.044,.093*lift,.58*lift)
				roll=.183*lift
			else:push_error("Unknown view "+name)
	subject.rotation.y=body_turn
	if not at_feet:focal=subject.basis*(focal+subject.figure.EYES)
	if lift>=.0:
		subject.figure.stand(lift,sweep,smoothstep(.367,.898,lift),.41,lean)
	else:
		subject.figure.fingers("R",grasp,stretch)
		subject.figure.fingers("L",grasp,stretch)
	subject.figure.look(Basis.from_euler(Vector3(pitch,yaw,roll)))
	subject.express(movement,gaze)
	eye.position=focal+Vector3.BACK*distance
	eye.look_at(focal)
	if upside:eye.rotate_z(PI)
	eye.fov=rad_to_deg(2.*atan2(width*.5,distance))
func _process(_dt):
	if waiting or finish:return false
	if frame%interval==0:
		index+=1
		if index==views.size():
			print("RESULT PASS pose study ",views.size()," renders")
			finish=true
			quit()
			return false
		file=views[index]
		pose(file)
	if frame%interval==interval-1:
		waiting=true
		capture(file)
	frame+=1
	return false
func capture(tag:String):
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image:
		image.save_png(folder+"/"+tag+".png")
	waiting=false
