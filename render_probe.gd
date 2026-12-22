extends RefCounted
## Repeat identical QA camera positions with one group excluded at a time.
## The ordinary game never creates this helper.
var w
var game
var pass_name:=""
var categories:={}
var changes:=[]
var tracked:={}
var crowns:={"leaves":[],"woodwork":[],"tips":[]}
var names:={}
var started:=false

func prepare(player_game):
	game=player_game
	w=game.world
	categories={
		"housing":[w.housing],
		"cars":[w.wrecks],
		"bus":[w.transit],
		"wood":[w.grove,w.sward],
		"trees":[w.grove],
		"grass":[w.sward],
		"pipes":[w.heatmain],
		"wire":[w.overhead],
		"fence":[w.garden],
		"street":[w.street],
		"port":[w.terminal],
		"quay":[w.pontoon,w.reeds,w.quay],
		"far":[w.bridge,w.drowned,w.harbor,w.uplands],
		"gallery":[w.gallery],
		"steps":[w.ascent],
		"under":[w.ascent,w.gallery,w.passage],
		"street_props":[w.heatmain,w.garden,w.directions,w.overhead],
		"vehicles":[w.wrecks,w.transit],
		"viewmodels":[game.player.arms],
		"everything":[w.outdoors,w.river,w.indoors,w.ascent,w.passage,w.station,game.player.arms]}
	for obj in w.grove.get_children():
		if not obj is MultiMeshInstance3D:continue
		var m:Mesh=obj.multimesh.mesh
		var tag:=m.surface_get_material(0).resource_name
		if tag in ["birchleaf","rowanleaf"]:crowns.leaves.append(obj)
		elif tag in ["kink","fruitwood","spur","fruit"]:crowns.tips.append(obj)
		else:crowns.woodwork.append(obj)
	started=true

func override(target:Object,key:String,value):
	changes.append([target,key,target.get(key)])
	target.set(key,value)
func reset():
	if pass_name.split("+").has("raw"):w.shadowbook.swap(true)
	if pass_name.split("+").has("branches"):w.grove.branchlets.swap(true)
	if pass_name.split("+").has("blades"):w.grove.leaf_sets.swap(true)
	for j in range(changes.size()-1,-1,-1):
		var a:Array=changes[j]
		if is_instance_valid(a[0]):a[0].set(a[1],a[2])
	changes.clear()
func apply(test:String):
	reset()
	pass_name=test
	for part in test.split("+"):
		match part:
			"id","ref","last":pass
			"raw":w.shadowbook.swap(false)
			"branches":w.grove.branchlets.swap(false)
			"blades":w.grove.leaf_sets.swap(false)
			"dry":override(w.rain,"dry",true)
			"sun":override(w.sun,"shadow_enabled",false)
			"one":
				override(w.sun,"directional_shadow_mode",DirectionalLight3D.SHADOW_ORTHOGONAL)
			"short":
				override(w.sun,"directional_shadow_max_distance",38.)
			"volume":override(w.env,"volumetric_fog_enabled",false)
			"ssao":override(w.env,"ssao_enabled",false)
			"occ":override(game.get_viewport(),"use_occlusion_culling",false)
			_:
				var stripped:=part.replace("noshadow_","").replace("dry_","")
				if crowns.has(stripped):
					for obj in crowns[stripped]:
						if part.begins_with("noshadow_"):override(obj,"cast_shadow",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
						elif part.begins_with("dry_"):override(obj,"layers",obj.layers&~8)
						else:override(obj,"visible",false)
					continue
				if not categories.has(stripped):
					push_error("Unknown render toggle "+part)
					continue
				for parent in categories[stripped]:
					for obj in parent.find_children("*","GeometryInstance3D",true,false):
						if part.begins_with("noshadow_"):
							if obj.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
								override(obj,"visible",false)
							else:override(obj,"cast_shadow",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
						elif part.begins_with("dry_"):
							if obj.layers&8:override(obj,"layers",obj.layers&~8)
						else:override(obj,"visible",false)

func tally():
	var list:=[]
	for key in categories:
		var count:=0
		var calls:=0
		var polys:=0
		var shadows:=0
		var reflections:=0
		var instances:=0
		for parent in categories[key]:
			for obj in parent.find_children("*","GeometryInstance3D",true,false):
				if not obj.visible:continue
				var m:Mesh
				var n:=1
				if obj is MeshInstance3D:
					m=obj.mesh
				elif obj is MultiMeshInstance3D:
					m=obj.multimesh.mesh
					n=obj.multimesh.instance_count
				if m==null:continue
				count+=1
				instances+=n
				var surface_count:=m.get_surface_count()
				calls+=surface_count
				if obj.cast_shadow:shadows+=surface_count
				if obj.layers&8:reflections+=surface_count
				if not tracked.has(m):tracked[m]=m.get_faces().size()/3
				polys+=int(tracked[m])*n
		list.append("%s meshes=%d parts=%d surfaces=%d tris=%d cast=%d wet=%d"%[key,count,instances,calls,polys,shadows,reflections])
	for line in list:print("BUDGET ",line)
