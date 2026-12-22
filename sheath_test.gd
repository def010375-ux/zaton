extends RefCounted

var heads:=[0,0,0]
var old:=Transform3D.IDENTITY
var photo:=Transform3D.IDENTITY
var issues:=[]
func tick(t):
	var p=t.p
	var i:int=t.frame
	var f=p.figure
	var j:=(i-1)/166
	var n:=(i-1)%166
	if i==1:
		t.game.objective_t=0.
		t.game.hud.visible=false
		p.global_position=Vector3(30.37,7.764,-135.214)
		p.rotation.y=PI
		p.pitch=-1.469
		p.torch.visible=false
	if j>=3:
		if heads.min()<6:issues.append("short aim")
		print("KEEP ",heads," ticks ",f.checks," interpolated ",f.frames," reach ",f.peak," issues ",issues)
		t.game.die()
		if f.model.visible:issues.append("death")
		t.done(issues.is_empty() and p.total_shots==5 and f.frames>0,"weapon, pause, death checks "+str(issues.slice(0,4)))
		return
	if n==0:t.tap(KEY_1+j)
	if n==33:t.sight(true)
	if n==54:t.sight(false)
	if n==71:t.mouse(true)
	if n==72:t.mouse(false)
	if n==112:t.tap(KEY_V)
	if n==129:
		t.tap(KEY_ESCAPE)
		photo=f.model.global_transform
		old=f.rig.get_bone_global_pose(f.bones["KneeL"])
	if n==139:
		if f.model.global_transform!=photo or f.rig.get_bone_global_pose(f.bones["KneeL"])!=old:issues.append("pause")
		t.tap(KEY_ESCAPE)
	if n>11:
		if p.weapon!=j or p.figure.current!=j:issues.append("gun")
		for k in 3:
			if p.figure.guns[k].visible!=(k==j):issues.append("shade")
		if p.zoom>=1.:
			heads[j]+=1
			if absf(p.arms.slots[j].position.x)>.013:issues.append("sights")
		if p.arms.firelight.source.visible and p.shot_time>0 and p.arms.low_carry!=0.:issues.append("fire")
		if n in [12,35,38,47,58,66,72,76,89,101,117,127,144,157,164]:
			t.picture("check"+str(j)+"_"+str(n))
