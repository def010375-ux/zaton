extends "res://geo.gd"
## Route 7. Both wrecks are full-scale vehicles with door wells. The bodywork
## uses the exact triangle outline for bullets and a smooth collision deck.
const Model=preload("res://graphics/line7.gd")
const Signs=preload("res://graphics/trolleyink.gd")
const Pane=preload("res://vehicle_pane.gd")
const Target=preload("res://strikable.gd")
const LEVEL:=7.72
var w
var game
var handbook
var parts:={}
var fleet:=[]
var glass:={}
var doors:={}
var straps:=[]
var lamps:={}
var wiper:=preload("res://wiper.gd").new()
var lamp:=preload("res://bus_lamp.gd").new()
var litter
var clock_time:=.0
var active:=false
var shiver:=.0
var last_trigger:=-20.
var last_shots:=0
var shadow_patch:ShaderMaterial

func populate(world):
	w=world
	game=w.game
	mats=w.mats
	handbook=w.wrecks.handbook
	shadow_patch=w.wrecks.underbody.duplicate()
	shadow_patch.set_shader_parameter("size_m",Vector2(4.669,13.239))
	shadow_patch.set_shader_parameter("underbody",Vector2(1.121,5.641))
	shadow_patch.set_shader_parameter("axles",Vector2(-2.932,2.597))
	shadow_patch.set_shader_parameter("track",1.096)
	shadow_patch.set_shader_parameter("depth",.834)
	shadow_patch.set_shader_parameter("fade",.821)
	shadow_patch.set_shader_parameter("foot",.267)
	w.gear.sources.append(Signs)
	rng.seed=707141
	litter=preload("res://autumn.gd").new()
	add_child(litter)
	litter.setup(111589,ground,Vector3(-1.869,.0,.341),.396)
	workshop()
	cell_span=Vector3(19,24,17)
	baking=true
	line(Vector3(48.251,LEVEL-.006,-58.823),PI+.084,true)
	line(Vector3(43.291,LEVEL-.004,-87.824),PI+.079,false)
	flush()
	litter.pack()
	active=true

func workshop():
	var gear=w.gear
	var stock:Dictionary=handbook.stock.duplicate()
	stock.lagoon=handbook.shell("6a8892",.621,3.717)
	stock.cream=handbook.shell("ddd1b8",.318,4.728)
	stock.panelbus=handbook.shell("c0b59b",.163,.213,true)
	stock.transitline=handbook.shell("c2642f",.587,4.58)
	stock.roughtin=handbook.shell("a39380",.893,.621)
	stock.ceramic=gear.treatments.insulator
	stock.buslight=gear.finish("buslight","d8cdad",.361,.07,.111,.169,.418,gear.Paint,{"lit":.043,"grain":.418})
	stock.busrubber=gear.finish("busrubber","463e34",.561,.11,.173,.322,.774,gear.Bluing)
	var vinyl={"edge_metal":Color("d9b78e"),"break_up":.772,"gloss":.17,"grain":.883}
	stock.hidebus=gear.finish("hidebus","924523",.442,.052,.084,.331,.563,gear.Leather,vinyl)
	stock.mustard=gear.finish("mustard","b26729",.513,.071,.11,.282,.441,gear.Leather,vinyl)
	for lib in [preload("res://art/trolley.glb"),preload("res://art/trolleytrim.glb"),preload("res://art/linesman.glb"),preload("res://art/farebox.glb")]:
		parts.merge(gear.library(lib,stock))
	stock.lagoon=handbook.shell("647e67",.933,.194)
	stock.cream=handbook.shell("c7b897",.811,.293)
	stock.transitline=handbook.shell("80332a",.814,.623)
	for k in [preload("res://art/trolley.glb"),preload("res://art/trolleytrim.glb")]:
		var alternate:Dictionary=gear.library(k,stock)
		for id in alternate:
			parts[id+"Park"]=alternate[id]

func piece(g:Node3D,key:String,at:=Vector3.ZERO,turn:=Vector3.ZERO,hits:=true):
	prefab(g,parts[key],at,turn)
	if hits:bullet_mesh(g,parts[key],at,turn)

func line(at:Vector3,yaw:float,hero:bool):
	var g:=pivot(self,at,Vector3(.0,yaw,.0))
	g.name="Номер 705" if hero else "Номер 712"
	fleet.append(g)
	glass[g]={}
	doors[g]=[]
	lamps[g]={}
	var alt:="" if hero else "Park"
	for k in ["Pavement","Driverside","EndCaps","Vault","LowerDeck","NoseTrim","TailTrim"]:
		piece(g,k+alt)
	var hinge:=Vector3(.277,1.509,-5.759)
	if hero:
		g.add_child(wiper)
		wiper.mount(self,parts.ScreenBlade,hinge)
		lamp.mount(self,g)
	else:piece(g,"ScreenBladePark",hinge)
	for k in ["Controller","PoleGear","Mirrors"]:
		piece(g,k)
	for side in [-1,1]:
		for i in 2:
			var flat:bool=(side>0 and i==0) if hero else (side<0 or i>0)
			var pos:=Vector3(1.086*side,.372 if flat else .472,Model.AXLES[i])
			var turn:=Vector3(.0,(PI if side<0 else .0)+(-.083 if i==0 else .0),.0)
			piece(g,"Collapsed" if flat else "CityWheel",pos,turn)
			if i==1:
				piece(g,"Collapsed" if flat else "CityWheel",pos-Vector3.RIGHT*.277*side,turn)
		headlight(g,side,side==1 if hero else side<0)
	var row:Array=[.0,.047,.651,.152,.0,.338,.846,.0,.691,.332,.0,.808,.274,.521] if hero else [
		.8,.46,.0,.0,.603,.61,.189,.983,.23,.9,.03,.12,.87,.0]
	var n:=0
	for key in Model.GLASS:
		var pane=Pane.new()
		g.add_child(pane)
		var mat:ShaderMaterial=handbook.window(row[n],rng.randf_range(-.117,1.21))
		mat.set_shader_parameter("glass",Color("74868c"))
		mat.set_shader_parameter("dirtiness",.428)
		mat.set_shader_parameter("frost",.47)
		pane.install(game,Model.GLASS[key],mat,LEVEL+.02)
		glass[g][key]=pane
		n+=1
	access(g,hero)
	cabin(g,hero)
	markings(g,hero)
	fall(g)

func headlight(g:Node3D,side:int,broken:bool):
	if broken:return
	var target=Target.new()
	target.collision_layer=16
	target.collision_mask=0
	g.add_child(target)
	target.position=Vector3(side*.804,1.,-5.728)
	target.cylinder(Vector3(0,0,-.116),.147,.042,Vector3(PI*.5,.0,.0))
	var cover:=MeshInstance3D.new()
	cover.mesh=parts.LampGlass
	target.add_child(cover)
	target.struck.connect(hit_lamp.bind(target))
	lamps[g][side]=target

func hit_lamp(at:Vector3,_normal:Vector3,direction:Vector3,gun:int,target):
	if target.collision_layer==0:return
	target.collision_layer=0
	target.visible=false
	game.sfx.at("crystal",at,-11.1,1.128,3.61)
	game.scatter.shatter(target.global_transform,Vector2(.222,.222),direction,at,LEVEL+.023,gun==1,true)

func access(g:Node3D,hero:bool):
	var floor_top:=Model.FLOOR_Y
	walking_block(g,Vector3(-.368,floor_top*.5,.0),Vector3(1.71,floor_top,11.418))
	walking_block(g,Vector3(-1.23,1.493,.0),Vector3(.126,2.878,11.323))
	walking_block(g,Vector3(.0,1.516,-5.653),Vector3(2.526,2.912,.204))
	walking_block(g,Vector3(.0,1.388,5.651),Vector3(2.519,2.672,.183))
	walking_block(g,Vector3(.0,2.97,.0),Vector3(2.404,.197,11.327))
	walking_block(g,Vector3(-.764,1.359,-4.759),Vector3(1.026,2.714,1.572))
	walking_block(g,Vector3(.874,1.621,-3.993),Vector3(.204,1.824,.203))
	var last:=-5.677
	for slot in 3:
		var ends:Vector2=Model.OPENINGS[slot]
		var mid:float=(ends.x+ends.y)*.5
		var open:bool=slot>0 if hero else slot!=1
		var angle:float=deg_to_rad([74.46,78.46,79.18][slot]) if open else .086
		var other:float=angle if open else (.73 if hero else .314)
		for s in [-1,1]:
			var z:float=ends.x+.045 if s<0 else ends.y-.045
			var turn:float=angle if s<0 else other
			var start:=Vector3(1.234,.0,z)
			for i in 2:
				var vec:=Vector3(-sin(turn)*(1. if i==0 else -1.),.0,-s*cos(turn))*.341
				var rot:=Vector3(.0,atan2(vec.x,vec.z),.0)
				var centre:=start+vec*.5
				piece(g,"Folding",centre,rot)
				doors[g].append([centre,rot])
				walking_block(g,centre+Vector3.UP*1.494,Vector3(.071,2.571,.343),rot)
				start+=vec
		curb(g,last,ends.x)
		if open:
			var a:=Vector3(.591,floor_top,mid)
			var b:=Vector3(1.581,-.018,mid)
			var tilt:=atan2(b.y-a.y,b.x-a.x)
			var n:=Vector3(-sin(tilt),cos(tilt),0)
			walking_block(g,(a+b)*.5-n*.09,Vector3((a-b).length(),.18,ends.y-ends.x+.02),Vector3(0,0,tilt))
			for z in [ends.x,ends.y]:
				walking_block(g,Vector3(.933,1.382,z),Vector3(.756,2.72,.123))
		else:
			curb(g,ends.x,ends.y)
		last=ends.y
	curb(g,last,5.687)

func curb(g:Node3D,z0:float,z1:float):
	walking_block(g,Vector3(.883,1.02,(z0+z1)*.5),Vector3(.842,2.04,z1-z0))

func cabin(g:Node3D,hero:bool):
	piece(g,"Operator")
	if not hero:piece(g,"Winder",Vector3(1.025,1.94,-3.989),Vector3(1.936,0,0))
	piece(g,"Stanchions")
	walking_block(g,Vector3(-.799,1.307,.615),Vector3(.827,1.179,8.936))
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1,1]:
		var steps:int=11 if s<0 else 8
		for i in steps:
			var z:float=-3.516+.815*i if s<0 else [-3.574,-2.747,-1.928,-1.114,1.381,2.136,2.883,3.519][i]
			if i==5 and s<0 and not hero:continue
			var pos:=Vector3(s*.813,.864,z)
			var rot:=Vector3(.0,rng.randf_range(-.047,.042),.0)
			if i==8 and s<0:
				pos+=Vector3(.094,.007,.0)
				rot.y=.313
			piece(g,"Tan" if i%4==0 or (s<0 and i==7) else "Sienna",pos,rot)
		for i in 12:
			if rng.randf()<.266:continue
			var obj:=MeshInstance3D.new()
			g.add_child(obj)
			obj.position=Vector3(s*.476,2.82,-3.618+.757*i)
			obj.mesh=parts.Strap
			obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			obj.visibility_range_end=23.
			straps.append([obj,rng.randf()*TAU,rng.randf_range(.874,1.143)])
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func markings(g:Node3D,hero:bool):
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gear=w.gear
	var ink:={"patina":.49,"tears":.284,"sheen":.562,"emission":.042}
	var back:=Vector3(.0,PI,.0)
	quad(g,Vector3(.587,2.966,-5.859),Vector2(.349,.232),gear.print_material("seven",ink),back)
	quad(g,Vector3(-.186,2.966,-5.859),Vector2(1.11,.232),gear.print_material("to_pier" if hero else "to_depot",ink),back)
	max_range=27.
	var signplate:Material=gear.print_material("reg9" if hero else "reg10",ink)
	quad(g,Vector3(.0,.543,-5.951),Vector2(.467,.116),signplate,back)
	quad(g,Vector3(.0,.543,5.951),Vector2(.467,.116),signplate)
	var stencil:Material=gear.print_material("fleet705" if hero else "fleet712",{"tears":.7,"patina":.833})
	quad(g,Vector3(.0,1.281,-5.735),Vector2(.391,.128),stencil,back)
	quad(g,Vector3(.0,1.214,5.737),Vector2(.448,.147),stencil)
	for s in [-1,1]:
		quad(g,Vector3(s*1.277,1.236,-2.613),Vector2(.431,.142),stencil,Vector3(.0,PI*.5*s,.0))
	quad(g,Vector3(-.713,1.436,-3.958),Vector2(.875,.278),gear.print_material("route_seven",ink))
	quad(g,Vector3(-.598,2.011,-3.936),Vector2(.592,.29),gear.print_material("changes",{"patina":.438,"tears":.531}),Vector3(.011,-.013,-.066))
	quad(g,Vector3(.874,2.015,-3.879),Vector2(.198,.054),gear.print_material("fare",ink))
	for i in 3:
		var z:float=Model.OPENINGS[i].x+.722
		var text:Material=gear.print_material("embark" if i==2 else "disembark",ink)
		box(g,Vector3(1.187,2.864,z),Vector3(.074,.118,.417),"iron")
		quad(g,Vector3(1.148,2.864,z),Vector2(.401,.095),text,Vector3(0,-PI*.5,.0))
		quad(g,Vector3(1.281,2.908,z),Vector2(.389,.087),text,Vector3(0,PI*.5,.0))
	max_range=.0
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func ground(where:Vector3)->float:
	return w.street.grade(where)+.007

func fall(g:Node3D):
	var r:RandomNumberGenerator=litter.rng
	for z in Model.AXLES:
		for s in [-1,1]:
			var foot:=g.to_global(Vector3(1.253*s,.0,z-.171))
			litter.windrow(foot,Vector2(.563,.619),r.randi_range(41,88),.422,2,.157)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw_layers=2
	quad(g,Vector3(.0,.023,.0),Vector2(4.669,13.239),shadow_patch,Vector3(-PI*.5,0,0))
	draw_layers=1
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for q in 2:
		var h:=.881 if q==0 else 3.147
		var n:=142 if q==0 else 364
		for i in n:
			var x:=r.randf_range(-.868,.868)
			var z:=r.randf_range(-5.33,5.387)
			if q==0:
				if x>.49:continue
				if i%2==1:
					z=r.randf_range(-.342,.941) if i%3==0 else r.randf_range(3.91,5.24)
					x=r.randf_range(-.227,.397)
			else:
				if absf(x)<.61 and (absf(z+3.1)<.34 or absf(z-.226)<.36 or absf(z-3.121)<.351):
					x+=.391*signf(x)
			var ori:=g.to_global(Vector3(x,h+r.randf_range(-.005,.014),z))
			litter.settle(ori,r.randf()*TAU,r.randf_range(.047,.154),r.randi_range(0,3),r.randf_range(.219,.746),
				r.randf_range(-.119,.094),r.randf_range(-.103,.098))
	for opt in Model.OPENINGS:
		for i in 54:
			var step:=r.randi_range(1,3)
			var ori:=g.to_global(Vector3(1.267-.294*(step-1)-r.randf_range(.0,.197),.86*step/3.+.013,r.randf_range(opt.x+.071,opt.y-.063)))
			litter.settle(ori,r.randf()*TAU,r.randf_range(.064,.139),r.randi_range(0,3),r.randf_range(.156,.631),
				r.randf_range(-.134,.124),r.randf_range(-.184,.161))

func on_deck(p:Vector3)->bool:
	if p.y<LEVEL+.045:return false
	for g in fleet:
		var at:Vector3=g.to_local(p)
		if absf(at.x)<1.583 and absf(at.z)<5.589:return true
	return false

func _physics_process(dt:float):
	if not active or not is_visible_in_tree() or game.mode!=game.PLAY:return
	clock_time+=dt
	lamp.tick(dt)
	litter.tick(dt,game.player.position,game.player.velocity)
	if game.player.total_shots!=last_shots:
		last_shots=game.player.total_shots
		if on_deck(game.player.position):shiver=.543 if game.player.weapon==1 else .319
	shiver=maxf(.0,shiver-dt*.24)
	for entry in straps:
		var anchor:Node3D=entry[0]
		var phase:float=clock_time*entry[2]*4.232+entry[1]
		anchor.rotation.z=.061*sin(phase)+.019*sin(2.61*phase)
		anchor.rotation.x=.113*sin(phase*.773)+.028*cos(phase)
		anchor.rotation.y=.059*sin(phase*.53)
		if (anchor.global_position-game.player.cam.global_position).length_squared()<2.5:
			anchor.rotation.z+=shiver*.691*cos(phase*1.71)
			anchor.rotation.x+=shiver*sin(phase*1.446)
			if game.player.motion>1.17 and last_trigger+1.91<clock_time:
				game.sfx.at("strap",anchor.global_position,-17.641,rng.randf_range(.876,1.091),1.87)
				last_trigger=clock_time
				shiver=maxf(shiver,.182)
