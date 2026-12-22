extends RefCounted

var empty_at:=-1
var checks:=0
var afterglow:=false
var jolts:=0
var movement:=.0
var firing:=[]
var sleeves=preload("res://cuff_test.gd").new()

func readout(t,expected:int)->bool:
	var p=t.p
	if p.ammo[2]!=expected or p.weapon!=2:return false
	var dial=p.arms.voltage
	if dial.lamps.size()!=9:return false
	for i in 9:
		var ideal:=clampf((expected-i*3)/3.,.0,1.)
		var glass:MeshInstance3D=dial.lamps[i]
		if not glass.is_visible_in_tree() or absf(dial.charge[i]-ideal)>.008:return false
		if t.capture:
			var energy=glass.get_instance_shader_parameter("fuel")
			if energy==null or absf(float(energy)-ideal)>.008:return false
			if glass.get_active_material(0).resource_name!="amberlens":return false
		checks+=1
	print("AMPS ",expected," ",dial.charge)
	return true

func tick(t):
	var f:int=t.frame
	var p=t.p
	var a=p.arms
	if f==1:
		t.game.objective_t=0.
		match t.trace_preset:
			"outside":
				p.position=Vector3(31.,7.753,-88.4)
				t.face(Vector3(29.72,8.874,-131.))
			"evening":
				p.position=Vector3(30.32,7.792,-137.)
				t.face(Vector3(33.,8.55,-161.78))
			"dark":
				p.position=Vector3(18.,.743,-12.1)
				t.face(Vector3(18.47,2.,-31.))
				t.tap(KEY_F)
		t.tap(KEY_3)
		return
	if f<566:sleeves.sample(p,f)
	if p.total_shots>firing.size():firing.append(f)
	if f==23:
		t.picture("full")
		if not readout(t,27):t.done(false,"nine fresh lanterns")
	if f==25:t.mouse(true)
	if f==26:
		t.mouse(false)
		afterglow=a.voltage.charge[8]<1. and a.voltage.charge[8]>.66
		t.tap(KEY_1)
	if f==51:t.tap(KEY_3)
	if f==83:
		t.picture("partial")
		if not afterglow or not readout(t,26):
			t.done(false,"one shot then switch")
			return
	if f==90:t.mouse(true)
	if f==91:t.mouse(false)
	if f==101:t.picture("burst")
	if f==146:
		t.picture("seven")
		if p.total_shots!=4 or p.rifle_burst>0 or not readout(t,23):
			t.done(false,"single click, three shots")
			return
	if f==154:t.mouse(true)
	if f>=154 and empty_at<0:
		if a.actions[2].position.z>.041:jolts+=1
		if p.ammo[2] in [15,9,6,3] and p.shot_time<.136:t.picture("remain"+str(p.ammo[2]))
		if p.ammo[2]==0:
			t.mouse(false)
			empty_at=f
	if f>435 and empty_at<0:
		t.done(false,"hold did not drain magazine")
		return
	if empty_at<0:return
	var time:=f-empty_at
	if time in [0,7,49,60]:
		print("LAST ",time," rounds ",p.ammo[2]," queued ",p.rifle_burst," held ",p.primary," reload ",p.reload_time)
	if time==49:
		t.picture("spent")
		if p.total_shots!=27 or p.rifle_burst!=0 or p.reload_time>.0 or not readout(t,0):
			t.done(false,"held fire and empty lamps")
			return
	if time==55:t.tap(KEY_R)
	if time>=58 and time<=165:
		if time%6==0:t.picture("renew"+str(time-54))
		movement=maxf(movement,-a.mags[2].position.y)
	if time==188:
		t.picture("fresh")
		if p.reserve[2]!=81 or not readout(t,27):
			t.done(false,"new magazine and lamps")
			return
	if time==193:
		var pauses:=0
		for i in range(5,firing.size()):
			if firing[i]-firing[i-1]>10:pauses+=1
		print("BURSTS ",firing," longer rests ",pauses," recoil samples ",jolts," magazine ",movement)
		t.done(sleeves.report() and checks==45 and pauses==7 and jolts>=23 and movement>.214,"45 lamp states, interrupted, single, sustained, burst timing, recharge")
