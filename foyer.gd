extends "res://masonry.gd"
## Short optional refuges in the two courtyards. The door, letter boxes,
## railing and iron supports are solid for gunfire, the steps use a smooth ramp.
const Entrance=preload("res://art/vestibule.glb")
const Signs=preload("res://graphics/neighbours.gd")
const LIGHT="ffac50"
const PITCH=.474
var w
var gear
var parts:Dictionary
var entries:={}
var landings:=[]

func prepare(world):
	w=world
	gear=world.gear
	mats=w.mats
	gear.sources.append(Signs)
	rng.seed=160272
	gear.finish("doorsch","386263",.387,.32,.787,.77,.914,gear.Paint,{"gloss":.47,"break_up":.47})
	gear.finish("edgedoor","5b4534",.432,.646,.877,.871,.643,gear.Bluing)
	gear.finish("ornament","68432f",.492,.451,.817,.756,.776,gear.Paint,{"gloss":.462})
	gear.finish("postbox","809084",.451,.366,.771,.684,1.076,gear.Paint,{"break_up":.643,"gloss":.51})
	gear.finish("lectern","6c6857",.374,.547,.465,.795,.834,gear.Paint,{"gloss":.473})
	gear.finish("flyer","c9b797",.838,.0,.029,.054,.612,gear.Fabric,{"grain":.431})
	gear.finish("frosted","ffb457",.321,.037,.011,.133,.261,gear.Paint,{"grain":.124,"lit":7.423})
	w.surfaces.limewash("entrancecoat","839985",{"span":1.93,"age":.839})
	parts=gear.library(Entrance)
	baking=true

func add(address:String,house:Node3D,pos:Vector3,can_enter:bool):
	var g:=pivot(house,pos)
	g.name="Парадная"
	if not entries.has(address):entries[address]=g
	for name1 in ["Gatehouse","Awning","Doorstep"]:
		prefab(g,parts[name1],Vector3.ZERO)
		bullet_mesh(g,parts[name1],Vector3.ZERO)
	for side in [-1,1]:
		var place:=Vector3(1.196*side,.0,.0)
		prefab(g,parts.LandingRail,place)
		bullet_mesh(g,parts.LandingRail,place)
		for p in [Vector3(.0,1.05,.894),Vector3(.0,.676,2.079)]:
			walking_block(g,place+p,Vector3(.096,1.116,1.393 if p.z<1. else 1.183),Vector3(.0 if p.z<1. else PITCH,.0,.0))
		walking_block(g,Vector3(1.665*side,1.426,2.218),Vector3(.181,3.126,.181))
	var hinge:=Vector3(-.791,.625,.059)
	var angle:=-1.751 if can_enter else -.021
	var turn:=Vector3(.0,angle,.0)
	prefab(g,parts.SteelDoor,hinge,turn)
	bullet_mesh(g,parts.SteelDoor,hinge,turn)
	walking_block(g,hinge+Basis.from_euler(turn)*Vector3(.563,1.022,-.012),Vector3(1.144,2.076,.181),turn)
	var rise:=.582
	var depth:=1.133
	var run:=Vector2(rise,depth)
	var centre:=Vector3(.0,.5*rise,1.563+depth*.5)-Vector3(.0,cos(PITCH),sin(PITCH))*.075
	walking_block(g,centre,Vector3(2.518,.15,run.length()+.017),Vector3(PITCH,0,0))
	walking_block(g,Vector3(.0,.244,.768),Vector3(2.564,.674,1.61))
	var plate:=Vector3(1.239,2.252,.059)
	box(g,plate,Vector3(.377,.246,.061),"iron")
	ink(g,"address"+address,plate+Vector3.BACK*.034,.369,.239,.11,.015)
	if can_enter:
		var nameplate:=Vector3(2.602,2.351,.056)
		box(g,nameplate,Vector3(1.753,.317,.082),"iron")
		ink(g,"lower",nameplate+Vector3.BACK*.043,1.723,.293,.386,-.013)
		inside(g,address)
		landing_light(g)
	wall_papers(g)
	var v=Vector3(.0,2.857,.093)
	prefab(g,parts.LandingLamp,v)
	bullet_mesh(g,parts.LandingLamp,v)
	for s in [-1,1]:
		var branch:=Vector3(s*1.48,3.256,2.661)
		var rot:=Vector3(.0,.0,rng.randf_range(-.41,.365))
		var vine:Mesh=w.trees.samples["Climber"+str(rng.randi_range(0,2))]
		prefab(g,vine,branch,rot,Vector3(.51,.553,.581))
	landings.append(g)
	return g

func ink(base:Node3D,key:String,p:Vector3,width:float,height:float,age:=.39,lean:=.0,tears:=.0):
	var options={"patina":age,"emission":.019,"tears":tears}
	var material1=gear.print_material(key,options)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad(base,p,Vector2(width,height),material1,Vector3(0,0,lean))
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func wall_papers(g:Node3D):
	var poster:=Vector3(1.121,1.689,.027)
	box(g,poster,Vector3(.516,.766,.032),"wood",false,Vector3(.0,.0,.016))
	ink(g,"evening",poster+Vector3.BACK*.017,.452,.608,.616,-.041,.583)
	ink(g,"ad_skiff",poster+Vector3(.107,-.23,.019),.176,.274,.51,.077,.916)
	ink(g,"ferryhours",poster+Vector3(-.071,.009,.023),.268,.372,.176,.041)
	ink(g,"foyer",Vector3(.582,2.331,.035),.348,.128,.362,-.013)
	ink(g,"ad_skiff",Vector3(-1.238,1.173,.006),.221,.341,.66,-.213,.891)


func inside(g:Node3D,address:String):
	# A landing and a locked stairwell. A buried bulkhead closes the route here.
	box(g,Vector3(0,.271,-1.472),Vector3(3.128,.617,3.023),"tilefloor",true)
	box(g,Vector3(.0,2.978,-1.419),Vector3(3.161,.161,3.057),"plaster",true)
	for s in [-1,1]:
		var edge:float=1.526*s
		box(g,Vector3(edge,1.671,-1.452),Vector3(.093,2.387,2.967),"entrancecoat",true)
		box(g,Vector3(1.462*s,1.384,-1.464),Vector3(.041,1.657,2.959),"tile")
		box(g,Vector3(1.448*s,2.211,-1.479),Vector3(.044,.067,2.953),"wood")
		box(g,Vector3(1.431*s,.662,-1.475),Vector3(.046,.146,2.926),"slate")
		var stop:float=.841
		var inset:=1.505-stop
		var centre:float=(stop+inset*.5)*s
		box(g,Vector3(centre,1.686,-.167),Vector3(inset,2.557,.304),"entrancecoat")
		box(g,Vector3(centre,1.374,-.328),Vector3(inset,1.658,.035),"tile")
		box(g,Vector3(centre,2.21,-.347),Vector3(inset,.067,.039),"wood")
		box(g,Vector3(.833*s,1.648,-.276),Vector3(.086,2.142,.092),"iron")
		var dx:float=.789 if s<0 else .364
		var wide:float=1.477-dx
		walking_block(g,Vector3((dx+wide*.5)*s,1.619,-.112),Vector3(wide,2.681,.251))
	box(g,Vector3(0,2.847,-.163),Vector3(1.812,.229,.291),"entrancecoat")
	box(g,Vector3(.0,2.724,-.284),Vector3(1.742,.074,.105),"iron")
	box(g,Vector3(0,1.667,-2.899),Vector3(3.036,2.478,.128),"entrancecoat",true)
	box(g,Vector3(0,1.162,-2.816),Vector3(3.046,1.273,.041),"tile")
	var main_pos:=Vector3(-.449,1.781,-2.628)
	prefab(g,parts.Letters,main_pos)
	bullet_mesh(g,parts.Letters,main_pos)
	walking_block(g,main_pos,Vector3(1.637,1.159,.371))
	ink(g,"postrooms",main_pos+Vector3(.0,.729,-.191),.689,.137,.327)
	for j in 4:
		for i in 5:
			if (i==3 and j==2) or (i==0 and j==2) or (i==4 and j==1):continue
			var q:=main_pos+Vector3((i-2)*.305,(1.5-j)*.261-.054,.104)
			ink(g,"box"+str(j*5+i+1),q,.059,.03,.256,-.024)
	var door_pos:=Vector3(.874,1.62,-2.683)
	box(g,door_pos,Vector3(1.012,2.133,.263),"tunnel",true)
	box(g,door_pos+Vector3.BACK*.116,Vector3(.931,2.026,.111),"coach")
	for h in [-.48,.457]:
		box(g,door_pos+Vector3(0,h,.176),Vector3(.791,.826,.036),"iron")
		box(g,door_pos+Vector3(0,h,.202),Vector3(.748,.787,.018),"coach")
	for k in range(3):
		var y:float=k*.296-.372
		box(g,door_pos+Vector3(.0,y,.27+.031*k),Vector3(1.228,.122,.054),"wood",false,Vector3(.0,.0,.436 if k==1 else -.274))
	for h in [1.71,2.423]:
		cable(g,Vector3(-1.361,h,-.073),Vector3(-1.422,h+.126,-2.521),.128,.013,"black")
	var notice:=pivot(g,Vector3(1.441,1.897,-1.183),Vector3(.0,-PI*.5,.0))
	ink(notice,"ferryhours",Vector3(.0,.0,.014),.336,.477,.194,.036,.271)
	ink(notice,"ad_skiff",Vector3(.215,-.285,.016),.232,.373,.368,-.126,.651)
	ink(notice,"evening",Vector3(-.416,.084,.013),.407,.536,.578,-.041,.416)

func landing_light(g:Node3D):
	var porch:=point(g,Vector3(-.018,2.793,.349),LIGHT,3.429,4.292,true)
	porch.light_volumetric_fog_energy=.579
	porch.omni_attenuation=1.62
	porch.shadow_bias=.046
	porch.distance_fade_enabled=true
	porch.distance_fade_begin=22.
	porch.distance_fade_shadow=17.
	porch.distance_fade_length=7.
	point(g,Vector3(-.418,2.519,-1.535),"f4bc87",1.034,2.821)
	var lamp:Node3D=bulb(g,Vector3(-.427,2.644,-1.672),"amber",.721)
	rod(g,lamp.position+Vector3.UP*.102,lamp.position+Vector3.UP*.287,.045,"iron",8)
