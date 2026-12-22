extends StaticBody3D
## Optional reaction for an otherwise solid target. Cooldown covers a shotgun
## blast so all of its pellets get a surface and a single physical response.
signal struck(point:Vector3,normal:Vector3,direction:Vector3,gun:int)
var lockout:=.17
var last_time:=-60.
var contacts:=0

func strike(point:Vector3,normal:Vector3,direction:Vector3,gun:int,seconds:float):
	if seconds-last_time<lockout:return
	contacts+=1
	last_time=seconds
	struck.emit(point,normal,direction,gun)

func cylinder(center:Vector3,radius:float,length:float,orientation:=Vector3.ZERO):
	var collision:=CollisionShape3D.new()
	collision.position=center
	collision.rotation=orientation
	var barrel:=CylinderShape3D.new()
	barrel.radius=radius
	barrel.height=length
	collision.shape=barrel
	add_child(collision)
