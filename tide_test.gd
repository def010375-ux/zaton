extends RefCounted

var pistol:=Vector3(.0,.08,10.)
var grate:=Vector3(18.,.743,-14.481)
var rails:=0
var spikes:=0
var covered:=0
var wood:=0
var spaces:=0
var welded:=0
var sample:={}
var shots:=[]
var sounds:=[]
var selected:=[]
var parked:=0
var snapshot:=[]
var lower:=0
var upper:=0
var previous:=0
var marks:=0
var good:=true

func find(t,at:Vector3)->String:
	var result:Dictionary=t.p.trace(at+Vector3.UP*.43,Vector3.DOWN)
	if not result:return "empty"
	if result.collider==t.game.world.water.shallows:return "pool"
	var medium=t.game.impacts.face
	medium.pick(result,Vector3.DOWN)
	var key:String=medium.last
	sample[key]=sample.get(key,0)+1
	return key

func inspect(t):
	for j in 47:
		var z:=.682*(float(j)-23.)
		if find(t,Vector3(.0,.076,z)) in ["oak","rot"]:wood+=1
		for s in [-1,1]:
			if find(t,Vector3(.775*float(s),.076,z+.226))=="railtop":rails+=1
			var bolt:=find(t,Vector3(.904*float(s),.076,z))
			if bolt in ["railshoe","oxidised","edgeiron","trackbolt"]:spikes+=1
			elif bolt in ["gravel","pebble","ballast","wood"]:covered+=1
	for j in 21:
		for k in 31:
			var z:float=-13.297-j*1.38-.0811*4.5
			var x:float=18.+(k-15)*.05
			if find(t,Vector3(x,.767,z))=="pool":spaces+=1
			if find(t,Vector3(x+.025,.767,z))=="steel":welded+=1
			if find(t,Vector3(x,.767,z+.04055))=="steel":welded+=1
	print("IRON ",[rails,spikes,wood,spaces,welded]," selections ",sample)
	good=rails==94 and spaces==651 and welded==1302 and wood==47 and spikes>=86 and spikes+covered==94
	good=good and find(t,Vector3(20.037,.753,-39.))=="steel" and find(t,Vector3(18.,.743,-10.433))=="steel"

func cue(k:String):
	if k in ["jet0","jet1","ding","splinter","pock"]:sounds.append(k)

func tick(t):
	var game=t.game
	var p=t.p
	var body=game.world.water.shallows
	var ring=game.spoor.crowns
	if t.frame==1:
		game.objective_t=.0
		game.sfx.event.connect(cue)
		if t.trace_preset!="dark" and not p.torch.visible:t.tap(KEY_F)
		seed(618284983)
		if t.trace_preset=="clear":
			p.arms.visible=false
			game.hud.visible=false
		shots=[
			[pistol,Vector3(.0,.076,7.841),0,"water"],
			[pistol,Vector3(.775,.231,7.841),0,"rail"],
			[pistol,Vector3(.0,.104,7.502),0,"tie"],
			[grate,Vector3(18.849,.803,-16.283),0,"grate"],
			[grate,Vector3(16.978,.767,-16.373),0,"drop"],
			[grate,Vector3(19.25,.767,-16.347),1,"cloud"],
			[grate,Vector3(16.67,.767,-16.816),2,"three"]]
	if t.frame==3:inspect(t)
	var f:int=t.frame-1-parked
	var slot:=floori(f/96.)
	var phase:=f%96
	if game.mode==game.PAUSE:
		if snapshot!=[ring.pending.front().t,body.point,ring.total,game.elapsed]:good=false
		parked+=1
		if parked==12:t.tap(KEY_ESCAPE)
		return
	if slot>=shots.size():
		if phase<8:return
		print("TIDE ",[body.reports,body.jets,body.contacts,body.impacts,ring.peak,ring.total,p.total_shots,parked]," keys ",selected," events ",sounds)
		good=good and body.reports==6 and body.jets==10 and body.contacts==16 and body.impacts==[1,9]
		good=good and ring.total==10 and p.total_shots==9 and parked==12 and not ring.active
		good=good and selected==["pool","railtop","oak","steel","pool","pool","pool"]
		good=good and sounds==["jet1","ding","splinter","ding","jet0","jet1","jet0","jet1","jet0"]
		t.done(good,"rails, sleeper, rivets, open lattice, station and gallery water")
		return
	var row:Array=shots[slot]
	var label:String=row[3]
	if phase==0:
		p.position=row[0]
		p.velocity=Vector3.ZERO
		t.tap(KEY_1+row[2])
		lower=body.reports
		upper=body.jets
		previous=ring.total
		marks=game.marks.size()
	if phase>3 and phase<=29:t.face(row[1])
	if phase==29:t.mouse(true)
	if phase==30:t.mouse(false)
	if phase==46:
		var face=game.impacts.face
		var real:String=face.last if lower==body.reports else "pool"
		selected.append(real)
		print("TRIGGER ",label," key ",real," body ",face.object," gun ",p.weapon," shots ",p.total_shots," marks ",game.marks.size()-marks," reports ",body.reports-lower," jets ",body.jets-upper," sounds ",sounds)
		if body.reports!=lower:
			if ring.total-previous!=body.jets-upper or game.marks.size()!=marks:good=false
		elif game.marks.size()!=marks+1 or game.impacts.most_recent.size.y>.024:good=false
	if phase in [27,31,34,38,42,45,51,59]:t.picture(label+str(phase-29))
	if slot==0 and phase==37 and parked==0 and ring.active:
		snapshot=[ring.pending.front().t,body.point,ring.total,game.elapsed]
		t.tap(KEY_ESCAPE)
