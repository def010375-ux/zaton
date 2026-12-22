extends "res://geo.gd"
# Solid bands of wall, lintels, voussoirs and inclined walkways. Surfaces are
# joined by material after the layout has been assembled.
var soups:={}
var keep_edges:=true

func face4(p:Vector3,q:Vector3,r:Vector3,t:Vector3,aim:Vector3,key):
	var n:Vector3=(q-p).cross(r-p)
	if n.length_squared()<.0000000001:return
	n=n.normalized()
	if not soups.has(key):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		soups[key]=tool
	var builder:SurfaceTool=soups[key]
	var reverse:=n.dot(aim)>.0
	if not reverse:n=-n
	for v in ([p,r,q,p,t,r] if reverse else [p,q,r,p,r,t]):
		builder.set_normal(n)
		builder.add_vertex(v)

# Extrude an arbitrary four-sided profile around its centroid.
func block(corners:Array,offset:Vector3,key):
	var back:=[]
	var centre:=Vector3.ZERO
	for v in corners:
		centre+=v*.25
		back.append(v+offset)
	face4(corners[0],corners[1],corners[2],corners[3],-offset,key)
	face4(back[0],back[1],back[2],back[3],offset,key)
	for i in 4:
		var j:=(i+1)%4
		var aim:Vector3=(corners[i]+corners[j])*.5-centre
		face4(corners[i],corners[j],back[j],back[i],aim,key)

func finish_blocks(base:Node3D):
	for key in soups:
		var st:SurfaceTool=soups[key]
		st.index()
		var mesh:=st.commit()
		var obj:=MeshInstance3D.new()
		obj.mesh=mesh
		obj.material_override=material(key)
		obj.cast_shadow=shadow
		obj.layers=draw_layers
		base.add_child(obj)
	soups.clear()
