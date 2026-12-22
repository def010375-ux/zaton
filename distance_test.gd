extends RefCounted

## Check the range change on the actual indexed monster meshes. The
## original skinned surfaces stay bound to the same skeleton at all times.
var defects:=[]
var agents:=[]
var rids:=[]
var initial:=[]
var farthest:=[]
var moved:=0
var checks:=0
var samples:=0
var maxjump:=.0
var pos0:=Vector3(44.,7.723,-42.)
var previous:=[2.1,2.1]
var bones:=[]

func fault(s:String):
	if not defects.has(s):defects.append(s)

func tick(t):
	var g=t.game
	var p=t.p
	var i:int=t.frame
	if i==1:
		var gallery=g.world.gallery
		for obj in [gallery.key_lamp,gallery.switch_light]:
			if not obj.shadow_enabled or obj.omni_shadow_mode!=OmniLight3D.SHADOW_DUAL_PARABOLOID:fault("shadow mode")
		p.position=pos0
		p.velocity=Vector3.ZERO
		g.objective_t=0.
		g.hide_text=true
		for k in 2:
			var c=g.spawn(k,pos0+Vector3((2*k-1)*1.12,.0,-3.19),true)
			var meshes:=[]
			for skin in c.rig.skins:
				meshes.append(skin.mesh.get_rid())
				if skin.lod_bias<2.09:fault("initial detail")
			if meshes.is_empty() or not c.prowling:fault("no visible creature")
			rids.append(meshes)
			bones.append(c.rig.skeleton.get_bone_count())
			agents.append(c)
			initial.append(c.position)
			farthest.append(false)
		p.pitch=-.065
	var u:=float(i-1)/179.
	var depth:=3.19+11.546*pow(sin(u*PI),2.)
	for j in 2:
		var c=agents[j]
		var rig=c.rig
		var point:Vector3=initial[j]
		point.z=pos0.z-depth
		c.position=point
		if i<4:continue
		samples+=1
		var cost:float=rig.bias
		if depth>12.2:
			if cost>.79:fault("far")
			farthest[j]=true
		elif depth<5.19 and cost<2.099:fault("near precision")
		var jump:=absf(previous[j]-cost)
		if jump>.001:moved+=1
		maxjump=maxf(maxjump,jump)
		previous[j]=cost
		if rig.skeleton.get_bone_count()!=bones[j]:fault("skeleton changed")
		for n in rig.skins.size():
			var skin:MeshInstance3D=rig.skins[n]
			checks+=1
			if skin.mesh.get_rid()!=rids[j][n] or not is_equal_approx(skin.lod_bias,cost):fault("skin")
	if i in [3,47,69,87,123,150,178]:t.picture("street"+str(i))
	if i==180:
		if moved<60 or not farthest.all(func(val):return val) or maxjump>.106:fault("transitions")
		if g.first or g.stage!=g.FIND:fault("game state")
		print("DISTANCE frames ",samples," transitions ",moved," skins ",checks," largest change ",maxjump," issues ",defects)
		t.done(defects.is_empty(),"lamp shadows and continuous street level of detail on both species")
