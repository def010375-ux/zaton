extends RefCounted

var rig_test=preload("res://footing_test.gd").new()
var sounds:=[0,0]
var deck:=0
var splash:=0
var last:=0
var points:=[]
var arity:=[0,0]
var held:=.0
var mark:Decal
var recorded:=0
var at:=Vector3.ZERO
var phases:=[[0,"grate"],[1,"grate"],[0,"road"],[1,"road"]]
var high:=0
var pad_count:=0
var pool:=0
var wanted:=[0,0]

func cue(k:String):
	if k.begins_with("padrum"):sounds[0]+=1
	if k.begins_with("patter"):sounds[1]+=1
	if k.begins_with("deckhit"):deck+=1
	if k.begins_with("froth"):splash+=1

func tick(t):
	var f:int=t.frame-1
	var game=t.game
	var p=t.p
	var spoor=game.spoor
	if f==0:
		seed(16263)
		p.arms.visible=false
		game.hud.visible=false
		for j in 5:game.world.gallery.illuminate(j,true)
		game.sfx.event.connect(cue)
		if "shift" in t.trace_preset:phases.reverse()
		if "torch" in t.trace_preset:t.tap(KEY_F)
	var age:=posmod(f,192)
	var index:=f/192
	high=maxi(high,spoor.active)
	if index<4:
		var k:int=phases[index][0]
		var path:String=phases[index][1]
		var gallery:=path=="grate"
		if age==0:
			rig_test.path=path
			var start:=Vector3(18.,.72,-33.) if gallery else Vector3(44.,7.723,-59.)
			var beast=game.spawn(k,start)
			beast.phase=3.581 if "shift" in t.trace_preset else 1.126
			game.enemies.erase(beast)
			rig_test.actor=beast
			last=spoor.total[k]
			points.clear()
			recorded=0
		if age<155:
			rig_test.walk(t,age)
			var c=rig_test.actor
			for i in 4:
				if c.rig.footing.paws[i].entered:wanted[k]+=1
			if spoor.total[k]!=last:
				var stamp:Decal=spoor.recent
				if stamp.texture_normal!=spoor.NORMAL[k] or not stamp.visible or stamp.cull_mask!=2:
					t.done(false,"wet stamp shader or visibility")
					return
				points.append(stamp.global_position)
				recorded+=1
				var match_distance:=INF
				for paw in c.rig.footing.paws:
					if paw.entered:
						match_distance=minf(match_distance,stamp.global_position.distance_to(paw.anchor.origin))
				if match_distance>.001:
					t.done(false,"mark drifted outside its landing")
					return
				last=spoor.total[k]
			if not gallery:
				var aim:Vector3=c.position+Vector3.FORWARD*(2.191 if k==0 else 1.494)
				if points.size()>3 and "close" in t.trace_preset:aim=points[-4]
				aim.y=game.world.street.grade(aim)
				p.position=aim+Vector3(.229,.047,-.813)
				p.cam.position.y=-.619 if k==0 else -.817
				if "close" in t.trace_preset:
					p.position=aim+Vector3(.037,.042,-.228)
					p.cam.position.y=-1.118 if k==0 else -1.32
				p.look=Vector2.ZERO
				t.face(aim)
			if age in [25,32,49,58,77,85,96,109,119,128,134,145,151]:
				t.picture(("spray" if gallery else "mud")+str(k)+"_"+str(age))
			if age==154:
				rig_test.actor.queue_free()
				if not gallery:
					arity[k]=recorded
					mark=spoor.recent
					at=mark.global_position
		if not gallery and age>=155 and age<=163 and points.size()>3:
			var n:=age-155
			var focus:Vector3=points[points.size()-1-(n/3)]
			p.velocity=Vector3.ZERO
			p.position=focus+Vector3(.057,.041,-.279)
			p.cam.position.y=(-.839 if k==0 else -1.089) if "distant" not in t.trace_preset else .0
			p.look=Vector2.ZERO
			t.face(focus)
			if n%3==2:t.picture("ink"+str(k)+"_"+str(n/3))
		if age==164 and not gallery:
			t.tap(KEY_ESCAPE)
			held=spoor.lasting
		if age>164 and age<=177 and not gallery:
			if not mark.visible or at!=mark.global_position or held!=spoor.lasting:
				t.done(false,"surface clock advanced during pause")
				return
			if age==177:t.tap(KEY_ESCAPE)
		if age==189:
			print("PAW SOUNDS ",path," #",k," heard ",sounds," support ",wanted," grate ",deck," froth ",splash," mud ",spoor.total," rings ",spoor.foam," drops ",spoor.drops)
		return
	if f==793:
		for token in spoor.entries:
			if token.stamp.visible:pad_count+=1
		pool=game.world.street.strokes
	if f==860:t.picture("drying")
	if f==1481:
		var unused:=0
		for token in spoor.entries:
			if token.stamp.visible:unused+=1
		print("TRAIL printed ",arity," active ",pad_count," pools ",pool," high ",high," remain ",unused)
		var ok:bool=sounds==wanted and deck>20 and splash>8 and spoor.steel==deck and spoor.drops>=80
		ok=ok and arity.min()>=4 and pad_count>=6 and high<=2*spoor.LIMIT and high>10 and unused==0 and pool>=1
		t.done(ok,"grounded audio, steel, wet tracks, runoff, pause, pooled impressions and drying")
