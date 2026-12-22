extends "res://geo.gd"

const MagazineHand=preload("res://magazine_hand.gd")
const Manometer=preload("res://manometer.gd")
const Sleeve=preload("res://sleeves.gd")
const Gear=preload("res://equipment.gd")
const SIGHTS=[.086,.079,.136]
const MOUNT=[Vector3(.191,-.121,-.484),Vector3(.211,-.117,-.416),Vector3(.204,-.138,-.391)]
const TILT=[Vector3(.098,.295,-.048),Vector3(.032,.169,-.086),Vector3(.073,.213,-.069)]
const SOCKETS=[Vector3(0,.027,-.258),Vector3(0,.024,-.852),Vector3(0,.002,-.725)]
var view=preload("res://inspection.gd").new()
var player
var rig:Node3D
var slots:=[]
var guns:=[]
var actions:=[]
var palms:=[]
var cuffs:Array[Sleeve]=[]
var wrists:Array[Sleeve]=[]
var fingers:=[]
var needles:=[]
var monitors:Array[Manometer]=[]
var mags:=[]
var sockets:=SOCKETS
var equipment
var medicine:=preload("res://firstaid.gd").new()
var cases=preload("res://ejector.gd").new()
var firelight=preload("res://combustion.gd").new()
var brace=preload("res://low_ready.gd").new()
var action=preload("res://recoil.gd").new()
var t:=0.
var key:OmniLight3D
var rim:OmniLight3D
var hp_shown:=100.0
var hammer:Node3D
var carrier:Node3D
var spares:Array[Node3D]=[]
var swap_hands:=[null,null,null]
var insert=preload("res://load_hand.gd").new()
var voltage=preload("res://voltmeter.gd").new()
var knot:Node3D
var low_carry:=1.
var lower:=.0
var contact
var letter
var fare
var promise
var pull
var answer=preload("res://answer.gd").new()

func setup(p):
	draw_layers=4
	player=p
	palette()
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	equipment=Gear.new()
	add_child(medicine)
	medicine.setup(p,equipment)
	answer.setup(player,self,equipment)
	contact=preload("res://grasp.gd").new()
	add_child(contact)
	contact.setup(player,equipment)
	letter=preload("res://read_sheet.gd").new()
	add_child(letter)
	letter.setup(player,equipment)
	promise=preload("res://promise.gd").new()
	add_child(promise)
	promise.setup(player,equipment)
	pull=preload("res://pull_glove.gd").new()
	add_child(pull)
	pull.setup(player,equipment)
	fare=preload("res://last_ticket.gd").new()
	add_child(fare)
	fare.setup(player,equipment)
	rig=pivot(self)
	rig.scale=Vector3.ONE*.245
	for index in 3:
		var root:=pivot(rig)
		slots.append(root)
		var gun:Node3D=equipment.instance(Gear.Models[index],root)
		guns.append(gun)
		var right:Node3D=equipment.instance(Gear.Right,root)
		var left:Node3D=equipment.instance(Gear.Left if index==0 else Gear.Long,root)
		palms.append(left)
		cuffs.append(Sleeve.new(left,1 if index==0 else 2))
		wrists.append(Sleeve.new(right,0))
		var slider:Node3D=gun.find_child("Action",true,false)
		actions.append(slider)
		fingers.append(right.find_child("Index",true,false))
		needles.append(left.find_child("Needle",true,false))
		monitors.append(Manometer.new(needles[index]))
		monitors[index].inlet(equipment,cuffs[index].from_wrist)
		if "--trace-wrist" in OS.get_cmdline_user_args():
			print("CLOCK_",index," ",needles[index].get_path()," offset ",needles[index].position," axis ",needles[index].position.normalized())
		mags.append(gun.find_child("Shell" if index==1 else "Magazine",true,false))
		if index!=1:swap_hands[index]=MagazineHand.new(index==2,left,mags[index])
		if index==0:
			hammer=gun.find_child("Hammer",true,false)
			knot=gun.find_child("Knot",true,false)
		if index==1:
			carrier=gun.find_child("Carrier",true,false)
			for j in 3:spares.append(gun.find_child("Spare"+str(j),true,false))
			insert.setup(left,spares)
			mags[index].visible=false
		if index==2:voltage.setup(gun)
	view.rig(self)
	player.game.add_child(firelight)
	player.game.add_child(cases)
	cases.setup(p,equipment)
	key=point(self,Vector3(-.34,.283,-.05),"dad9d1",.32,1.58)
	key.light_cull_mask=4
	key.omni_attenuation=.42
	key.light_volumetric_fog_energy=0.
	key.light_size=.056
	rim=point(self,Vector3(.36,.199,-.592),"afccec",.56,1.33)
	rim.light_cull_mask=4
	rim.omni_attenuation=.43
	rim.light_volumetric_fog_energy=0
	show_weapon(0)

func show_weapon(i:int):
	for j in 3:
		slots[j].visible=i==j
		actions[j].position=Vector3.ZERO
		palms[j].position=Vector3.ZERO
	firelight.clear()
	action.clear(i)
	cases.taken_out(i)

func fire():
	action.ignite(player)
	firelight.ignite(player.weapon)
	cases.signal_shot(player.weapon)

func tick(dt:float):
	t+=dt
	action.advance(dt)
	view.reset(self)
	var i:int=player.weapon
	var a:Node3D=slots[i]
	var aim:float=smoothstep(.0,1.0,player.zoom)
	var k:float=1.0-aim
	var w:float=player.walk
	var m:float=player.motion
	var lift:float=player.loader.lifted() if i==1 else player.magazines.raised()
	var equip:=smoothstep(0,.286,player.equip_time)
	var run:float=clampf((m-.99)*2.21,0.,1.)
	lower=move_toward(lower,1.0 if player.game.busy else .0,dt*(6.611 if player.game.busy else 4.941))
	var offset:=Vector3(sin(w)*.011*m+sin(t*1.6)*.003,cos(w*2.0)*.009*m+cos(t*2.1)*.003,0)
	offset+=Vector3(-player.sway.x*.77,player.sway.y*.81,0)
	offset.z+=sin(w+.7)*m*.006
	a.position=MOUNT[i].lerp(Vector3(0,-SIGHTS[i],MOUNT[i].z-.045),aim)+offset*k+Vector3(.041*lift,-.062*lift-.231*equip-.512*lower,-.032*lift)+action.offset
	a.rotation=TILT[i].lerp(Vector3.ZERO,aim)
	a.rotation+=Vector3(-lower*.36-.36*equip-.27*run*k+.21*lift,.219*lift+k*(player.sway.x+run*.201),-.665*lift+k*(sin(w)*.021*m+run*.163))+action.bump
	if i==1:
		a.position+=Vector3(-.067,.061,.001)*lift
		a.rotation+=Vector3(-.104,.077,-.559)*lift
	else:swap_hands[i].turn(a,lift,player.magazines)
	var resist:=1.-.39*lift
	a.position+=player.stagger.thrust*resist
	a.rotation+=player.stagger.guard*resist
	var relaxed:float=player.at_rest
	if answer.active:relaxed=maxf(relaxed,smoothstep(.0,.161,answer.elapsed))
	if relaxed>.0:
		a.position+=Vector3(.028,-.426,.018)*relaxed
		a.rotation+=Vector3(-.727,.171,.211)*relaxed
	var act:Node3D=actions[i]
	var palm:Node3D=palms[i]
	var finger:Node3D=fingers[i]
	var mag:Node3D=mags[i]
	finger.rotation.x=-action.trigger*.148
	var pump:float=sin(clampf((.6-player.shot_time)/.42,0,1)*PI) if i==1 else 0.0
	var slide:float=action.stroke
	var reach:=.0
	palm.position=Vector3.ZERO
	palm.rotation=Vector3.ZERO
	if i==0:
		act.position.z=maxf(slide,player.magazines.bolt(i,player.ammo[i]))*.055
		hammer.rotation.x=slide*.48
		knot.position.z=-.15+act.position.z
		knot.rotation.x=.122*sin(w)*m+.056*sin(t*4)+slide*.41
		reach=swap_hands[i].pose(player,act)
	elif i==1:
		pump+=player.loader.slide
		act.position.z=pump*.077
		carrier.position.z=pump*.061
		insert.pose(player,act,palm,mag,spares)
		reach=insert.reach
	else:
		voltage.update(player.ammo[2],dt)
		act.position.z=maxf(slide,player.magazines.bolt(i,player.ammo[i]))*.062
		reach=swap_hands[i].pose(player,act)
	player.gait.pose(player,a,aim,lift,equip,maxf(lower,relaxed))
	var close:float=brace.fold(player,a,dt,aim,lift,equip,maxf(lower,relaxed))
	var glance:=smoothstep(.969,1.406,-player.head.rotation.x)
	var able:=maxf(.0,1.-maxf(maxf(aim,lift),maxf(maxf(equip,lower),relaxed)))
	if player.primary or player.shot_time>.0 or player.rifle_burst>0:
		low_carry=.0
	else:
		low_carry=move_toward(low_carry,.0 if player.shove.moving else 1.,dt*(11.7 if player.shove.moving else 4.397))
	var hang:float=glance*smoothstep(.0,1.,low_carry)*able
	if hang>.0:
		a.position+=Vector3(.228,-.127,.0)*hang
		a.rotation+=Vector3(.148,-.409,.049)*hang
	player.shove.pose(player,a)
	var lifted:float=view.display(player,a,dt)
	var handling:=maxf(close*.623,maxf(lift,maxf(aim*.349,run*.491*k)))
	handling=maxf(handling,maxf(player.shove.weight,lifted))
	var support:=maxf(reach,maxf(handling,.881*pump))
	if i!=1:support=maxf(support,smoothstep(.0,.384,swap_hands[i].hooked))
	cuffs[i].point_elbow(a,support*(1.-view.release))
	wrists[i].point_elbow(a,maxf(handling,reach*.641))
	hp_shown=lerpf(hp_shown,player.hp,1.-exp(-dt*5.2))
	monitors[i].point_to(hp_shown)
	firelight.advance(dt,a,sockets[i],player.velocity)
	cases.tick(dt,a,act,pump)
