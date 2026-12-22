extends "res://geo.gd"

const Pendant=preload("res://art/pendant.glb")
const Bulkhead=preload("res://art/caged_light.glb")
const Sluice=preload("res://art/sluice.glb")
const Riser=preload("res://art/riser.glb")
const DECK:=.72
const WATER:=.767
var pressure=preload("res://pressure.gd").new()
var w
var gear
var atm
var spans:=[]
var stoppage:=[]
var gate_motor:Node3D
var switch_light:OmniLight3D
var open_level:=.0
var lever_flash:=0.
var marker_lights:=[]
var powered:=false
var wake:=0.
var key_lamp
var stagger:=[]
var local_time:=0.
var reflections:=[]
var manual:=false

func populate(world):
	w=world
	gear=world.gear
	mats=world.mats
	rng.seed=12371
	mats["puddlegrate"]=gear.treatments.walkway
	mats.puddlegrate.set_shader_parameter("floor_grating",true)
	mats["trunk"]=gear.treatments.plenum
	mats["jacket"]=gear.treatments.braided
	mats["bronze"]=gear.treatments.copper
	mats["bore"]=gear.treatments.edgeiron.duplicate()
	mats.bore.set_shader_parameter("world_space",true)
	mats["fastener"]=gear.treatments.nut.duplicate()
	mats.fastener.set_shader_parameter("world_space",true)
	mats["slats"]=gear.treatments.yellow
	basic("gallery_glass","c0fff8",.328,.023,6.531)
	basic("signal_paint","7cdbbf",.411,.035,.416)
	atm=preload("res://atmosphere.gd").new()
	add_child(atm)
	baking=true
	shell()
	deck()
	bays()
	trunks()
	entry()
	electrics()
	flush()
	barrier()
	exit_gate()
	lighting()
	leaks()
	reset_lamps()

func shell():
	draw_layers=2
	box(self,Vector3(18,DECK-.31,-25.5),Vector3(7.46,.62,38),"tunnel",true)
	box(self,Vector3(18,DECK+.011,-28),Vector3(7.21,.021,31),"tilefloor")
	box(self,Vector3(18,DECK+.012,-9.897),Vector3(7.21,.024,7.16),"tilefloor")
	draw_layers=1
	box(self,Vector3(18,5.76,-25.5),Vector3(7.46,.4,38),"tunnel",true)
	for z in [-6.65,-44.12]:
		box(self,Vector3(18,3.16,z),Vector3(7.5,5.3,.35),"tunnel",true)
	box(self,Vector3(14.364,3.12,-28.06),Vector3(.41,5.2,32.27),"tunnel",true)
	box(self,Vector3(14.364,3.12,-7.21),Vector3(.41,5.2,1.14),"slate",true)
	box(self,Vector3(21.63,3.12,-21.6),Vector3(.41,5.2,30.77),"tunnel",true)
	box(self,Vector3(21.63,3.12,-42.5),Vector3(.41,5.2,3.31),"tunnel",true)
	box(self,Vector3(21.63,4.83,-39),Vector3(.46,1.83,4.22),"slate",true)
	for i in 7:
		var z:float=-13.56-4.758*i
		spans.append(z)
		for s in [-1,1]:
			var x:float=18.+s*3.
			box(self,Vector3(x,3.079,z),Vector3(.61,5.01,.575),"tunnel")
			box(self,Vector3(x,1.03,z),Vector3(.752,.81,.76),"stone")
			box(self,Vector3(x,5.178,z),Vector3(1.,.51,.926),"stone")
			for h in [1.451,4.913]:
				box(self,Vector3(x,h,z),Vector3(.817,.132,.793),"iron")
			box(self,Vector3(x-s*.291,3.207,z),Vector3(.083,4.4,.495),"rust")
			box(self,Vector3(x-s*.356,3.207,z),Vector3(.145,4.401,.062),"iron")
			for j in 7:
				var p:=Vector3(x-s*.33,1.751+j*.48,z+.172)
				rod(self,p,p-Vector3.RIGHT*.041*s,.036,"fastener",6)
			var gusset:=Vector3(x,4.344,z)
			beam(self,gusset,Vector3(x-s*.918,5.294,z),.191,.278,"rust")
		box(self,Vector3(18,5.284,z),Vector3(7.174,.414,.123),"rust")
		for h in [5.068,5.494]:
			box(self,Vector3(18,h,z),Vector3(7.18,.084,.331),"trunk")
	for i in 5:
		var x:=15.25+i*1.392
		box(self,Vector3(x,5.498,-28.44),Vector3(.14,.226,30.74),"iron")
		for j in range(1,7):
			var z:float=spans[j]+2.38
			box(self,Vector3(x+.682,5.508,z),Vector3(1.229,.08,4.46),"slate")

# Generate the visual and the collidable lattice from the very same bars.
# Thin rungs are only probed by the projectile ray, never the walk capsule.
var lattice:=PackedVector3Array()
var corners:=PackedVector3Array()

func bar(at:Vector3,size:Vector3,key:String):
	box(self,at,size,key)
	lattice.append_array(Transform3D(Basis.from_scale(size),at)*corners)

func deck():
	corners=BoxMesh.new().get_faces()
	# Air gaps in the galvanised walkway reveal the flood below it.
	draw_layers=2
	for s in [-1,1]:
		var x:=18.+float(s)*.849
		bar(Vector3(x,.768,-28.475),Vector3(.076,.056,30.36),"rust")
		bar(Vector3(x,.797,-28.475),Vector3(.031,.012,30.36),"puddlegrate")
		for j in 22:
			var z:float=-13.516-j*1.374
			rod(self,Vector3(x,.793,z),Vector3(x,.809,z),.021,"fastener",6)
	for j in 32:
		var x:=18.+(j-15.5)*.05
		bar(Vector3(x,.777,-28.475),Vector3(.011,.0376,30.36),"puddlegrate")
	for j in 22:
		var z:float=-13.297-j*1.38
		bar(Vector3(18,.777,z),Vector3(1.68,.041,.046),"bore")
		for k in range(1,17):
			bar(Vector3(18,.782,z-.0811*k),Vector3(1.612,.023,.013),"puddlegrate")
		for s in [-1,1]:
			bar(Vector3(18+s*.748,.784,z-.063),Vector3(.113,.023,.092),"rust")
			var u:=Vector3(18+s*.752,.792,z-.067)
			rod(self,u,u+Vector3.UP*.009,.019,"fastener",6)
	# Dry slotted bridge across the two-metre throat and the service landing.
	for i in 4:
		var z:float=-9.424-i*1.03
		bar(Vector3(18,.743,z),Vector3(1.864,.04,.992),"iron")
		for s in [-1,1]:
			bar(Vector3(18+s*.861,.767,z),Vector3(.046,.012,.977),"yellow")
			for t in [-1,1]:
				var p:=Vector3(18+s*.769,.752,z+t*.442)
				rod(self,p,p+Vector3.UP*.019,.022,"fastener",6)
	for i in 36:
		bar(Vector3(18,.763,-13.02+i*.114),Vector3(1.54,.007,.023),"trunk")
	bar(Vector3(18,.763,-13.232),Vector3(2.07,.043,.249),"rust")
	bar(Vector3(20.037,.765,-39),Vector3(2.54,.066,2.139),"iron")
	for z in [-40.,-38.]:
		bar(Vector3(20.037,.805,z),Vector3(2.534,.018,.062),"yellow")
	draw_layers=1
	var bound:=ConcavePolygonShape3D.new()
	bound.set_faces(lattice)
	bound.backface_collision=true
	var grid:=StaticBody3D.new()
	grid.collision_layer=16
	grid.collision_mask=0
	grid.name="Сварная решётка"
	add_child(grid)
	var shape:=CollisionShape3D.new()
	shape.shape=bound
	shape.set_meta(&"finish","steel")
	grid.add_child(shape)
	lattice.clear()
	corners.clear()


func bays():
	for s in [-1,1]:
		var inner:float=-float(s)
		var x:float=18.+s*3.412
		for i in 6:
			var z:float=spans[i]-2.38
			if s==1 and i==5: continue
			var center:=Vector3(x,3.396,z)
			# Deep arched revetments with radial voussoirs, grilles and a second wall.
			var a:=1.333
			box(self,center-Vector3.UP*.633,Vector3(.095,3.709,2.41),"ink")
			for q in [-1,1]:
				box(self,Vector3(x+inner*.122,2.145,z+q*1.684),Vector3(.324,2.687,.806),"tunnel")
				for k in 6:
					box(self,Vector3(x+inner*.232,1.128+k*.41,z+q*1.27),Vector3(.492,.396,.351),"stone")
				box(self,Vector3(x+inner*.198,3.367,z+q*1.296),Vector3(.614,.185,.516),"slate")
			for j in 17:
				var t:float=(float(j)+.5)*PI/17.
				var p:=center+Vector3(inner*.242,a*sin(t),a*cos(t))
				box(self,p,Vector3(.486,.24,.317),"stone" if j!=8 else "plaster",false,Vector3(-t,0,0))
				var inside:=center+Vector3(inner*.124,a*.85*sin(t),a*.85*cos(t))
				rod(self,inside,center+Vector3(inner*.124,-.21,0),.021,"iron",7)
			box(self,center+Vector3(inner*.146,-.226,0),Vector3(.371,.192,2.334),"slate")
			for j in range(-5,6):
				var u:=float(j)*.194
				var p:=center+Vector3(inner*.11,-1.842,u)
				rod(self,p,p+Vector3.UP*1.625,.028,"bore",8)
			for j in 3:
				var p:=center+Vector3(inner*.113,-1.729+j*.622,-1.151)
				rod(self,p,p+Vector3.BACK*2.323,.029,"iron",8)
			for j in [-1,1]:
				var p:=center+Vector3(inner*.094,-1.56,j*.782)
				box(self,p,Vector3(.064,1.074,.12),"conduit")
				if i%2==1: box(self,p+Vector3.UP*.753,Vector3(.022,1.031,.066),"signal_paint")


func trunks():
	# Two main pipes run parallel, with a large return line high up on the left.
	for s in [-1,1]:
		var x:float=18.+s*2.345
		var yaw:float=0. if s==1 else PI
		var origin:=Vector3(x,1.482,-13.619)
		var length:=23.234 if s==1 else 28.994
		var far:=origin-Vector3.BACK*length
		rod(self,origin,far,.312,"trunk",28)
		walking_block(self,(origin+far)*.5,Vector3(.774,1.49,length))
		var pipe:=StaticBody3D.new()
		pipe.collision_layer=16
		pipe.collision_mask=0
		add_child(pipe)
		var jacket:=CollisionShape3D.new()
		var cylinder:=CylinderShape3D.new()
		cylinder.height=length
		cylinder.radius=.312
		jacket.position=(origin+far)*.5
		jacket.rotation.x=PI*.5
		jacket.shape=cylinder
		pipe.add_child(jacket)
		for p in [origin,far]:
			flange(self,p,Vector3.BACK,.325,"bore",10)
			rod(self,p-Vector3.BACK*.081,p+Vector3.BACK*.082,.293,"rust",22)
		for j in 5:
			var z:float=spans[j]-(2.944 if j==0 else 1.921) if s==1 else spans[j]-1.397
			var foot:=Vector3(x,.861,z)
			box(self,foot,Vector3(.837,.31,1.012),"stone")
			box(self,foot+Vector3.UP*.129,Vector3(.888,.064,1.067),"slate")
			var is_valve:=j%2==0 if s==1 else j%2==1
			if is_valve:
				var seat=gear.install(Sluice,self,Vector3(x,1.482,z),Vector3(0,yaw,0))
				pressure.fit(self,seat)
				walking_block(self,Vector3(x-s*.339,1.474,z),Vector3(.717,.75,.534))
			else:
				box(self,foot+Vector3.UP*.164,Vector3(.534,.298,.566),"iron")
				flange(self,Vector3(x,1.482,z),Vector3.BACK,.315,"iron")
				for k in [-1,1]:
					var anchor:=foot+Vector3(k*.24,.021,0)
					box(self,anchor+Vector3.UP*.24,Vector3(.086,.524,.179),"rust")
					rod(self,anchor+Vector3.UP*.396,anchor+Vector3.UP*.519,.042,"fastener",6)
			var vent:=Vector3(x,1.482,z-1.383)
			if j<4 or s==-1:
				gear.install(Riser,self,vent,Vector3(0,yaw,0))
			var inset:=Vector3(x+s*.494,1.935,z)
			for k in 2:
				var p:=inset+Vector3(s*.066*k,.228*k,0)
				if j==0:
					p.z=origin.z
					rod(self,p,p-Vector3.BACK*length,.047+.036*k,"rust" if k else "iron",10)
				else:
					flange(self,p,Vector3.BACK,.049+.036*k,"bore",5)
		for i in 6:
			var z:=origin.z-4.726*i
			if z<far.z: continue
			box(self,Vector3(x+s*.537,1.22,z),Vector3(.703,.926,.454),"tunnel")
			box(self,Vector3(x+s*.404,1.797,z),Vector3(.413,.087,.184),"iron")
	# The elevated insulated pipe changes height near the far landing.
	var p:=Vector3(15.543,3.126,-13.54)
	rod(self,p,p-Vector3.BACK*27.42,.352,"trunk",32)
	for i in 6:
		p.z=-13.93-i*4.761
		flange(self,p,Vector3.BACK,.357,"bore",10)
		var q:=p-Vector3.BACK*2.086
		for dz in [-.251,.251]:
			var u:Vector3=q+Vector3.BACK*dz
			ring(self,u,Vector3.BACK,.357,.031,"iron",26,6)
			rod(self,u-Vector3.RIGHT*.351,u+Vector3(-.351,1.971,0),.032,"rust",7)
			rod(self,u+Vector3.RIGHT*.351,u+Vector3(.351,1.971,0),.032,"rust",7)
			box(self,u+Vector3.UP*1.831,Vector3(.882,.095,.135),"bore")
		for n in 2:
			var pos:=q+Vector3(.214,.352,-.629-n*.255)
			rod(self,pos-Vector3(.058,.071,0),pos+Vector3.UP*.06,.043,"bore",8)
	for s in [-1,1]:
		for i in 3:
			var x:float=18+s*(2.151+.23*i)
			var h:=4.042+i*.204
			var v:=Vector3(x,h,-13.29)
			rod(self,v,v-Vector3.BACK*30.18,.047+i*.034,"trunk" if i%2==0 else "rust",14)
			for z in spans:
				rod(self,Vector3(x,h,z-.077),Vector3(x,h,z+.077),.067+i*.049,"fastener",14)
	# Decommissioned return drops into a plugged filter at the end of the run.
	p.z=-40.96
	bend(self,p,p-Vector3.BACK*1.022,p-Vector3.BACK*1.022-Vector3.UP*.971,.349,"trunk",12,24)
	rod(self,Vector3(p.x,2.2,-41.982),Vector3(p.x,.822,-41.982),.35,"trunk",24)
	flange(self,Vector3(p.x,1.973,-41.982),Vector3.UP,.351,"bore",10)
	box(self,Vector3(p.x,.867,-41.982),Vector3(1.071,.388,1.064),"stone")


func entry():
	for s in [-1,1]:
		var inner:float=-float(s)
		var mount:=pivot(self,Vector3(-.171,0,-.077) if s==-1 else Vector3(.052,0,-1.147))
		var x:float=18.+s*1.564
		var wall:=Vector3(18+s*2.52,3.126,-13.647)
		box(mount,wall,Vector3(2.496,5.105,.451),"tunnel",true)
		box(mount,Vector3(x,2.4,-13.419),Vector3(.496,3.551,.246),"stone")
		box(mount,Vector3(x,1.103,-13.196),Vector3(.597,.737,.819),"slate")
		var casing:=Vector3(x+inner*.244,2.358,-13.245)
		box(mount,casing,Vector3(.198,3.312,.368),"rust")
		box(mount,casing+Vector3.BACK*.193,Vector3(.281,3.337,.07),"bore")
		box(mount,casing+Vector3.RIGHT*inner*.083,Vector3(.052,3.318,.512),"bore")
		for i in 12:
			var p:=Vector3(casing.x+.0,.921+i*.264,-13.028)
			rod(mount,p,p+Vector3.BACK*.038,.036,"fastener",8)
			oval(mount,p+Vector3.BACK*.029,Vector3(.033,.033,.019),"fastener",Vector3.ZERO,8)
		for y in [1.01,2.293,3.789]:
			var p:=Vector3(x-.096*inner,y,-13.135)
			box(mount,p,Vector3(.463,.107,.166),"iron")
			for dx in [-.17,.17]:
				rod(mount,p+Vector3(dx,0,.082),p+Vector3(dx,0,.112),.031,"fastener",6)
		beam(mount,Vector3(casing.x,3.511,-13.205),Vector3(casing.x+inner*.491,3.956,-13.205),.136,.336,"iron")
	box(self,Vector3(18,4.611,-13.448),Vector3(3.712,1.475,.689),"stone",true)
	box(self,Vector3(18,3.866,-13.233),Vector3(2.923,.18,.426),"rust")
	box(self,Vector3(18,3.781,-13.237),Vector3(2.958,.06,.55),"bore")
	for i in 8:
		var x:=16.832+i*.327
		rod(self,Vector3(x,3.876,-13.067),Vector3(x,3.876,-12.982),.038,"fastener",6)
	# Caged lamp on the left jamb.
	var at:=Vector3(16.379,3.031,-13.271)
	var fixture:Node3D=gear.install(Bulkhead,self,at,Vector3(0,.188,0))
	fixture.scale=Vector3.ONE*.816
	box(self,Vector3(16.334,3.021,-13.39),Vector3(.332,.712,.201),"bore")
	var wire:=at+Vector3(0,-.331,.135)
	rod(self,wire,wire-Vector3.UP*.155,.031,"bronze",9)
	box(self,wire-Vector3.UP*.274,Vector3(.248,.283,.111),"iron")
	for i in 2:
		var p:=wire+Vector3(-.052+i*.089,-.34,0)
		bend(self,p,p-Vector3.UP*.229,p+Vector3(-.25,-.229,0),.024,"jacket",7,8)
		rod(self,p+Vector3(-.25,-.229,0),p+Vector3(-1.961,-.229,0),.024,"jacket",8)

	w.relay=preload("res://relay.gd").new()
	add_child(w.relay)
	w.relay.build(w)
	w.lever=w.relay.handle
	w.panel_light=w.relay.lens
	var panel:Node3D=w.relay.board
	for s in [-1,1]:
		for j in 3:
			var p:=Vector3(s*(.164+j*.137),1.142,-.271+.031*j)
			var q:=p+Vector3.UP*(.401+j*.111)
			var c:=q+Vector3.BACK*(-.206-j*.058)
			rod(panel,p,q,.034,"jacket",10)
			bend(panel,q,q+Vector3.UP*.172,c+Vector3.UP*.172,.034,"jacket",7,10)
			rod(panel,c+Vector3.UP*.172,c+Vector3(.0,.172,-.754),.034,"jacket",9)
			rod(panel,p+Vector3.UP*.129,p+Vector3.UP*.176,.042,"fastener",10)
	for i in 4:
		var p:=Vector3(-.649-.066*i,-1.318,-.196)
		var q:=p+Vector3.UP*(2.33-.124*i)
		rod(panel,p,q,.026,"jacket",9)
		bend(panel,q,q+Vector3.UP*.198,q+Vector3(0,.198,-.268),.026,"jacket",8,9)
		rod(panel,q+Vector3(0,.198,-.268),q+Vector3(0,.198,-.781),.026,"jacket",9)
	for i in 4:
		var p:=Vector3(-.756,-1.037+.562*i,-.192)
		box(panel,p,Vector3(.343,.067,.083),"iron")
		for s in [-1,1]:
			var q:Vector3=p+Vector3.RIGHT*.136*s
			rod(panel,q,q+Vector3.BACK*.061,.018,"fastener",6)


func electrics():
	# Sagging conductors and a perforated suspended tray down the dry side.
	for i in 6:
		var z:float=spans[i]
		var far:float=spans[i+1]
		var a:=Vector3(19.881,4.76,z)
		var b:=Vector3(19.881,4.76,far)
		for j in 2:
			var px:float=19.881+(2*j-1)*.178
			box(self,Vector3(px,4.663,(z+far)*.5),Vector3(.048,.159,4.824),"iron")
			rod(self,Vector3(px,4.642,z),Vector3(px,5.267,z),.027,"bore",7)
			rod(self,Vector3(px,4.609,z),Vector3(px,4.673,z),.054,"fastener",6)
		for j in 17:
			box(self,Vector3(19.881,4.624,z-j*.284),Vector3(.373,.056,.04),"rust")
		var spread:=rng.randf_range(.436,1.036)
		for j in 5:
			var p:=a+Vector3(-.861+j*.092,-.041*j,0)
			var q:=b+Vector3(-.66+j*.094,-.012*j,0)
			cable(self,p,q,spread+sin(float(i*7+j)*1.3)*.196,.024 if j!=2 else .044,"jacket",14)
			cable(self,p-Vector3.UP*.1,a+Vector3.UP*.44,.027,.039,"jacket",5)
		for j in 4:
			var v:=Vector3(16.931,.267*j+4.384,z)
			rod(self,v,v-Vector3.BACK*4.793,.056,"bore" if j==0 else "trunk",9)
			box(self,v,Vector3(.168,.146,.094),"fastener")
		cable(self,Vector3(17.959,5.043,z),Vector3(18,4.694,z-2.37),.254,.019,"jacket")
	for i in w.LAMP_Z.size():
		var z:float=w.LAMP_Z[i]
		var y:float=4.066+(.138 if i==4 else .046*cos(i*4.343))
		var p:=Vector3(18,y,z)
		var top:=Vector3(18,5.416,z)
		box(self,top,Vector3(.31,.094,.344),"bore")
		rod(self,top,p+Vector3.UP*.926,.04,"jacket",8)
		for u in 6:
			ring(self,p+Vector3.UP*(.532+u*.0774),Vector3.BACK if u%2 else Vector3.RIGHT,.049,.01,"bore",12,5)
		var root:=pivot(self,p+Vector3.UP*.511)
		var fixture:Node3D=gear.install(Pendant,root,-Vector3.UP*.511)
		var glass:MeshInstance3D=fixture.find_child("Porcelain",true,false)
		var cone:=spot(root,Vector3(0,-.806,-.018),Vector3(.0,-4.06,-.071),"b6fff1",0.,5.688,44.5)
		cone.light_volumetric_fog_energy=.657
		cone.light_cull_mask=3
		cone.reparent(self,true)
		cone.spot_attenuation=.812
		cone.spot_angle_attenuation=1.012
		cone.shadow_bias=.046
		cone.shadow_normal_bias=.526
		var fill:=point(root,Vector3(0,-.633,.0),"c2ffff",0.,3.971)
		fill.light_volumetric_fog_energy=.354
		var shaft:MeshInstance3D=atm.beam(p-Vector3.UP*.226,Vector3(18,.551,z-1.228),.22,2.818,"a8e7de",.421,.176,.483)
		shaft.material_override.set_shader_parameter("proximity",4.217)
		shaft.visible=false
		var bounce:=point(self,Vector3(18,1.756,z-.941),"73dcd9",0.,3.364)
		bounce.light_volumetric_fog_energy=.844
		bounce.light_cull_mask=3
		var halo:MeshInstance3D=atm.vapor(p-Vector3.UP*.066,1.43,1.024,"d6fff1",.281,.076)
		halo.visible=false
		w.gallery_lamps.append([glass,cone,fill,shaft,bounce,root,halo])
		stagger.append(0.)


func barrier():
	# Paired sliding safety rails. At eye level the player can always see and fire
	# over them. Their movement is synchronised with the interlock collision.
	var block:=StaticBody3D.new()
	block.collision_layer=8
	block.collision_mask=2
	add_child(block)
	w.latch=solid(self,Vector3(18,1.015,-13.688),Vector3(2.56,1.101,.128),Vector3.ZERO,block)
	for s in [-1,1]:
		var rail:=pivot(self,Vector3(18+s*.661,1.275,-13.688))
		stoppage.append(rail)
		box(rail,Vector3.ZERO,Vector3(1.302,.107,.116),"iron")
		for i in 12:
			var x:float=-.593+.108*i
			box(rail,Vector3(x,.0,.064),Vector3(.101,.096,.014),"slats" if i%2 else "black",false,Vector3(0,0,-.251))
		box(rail,Vector3(-.599*s,0,0),Vector3(.078,.181,.164),"bore")
		for side in [-1,1]:
			var p:=Vector3(-.599*s,side*.046,.081)
			rod(rail,p,p+Vector3.BACK*.024,.017,"fastener",6)
			var q:=Vector3(.523*s,0,.0)
			rod(rail,q+Vector3.UP*.071*side,q+Vector3.UP*.143*side,.036,"bronze",9)
		var wall:=Vector3(18+s*1.216,1.277,-13.64)
		box(self,wall,Vector3(.194,.331,.312),"bore")
		box(self,wall+Vector3.BACK*.141,Vector3(.134,.256,.068),"iron")

func exit_gate():
	w.gate=pivot(self,Vector3(21.46,DECK,-39))
	var static_gate:=StaticBody3D.new()
	w.gate.add_child(static_gate)
	box(w.gate,Vector3(0,1.76,0),Vector3(.26,3.54,4.114),"iron")
	solid(w.gate,Vector3(0,1.76,0),Vector3(.26,3.54,4.114),Vector3.ZERO,static_gate).set_meta(&"finish","steel")
	baking=true
	batch_target=w.gate
	for i in 11:
		box(w.gate,Vector3(-.166,.212+i*.296,.0),Vector3(.088,.209,4.02),"trunk")
		box(w.gate,Vector3(-.206,.284+i*.296,.0),Vector3(.024,.037,4.02),"rust")
	box(w.gate,Vector3(-.132,.081,.0),Vector3(.182,.162,4.132),"black")
	for i in 24:
		box(w.gate,Vector3(-.224,.099,.156*i-1.812),Vector3(.016,.143,.089),"yellow",false,Vector3(.365,0,0))
	flush()
	batch_target=null
	for z in [-41.018,-37.014]:
		box(self,Vector3(21.218,2.426,z),Vector3(.516,3.612,.226),"rust")
		box(self,Vector3(21.004,2.426,z),Vector3(.103,3.678,.316),"trunk")
		for j in 9:
			var p:=Vector3(20.952,1.034+.363*j,z)
			rod(self,p,p-Vector3.RIGHT*.046,.036,"fastener",7)
	box(self,Vector3(21.241,4.397,-39),Vector3(.714,.912,4.343),"stone")
	box(self,Vector3(20.867,4.42,-39),Vector3(.178,.622,3.426),"iron")
	w.exit_sign=sign3(self,Vector3(20.768,4.401,-39),MetroText.t("НА ПОВЕРХНОСТЬ","TO THE SURFACE"),.281,-PI/2,"63857d",true)
	w.exit_light=point(self,Vector3(20.19,3.812,-39),"8afad5",.0,6.125)
	w.exit_light.light_volumetric_fog_energy=.46


func lighting():
	key_lamp=point(self,Vector3(16.374,3.03,-12.851),"ffb256",2.652,4.421,true)
	key_lamp.light_volumetric_fog_energy=.312
	key_lamp.shadow_bias=.046
	key_lamp.shadow_normal_bias=.421
	# Both bulbs are fixed to this end of the gallery. The two hemispheres
	# keep the shadows dynamic without drawing six faces of the whole rig.
	key_lamp.omni_shadow_mode=OmniLight3D.SHADOW_DUAL_PARABOLOID
	switch_light=point(self,Vector3(19.056,3.161,-12.241),"ffca88",1.573,2.822,true)
	switch_light.light_volumetric_fog_energy=.093
	switch_light.shadow_bias=.021
	switch_light.shadow_normal_bias=.313
	switch_light.omni_shadow_mode=OmniLight3D.SHADOW_DUAL_PARABOLOID
	atm.vapor(Vector3(16.585,3.072,-12.865),1.69,1.31,"ffb550",.183,.044)
	# Cool light leaks through maintenance wells in the walls.
	for i in 6:
		var s:=1. if i%2==1 else -1.
		var z:float=spans[i]-2.38
		var p:=Vector3(18+s*2.489,3.319,z)
		var fill:=point(self,p,"739fa8",1.04 if i!=0 else .719,4.851)
		fill.light_volumetric_fog_energy=.265
		fill.omni_attenuation=1.342
		atm.vapor(p-Vector3.UP*1.52,3.849,2.016,"547a82",.059,.091)
	# The back wall is just visible. The animal stands between the light and the camera.
	var lights:=PackedVector3Array()
	for data in w.gallery_lamps: lights.append(data[1].global_position)
	mats.puddlegrate.set_shader_parameter("fixtures",lights)
	var mist:=point(self,Vector3(18,2.205,-41.179),"6ca3b8",.932,6.53)
	mist.light_volumetric_fog_energy=2.912
	atm.vapor(Vector3(18,2.531,-42.265),5.24,2.987,"4f878b",.116,.132)


func reset_lamps():
	mats.puddlegrate.set_shader_parameter("lit_count",0)
	w.lit_count=0
	for i in w.gallery_lamps.size():
		var a:Array=w.gallery_lamps[i]
		a[0].material_override=null
		a[1].light_energy=0.
		a[2].light_energy=0.
		a[3].visible=false
		a[4].light_energy=0.
		a[6].visible=false
		stagger[i]=0.
	set_barrier(0.)

func set_barrier(f:float):
	for j in 2:
		var s:=1. if j==1 else -1.
		stoppage[j].position.x=18.+s*(.661+f*1.229)
	open_level=f

func intensity(i:int,strength:float):
	var a:Array=w.gallery_lamps[i]
	var dim:=strength<.23
	a[0].material_override=mats.gallery_glass if not dim else null
	a[1].light_energy=4.829*strength
	a[2].light_energy=1.323*strength
	a[3].visible=not dim
	a[3].material_override.set_shader_parameter("brightness",strength*.377*(1. if i==0 else .79))
	a[4].light_energy=2.442*strength
	a[6].visible=not dim

func illuminate(i:int,instant:=false):
	stagger[i]=2. if instant else .001
	intensity(i,1. if instant else 1.181)
	w.lit_count=i+1
	mats.puddlegrate.set_shader_parameter("lit_count",w.lit_count)
	if not instant:
		w.game.sfx.at("igniter"+str(i),w.gallery_lamps[i][0].global_position,-7.38,1.,17.3)

func _physics_process(dt:float):
	if not is_visible_in_tree() or not w.game.player: return
	if w.game.mode!=w.game.PLAY: return
	local_time+=dt
	pressure.tick(dt)
	var action:bool=w.game.stage==w.game.POWER
	if action:
		var t:float=w.game.charge.clock
		set_barrier(smoothstep(1.882,4.259,t))
		if t>=4.143 and w.game.charge.previous<4.143:
			w.latch.set_deferred("disabled",true)
	if is_instance_valid(key_lamp):
		key_lamp.light_energy=(2.658+.039*sin(local_time*46.1)+.044*sin(local_time*31.391))*(.752 if action else 1.)
	for i in w.lit_count:
		var a:Array=w.gallery_lamps[i]
		var time:float=stagger[i]+dt
		stagger[i]=time
		var sway:float=.008+.009*i/5.+exp(-time*1.266)*.029
		var gap:float=absf(w.game.player.position.z-w.LAMP_Z[i])
		var actor_lit:bool=is_instance_valid(w.game.first) and w.game.first.state!=w.game.first.DEAD and absf(w.game.first.position.z-w.LAMP_Z[i])<3.19
		if a[1].shadow_enabled!=(gap<6.2 or actor_lit):
			a[1].shadow_enabled=gap<6.2 or actor_lit
		a[5].rotation.z=sway*sin(local_time*2.186+i*1.766)
		a[5].rotation.x=sway*.431*cos(local_time*2.627+i)
		var stage_gain:float=clampf(1.-(float(w.lit_count)-i-1.)*.245,.276,1.)
		var brightness:float=(.676 if i==0 else .513)*stage_gain
		if not action and not manual:
			var settle:float=smoothstep(.058,1.416,w.game.stage_t) if w.game.stage==w.game.ASSAULT else 1.
			brightness=lerpf(brightness,.121,settle)
		a[3].material_override.set_shader_parameter("brightness",brightness)
		if time<.41:
			var f:float=1.0+.45*exp(-time*6.068)
			if time>.046 and time<.119: f=.14
			if i==2 and time>.168 and time<.249: f=.038
			intensity(i,f)
		elif time-dt<.41:
			intensity(i,1.)


func leaks():
	# Air movement near the flooded channels. Keep the centre clear at eye level.
	for i in 6:
		var s:float=1. if i%2 else -1.
		var z:float=spans[i]-2.08
		var point0:=Vector3(18+s*1.617,.941,z)
		atm.vapor(point0,3.257,.804,"659ca4",.14 if i!=0 else .094,.048,{"vertical":true,"flow":Vector2(-.327*s,.206),"falloff":1.79})
		if i<4:
			var p:=Vector3(18+s*1.62,3.728,z-.162)
			var glimmer:=point(self,p,"75adbb",.957,3.712)
			glimmer.light_volumetric_fog_energy=.19
			glimmer.omni_attenuation=1.182
			glimmer.light_cull_mask=3
		var low_light:=point(self,Vector3(18+s*1.396,1.278,z-1.926),"92c5c7",.374,2.284)
		low_light.light_volumetric_fog_energy=.114
		low_light.light_cull_mask=3
	for p in [Vector3(15.786,2.817,-18.685),Vector3(20.097,1.746,-24.284),Vector3(15.409,2.847,-31.718)]:
		var side:=1. if p.x<18 else -1.
		atm.stream(p,.784,.129,.15*side,"95bec5",.491,1.87,.0131)
		var below:=Vector3(p.x,.838,p.z)
		atm.spray(below,Vector3(.05,.01,.04),29,.436,"a4c4ca",Vector2(.016,.054),Vector2(.186,1.785),8.83,.237)
		atm.vapor(below+Vector3.UP*.254,1.152,.627,"75aeb8",.138,.206)
	# Leaking packing gland, catching stray light under the return line.
	var origin:=Vector3(15.719,1.491,-19.854)
	atm.vapor(origin+Vector3(.504,.249,0.),2.214,.864,"82acb2",.234,.143,{"flow":Vector2(1.,-.28),"vertical":true,"falloff":2.46})
	atm.vapor(origin+Vector3(.357,.201,.0),1.85,.41,"b7c8c0",.221,.367,{"flow":Vector2(1.,-.37),"vertical":true})
	for i in 4:
		var z:float=spans[i+1]+.477
		atm.spray(Vector3(18,3.864,z),Vector3(1.562,.618,1.347),36,4.84,"99bfc2",Vector2(.013,.014),Vector2(.027,.131),.13,.37,{"gravity":Vector3(.013,-.092,.024),"drag":.062})
