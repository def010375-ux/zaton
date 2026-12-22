extends RefCounted

const RUNS:=[
	["shingle",0.,.053,10.,0.,false],
	["coach",7.53,.751,-2.,0.,false],
	["meshboot",18.,.762,-15.,0.,false],
	["splash",19.28,.749,-15.7,0.,false],
	["riser",24.416,1.08,-39.,-PI*.5,false],
	["riser",25.137,1.319,-39.,-PI*.5,true],
	["straw",23.427,7.889,-75.384,0.,true],
	["jetty",30.075,7.752,-134.31,0.,false],
	["meshboot",18.,.762,-15.,0.,true]]
var earlier:={}
var bad:=[]
var left:=0
var right:=0
var hits:=0
var clock:=0
var pause_at:=0
var sections:=[]
var levels:={}
var scraped:=0
var origin:=Vector3.ZERO
var floor_tally:={}
var buses:={}

func read_counts(t,section:int,frame:int):
	var p=t.p
	var b=p.boots
	if hits==b.count:return
	if hits+1!=b.count:bad.append("double hit")
	hits=b.count
	var landing:Vector3=b.point-p.global_position
	var x:float=landing.dot(p.global_basis.x)
	if p.gait.side<.0:left+=1
	else:right+=1
	if x*p.gait.side<.081:bad.append("same footprint")
	if not is_instance_valid(b.voice):
		bad.append("lost voice")
		return
	var room:String=b.voice.bus
	buses[room]=1+buses.get(room,0)
	var local:float=(b.voice.global_position-p.global_position).dot(p.global_basis.x)
	if local*p.gait.side<.23:bad.append("location")
	if earlier.get(b.surface,"")==b.shoe:bad.append("repeat")
	earlier[b.surface]=b.shoe
	floor_tally[b.surface]=1+floor_tally.get(b.surface,0)
	if b.surface==RUNS[section][0]:sections[section]+=1
	if b.leather!="":scraped+=1
	if frame>31:
		var tag:String=b.surface+("run" if p.sprint else "walk")
		if not levels.has(tag):levels[tag]=[]
		levels[tag].append(b.noise)
	if t.trace_preset.contains("log"):
		print("PLANTED ",t.frame," ",section," ",b.point," ",b.shoe," ",room," ",b.leather," dB ",b.noise)

func avg(label:String)->float:
	var sum:=.0
	for k in levels.get(label,[]):sum+=k
	return sum/maxi(1,levels.get(label,[]).size())

func finish(t):
	var b=t.p.boots
	var gain:=avg("meshbootrun")-avg("meshbootwalk")
	print("BOOT sections ",sections," surfaces ",floor_tally," rooms ",buses," shift ",gain," L ",left," R ",right," cloth ",scraped," water ",b.soles," issues ",bad.slice(0,5))
	if hits<37 or left==0 or abs(left-right)>1 or clock!=14:bad.append("contacts")
	if gain<2.58 or gain>4.4:bad.append("gain")
	if b.soles<6 or b.rustle!=scraped or scraped<12:bad.append("water or cloth")
	for i in sections.size():
		if sections[i]<(2 if i==6 else 3):bad.append("section "+str(i))
	if buses.size()!=3:bad.append("missing room")
	t.done(bad.is_empty(),"steps, stereo, wet contacts and room changes "+str(bad.slice(0,6)))


func tick(t):
	var p=t.p
	var b=p.boots
	if t.game.mode==t.game.PAUSE:
		clock+=1
		if b.count!=pause_at or b.point!=origin:bad.append("paused")
		if clock==14:t.tap(KEY_ESCAPE)
		return
	var n:int=t.frame-clock
	if n==1:
		seed(27894)
		sections.resize(RUNS.size())
		sections.fill(0)
		t.game.objective_t=0.
		for i in 5:t.game.world.gallery.illuminate(i,true)
		var unique:={}
		for key in ["strapboot","riser","shingle","meshboot","gritboot"]:
			for j in 4:
				var clip:AudioStreamWAV=t.game.sfx.sounds[key+str(j)]
				var content:=hash(clip.data)
				if unique.has(content) or clip.get_length()<.35 or clip.stereo:bad.append("foley")
				unique[content]=key+str(j)
	var run:=floori((n-1)/127.)
	var frame:=(n-1)%127+1
	if run>=RUNS.size():
		finish(t)
		return
	var a:Array=RUNS[run]
	read_counts(t,run,frame)
	if frame==1:
		p.position=Vector3(a[1],a[2],a[3])
		p.velocity=Vector3.ZERO
		p.rotation.y=a[4]
		p.pitch=-.354
		if run==6:
			t.game.set_stage(t.game.COURT)
			t.game.wave=4
	elif frame==15:
		t.key(KEY_W,true)
		t.key(KEY_SHIFT,a[5])
	elif frame==103:
		t.key(KEY_W,false)
		t.key(KEY_SHIFT,false)
	if run==4 and frame==78:
		pause_at=b.count
		origin=b.point
		t.tap(KEY_ESCAPE)
	if frame==55:t.picture("pace"+str(run))
