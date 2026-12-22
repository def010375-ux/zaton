extends Node3D
## A small bird folded from a second piece of ruled stock.
var parts:=[]
var wings:=[]
var surface:SurfaceTool
var stock:StandardMaterial3D

func make():
	stock=StandardMaterial3D.new()
	stock.cull_mode=BaseMaterial3D.CULL_DISABLED
	stock.vertex_color_use_as_albedo=true
	stock.roughness=.819
	stock.emission_enabled=true
	stock.emission=Color("f3deaf")
	stock.emission_energy_multiplier=.182
	var ivory:=Color(.903,.786,.539)
	var beige:=Color(.746,.561,.376)
	var red:=Color(.63,.056,.025)
	var dark:=Color(.347,.254,.177)
	var grey:=Color(.487,.429,.38)
	sheet()
	var tip:=Vector3(-.698,1.176,.0)
	var base:=Vector3(-.246,.258,.0)
	var upper:=Vector3(-.541,1.156,.0)
	var tail:=Vector3(1.11,1.038,.0)
	for s in [-1,1]:
		var d:=Vector3(.0,.0,s)
		var lower_l:=Vector3(-.353,.016,.0)+d*.069
		var lower_r:=Vector3(.341,.019,.0)+d*.071
		var neck:=Vector3(-.137,.323,.0)+d*.104
		var bend:=tip+Vector3(.093,-.061,.0)+d*.036
		facet(lower_l,bend,tip,beige)
		facet(lower_l,neck,bend,ivory)
		facet(upper,neck,bend,.714*ivory)
		facet(tip,bend,Vector3(-1.064,.886,.0),ivory)
		facet(Vector3(-.973,.958,.0),bend,Vector3(-1.064,.886,.0),red)
		facet(upper,tip,bend,red)
		var ridge:=Vector3(.164,.341,.0)+d*.109
		facet(lower_r,tail,ridge,ivory)
		facet(lower_r,Vector3(.816,.741,.0)+d*.014,ridge,beige)
		facet(ridge,tail,Vector3(.098,.409,.0),grey)
		facet(lower_l,lower_r,Vector3(.0,.315,.0)+d*.175,dark)
		facet(lower_l,base,Vector3(.0,.517,.0),ivory)
		facet(lower_l,neck,Vector3(.0,.243,.0)+d*.24,.687*ivory)
		facet(lower_r,ridge,Vector3(.0,.247,.0)+d*.24,.877*ivory)
		facet(ridge,neck,Vector3(.0,.565,.0),beige)
		facet(lower_l,Vector3(.0,.243,.0)+d*.24,Vector3(.0,.001,.0)+d*.154,grey)
		facet(lower_r,Vector3(.0,.243,.0)+d*.24,Vector3(.0,.001,.0)+d*.154,beige)
	finish_panel()
	for s in [-1,1]:
		var d:=Vector3(.0,.0,s)
		sheet()
		var l:=Vector3(-.33,.012,.0)
		var r:=Vector3(.344,.009,.0)
		var valley:=Vector3(.0,-.093,.0)+d*.258
		var corner:=Vector3(.124,.368,.0)+d*.926
		var edge:=Vector3(-.069,.214,.0)+d*.421
		var ridge:=Vector3(.14,.213,.0)+d*.521
		facet(l,valley,r,beige)
		facet(l,edge,valley,ivory)
		facet(r,valley,ridge,beige)
		facet(edge,valley,corner,.827*ivory)
		facet(ridge,corner,valley,ivory)
		facet(l,edge,corner,.971*ivory)
		facet(r,ridge,corner,.659*ivory)
		facet(corner.lerp(edge,.31)+d*.008,corner.lerp(valley,.209)+d*.008,corner,red)
		var wing:=finish_panel()
		wing.position=Vector3(.0,.287,s*.132)
		wings.append(wing)
	rotation.y=-.192
	scale=Vector3.ONE*.083
func sheet():
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
func facet(a:Vector3,b:Vector3,c:Vector3,colour:Color):
	var normal:=(c-a).cross(b-a).normalized()
	surface.set_normal(normal)
	surface.set_color(colour)
	for q in [a,b,c]:surface.add_vertex(q)
func finish_panel()->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=surface.commit()
	piece.material_override=stock
	piece.layers=1|64
	add_child(piece)
	parts.append(piece)
	return piece
func breathe(time:float):
	var gust:=.018*sin(time*2.822)+.117*pow(.5+.5*cos(time*1.393+.211),7.)
	wings[0].rotation.x=.177+gust+.015*sin(time*9.231)
	wings[1].rotation.x=-.113-gust+.011*cos(time*8.331)
