extends "res://geo.gd"
## The river mirror sits below street level. Its view of the estate is limited
## to rooflines behind the quay and the blank backs of the river station.
const MASK:=32

func setup(world):
	name="Отражение на реке"
	mats=world.mats
	for object in world.river.find_children("*","GeometryInstance3D",true,false):
		if object.layers==1:
			object.layers|=MASK
	baking=true
	draw_layers=MASK
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cell_span=Vector3(100.,50.,100.)
	for g in world.housing.houses.values():
		var extent:Vector2=g.get_meta("extent")
		var d:=extent.x
		var h:=extent.y
		box(g,Vector3(.0,h*.5,-4.815),Vector3(d,h,9.63),"building")
		box(g,Vector3(.0,h+.075,-4.815),Vector3(d+.26,.25,9.91),"slate")
	flush()
