extends RefCounted

var trial:=-1
var c
var axis:Vector3
var origin:Vector3
var target:Vector3
var fail:=0
var nearest:=INF
var inactive:=0
var slots:=[]
const RATE:=210

func tick(t):
	var f:int=t.frame-1
	var age:=posmod(f,RATE)
	var g=t.game
	var p=t.p
	if f==0:
		seed(63593)
		for j in 5:g.world.gallery.illuminate(j,true)
		g.world.latch.disabled=true
		g.world.gallery.set_barrier(1.)
		g.hud.visible=false
		t.tap(KEY_F)
		for i in [9.937,10.169,10.489,11.41,12.48,14.191,15.77]:
			for s in [-.28,.0,.28]:
				for direction in [-1.,1.]:slots.append([Vector3(i,.72,-9.843+s),Vector3.RIGHT,direction])
		for j in [-12.64,-13.251,-13.882,-14.889]:
			for x in [-.381,.0,.418]:
				for direction in [-1.,1.]:slots.append([Vector3(18.+x,.72,j),Vector3.FORWARD,direction])
	if age==0:
		trial+=1
		if trial>=slots.size():
			t.done(fail==0,"passage "+str(trial-fail)+"/"+str(trial))
			return
		if c:
			g.enemies.erase(c)
			c.queue_free()
		origin=slots[trial][0]
		axis=slots[trial][1]
		c=g.spawn(0,origin,true)
		c.rotation.y=atan2(axis.x,axis.z)
		c.phase=.371
		c.rig.breath=2.14
		c.rig.footing.restart()
		c.pace=.0
		nearest=INF
		inactive=0
		p.velocity=Vector3.ZERO
		p.position=Vector3(7.633,.72,-9.852) if axis==Vector3.RIGHT else Vector3(18.,.72,-9.903)
		t.key(KEY_W,false)
		t.key(KEY_SHIFT,true)
		target=Vector3(18.,.72,-9.851) if axis==Vector3.RIGHT else Vector3(18.,.72,-20.465)
	if age==13:
		c.hp=1.
		var tissue:=Vector3(.158*slots[trial][2],1.42,-.364)
		var pin:Vector3=c.rig.to_global(c.rig.warped("Spine",tissue))
		c.wound({"part":&"Spine","tissue":&"hide","position":pin,"force":38.,"plate":false,"rest":tissue},axis)
	var far:Vector3=target-p.position
	far.y=.0
	t.face(p.cam.global_position+far)
	if age>=29:
		t.key(KEY_W,far.length()>.3)
		nearest=minf(nearest,p.position.distance_to(c.position))
		if far.length()>.4 and p.get_real_velocity().length()<.09:inactive+=1
		if age in [74,108,149] and far.length()>1.3 and t.trace_preset=="walk":t.picture("lock"+str(trial)+"_"+str(age))
	if age==RATE-1:
		if far.length()>.5:
			fail+=1
			print("LOCK ",trial," at ",origin," to ",p.position," chest ",c.collapse.shoulder," tilted ",c.collapse.flank," guard ",c.collapse.avoided," stopped ",inactive)
