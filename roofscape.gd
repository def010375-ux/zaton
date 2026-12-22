extends "res://masonry.gd"
## Shared services on the walls and roofs of the estate. All positions are in
## the local system of their building, measured from finished ground level.
const PW:=3.21
const PH:=3.04
const D:=PW*3.
const Plant=preload("res://art/plumbing.glb")
var p:Dictionary
var w
var gear
var poles:=[]

func prepare(world):
	w=world
	gear=world.gear
	mats=w.mats
	gear.treatments.slab=mats.stone
	gear.finish("spout","98938b",.446,.534,.633,.773,.945,gear.Paint,{"gloss":.47,"break_up":.816})
	gear.finish("zinc","807567",.526,.636,.614,.769,.829,gear.Bluing,{"break_up":.461})
	mats.gas=gear.finish("gas","eaaf36",.441,.318,.747,.746,.848,gear.Paint,{"gloss":.458,"break_up":.816})
	gear.finish("throat","342d27",.489,.481,.376,.663,.673,gear.Bluing)
	gear.finish("motor","887965",.481,.517,.826,.645,.734)
	gear.finish("dross","e0d9b8",.517,.233,.744,.732,.588,gear.Paint,{"gloss":.44,"break_up":.776})
	gear.finish("mill","89857c",.47,.613,.584,.62,.874)
	gear.finish("tape","795437",.531,.067,.331,.481,.374,gear.Fabric)
	p=gear.library(Plant)
	rng.seed=210493
	baking=true
	cell_span=Vector3(32,42,32)

func add(address:String,g:Node3D,levels:int,layout:String,damage:int):
	var n:=layout.length()
	var wide:=PW*n
	var h:=PH*levels
	parapet(g,wide,h,damage<levels)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(1,n):
		var x:float=PW*(i-n*.5)
		var pattern:=layout[i]
		var left:=layout[i-1]
		if i%6==1 or (i%2==1 and left=="P") or i==n-1:
			downpipe(g,x,levels)
		if i%3==2:
			for j in range(1,levels-1):
				if pattern=="L" or rng.randf()>.487:continue
				conditioner(g,x+.612,j*PH+2.661,0.)
		if i%4==1:
			var anchor:=Vector3(x,h+.248,.236)
			var mid:=Vector3(x+rng.randf_range(-.131,.183),h*.436,.193)
			var low:=Vector3(x,h*.143,.241)
			cable(g,anchor,mid,.454,.015,"black",6)
			cable(g,mid,low,.577,.014,"black",5)
			cable(g,low,low+Vector3(PW,h*.067,.08),.638,.013,"black",9)
	if n>4:
		if address in ["14","16","17а","18","19","20","21"]:
			conditioner(g,-wide*.5-.129,4.783,-2.14,-PI*.5)
		piping(g,layout,wide)
		if address in ["17а","16","19","20","21","24"]:
			creepers(g,wide)
	if address=="17а":
		# A crooked wire runs to a room that lost its front wall.
		var a:=Vector3(-wide*.5-.143,7.46,-3.118)
		cable(g,a,a+Vector3(.022,1.327,2.967),1.241,.013,"black",14)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func parapet(g:Node3D,wide:float,h:float,open:bool):
	var loss:=PW if open else .0
	box(g,Vector3(loss*.5,h+.327,-.119),Vector3(wide-loss,.417,.281),"stone")
	box(g,Vector3(loss*.5,h+.548,-.114),Vector3(wide-loss+.117,.048,.367),"steel")
	for edge in [-1,1]:
		var broken:float=loss if edge<0 else .0
		var place:=Vector3(edge*(wide*.5-.137),h+.326,-D*.5-broken*.5)
		box(g,place,Vector3(.276,.411,D-broken),"stone")
		box(g,place+Vector3.UP*.218,Vector3(.353,.051,D-broken+.081),"conduit")
	box(g,Vector3(0,h+.317,-D+.139),Vector3(wide,.404,.284),"stone")
	var x_at:float=wide*.5-2.765
	while x_at> -wide*.5+1.6:
		var place:=Vector3(x_at,h+.182,-2.851)
		prefab(g,p.VentHood,place)
		var tail:=Vector3(-1.859,h+.212,-1.147)+Vector3.RIGHT*x_at
		if x_at> -wide*.5+PW*1.253:
			prefab(g,p.FishingPole,tail,Vector3(.0,rng.randf_range(-.6,.67),rng.randf_range(-.26,.147)))
			poles.append(g.to_global(tail+Vector3.UP*2.824))
		x_at-=rng.randf_range(9.68,13.936)
	if wide>9.:
		var x:=wide*.5-1.228
		var end:float=-wide*.5+loss+.393
		while x>end:
			var anchor:=Vector3(x,h+.54,.154)
			rod(g,anchor,anchor+Vector3.UP*.788,.021,"iron",6)
			x-=1.739
			if x>end:
				rod(g,anchor+Vector3.UP*.783,anchor+Vector3(-1.739,.783,.0),.018,"conduit",6)
				rod(g,anchor+Vector3.UP*.221,anchor+Vector3(-1.739,.221,.0),.011,"iron",5)


func downpipe(g:Node3D,x:float,levels:int):
	for j in levels:
		var mesh:Mesh=p.Fall if j>0 else p.Outlet
		var place:=Vector3(x,j*PH,.0)
		prefab(g,mesh,place)
		bullet_mesh(g,mesh,place)
	var top:=Vector3(x,levels*PH,0)
	prefab(g,p.Header,top)
	bullet_mesh(g,p.Header,top)

func conditioner(g:Node3D,x:float,h:float,z:float,yaw:=.0):
	var origin:=Vector3(x,h,z)
	var tilt:=Vector3(.0,yaw,rng.randf_range(-.144,.063))
	max_range=52.
	prefab(g,p.Condenser,origin,tilt)
	bullet_mesh(g,p.Condenser,origin,tilt)
	max_range=.0

func piping(g:Node3D,layout:String,wide:float):
	var half:=wide*.5
	var xx:float=-half-.179
	var y:=2.68
	var z:=.283
	var current:=Vector3(xx,y,z)
	var colour:Material=mats.gas
	var pipe:=Vector3(xx,y,-D)
	rod(g,pipe,Vector3(xx,y,z-.19),.044,colour,9)
	bend(g,Vector3(xx,y,z-.189),current,Vector3(xx+.182,y,z),.044,colour,5,9)
	current.x+=.18
	var js:=layout.length()
	for i in js:
		var x:float=(i-js*.5+.5)*PW
		if layout[i]=="P":
			var apex:=Vector3(x-2.161,y,z)
			rod(g,current,apex,.043,colour,9)
			var p1:=apex+Vector3(.0,.838,.0)
			rod(g,apex,p1,.043,colour,9)
			rod(g,p1,p1+Vector3.RIGHT*4.302,.043,colour,9)
			current=apex+Vector3.RIGHT*4.302
			rod(g,current,p1+Vector3.RIGHT*4.302,.043,colour,9)
			for k in [apex,p1,current,p1+Vector3.RIGHT*4.302]:
				oval(g,k,Vector3.ONE*.064,colour,Vector3.ZERO,7)
		else:
			var f:float=x-.79
			if i>0 and layout[i-1]=="P":f=x+.671
			var support:=Vector3(f,y,z)
			rod(g,support-Vector3.RIGHT*.042,support+Vector3.RIGHT*.042,.053,"rust",9)
			box(g,support-Vector3.BACK*.154,Vector3(.044,.052,.274),"conduit")
			if i==0 or i%6==4:
				var pos:=Vector3(x-.984 if i==0 else f,y,.171)
				prefab(g,p.Stopcock,pos)
				bullet_mesh(g,p.Stopcock,pos)
	rod(g,current,Vector3(half+.074,y,z),.043,colour,9)
	bend(g,Vector3(half+.074,y,z),Vector3(half+.191,y,z),Vector3(half+.191,y,z-.179),.043,colour,5,8)
	rod(g,Vector3(half+.191,y,z-.179),Vector3(half+.191,y,-D),.043,colour,9)
	rod(g,Vector3(half+.191,y,-D),Vector3(half-.44,y,-D+.153),.043,colour,8)
	# Galvanized brackets at the ends. The rear leg returns to the service riser.
	rod(g,pipe,pipe+Vector3(.511,.0,.149),.043,colour,8)
	for s in [-1,1]:
		for i in 4:
			var a:=Vector3(s*(half+.18),y,-.829-i*2.464)
			box(g,a-Vector3.RIGHT*(.103*s),Vector3(.212,.064,.053),"iron")
			rod(g,a-Vector3.BACK*.032,a+Vector3.BACK*.032,.06,"conduit",8)

func creepers(g:Node3D,wide:float):
	max_range=43.
	var h:=3.206
	for j in roundi(wide/PW):
		if rng.randf()>.326:continue
		var x:float=-wide*.5+PW*j+.121
		for i in range(1,3):
			var anchor:=Vector3(x+.267*(i-1),h*i-.396,.32)
			var turn:=Vector3(-.119,rng.randf_range(-.33,.38),rng.randf_range(-.73,.54))
			var scale3:=Vector3(rng.randf_range(.357,.783),rng.randf_range(.47,1.173),rng.randf_range(.72,1.14))
			prefab(g,w.trees.samples["Climber"+str((j+i)%3)],anchor,turn,scale3)
	max_range=.0

func finish():
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(1,poles.size()):
		var point:Vector3=poles[i]
		var near:=45.
		var neighbor:=Vector3.ZERO
		for j in i:
			var d:float=poles[j].distance_to(point)
			if d<near:
				near=d
				neighbor=poles[j]
		if near<45. and near>5.:
			cable(self,point,neighbor,near*.106,.018,"black",18)
			cable(self,point-Vector3.UP*.357,neighbor-Vector3.UP*.426,near*.141,.012,"black",18)
	flush()
