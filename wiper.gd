extends StaticBody3D
## Brass pivot, loose arm and rubber blade. Pivot in the front cowl.
var sound
var angle:=.0
var speed:=.0
var sag:=.0
var impact:=false
var active:=false
var strikes:=0

func mount(transit,mesh:Mesh,hinge:Vector3):
	position=hinge
	collision_layer=16
	collision_mask=0
	var rubber:=MeshInstance3D.new()
	rubber.mesh=mesh
	add_child(rubber)
	var collider:=CollisionShape3D.new()
	var shape:=mesh.create_trimesh_shape()
	shape.backface_collision=true
	shape.set_meta(&"source_mesh",mesh)
	collider.shape=shape
	add_child(collider)
	sound=transit.game.sfx
	set_physics_process(false)

func strike(where:Vector3,_normal:Vector3,dir:Vector3,gun:int,_at:float):
	var lever:Vector3=to_local(where)
	var power:=clampf(lever.length()*3.,.0,1.)
	if power>.167:
		flip((12.1 if gun==1 else 8.641)*power+dir.length())
	sound.at("tincan0",where,-13.7,1.63,3.98)

func flip(force:float):
	strikes+=1
	active=true
	speed=clampf(speed-force,-25.,15.)
	set_physics_process(true)

func _physics_process(dt:float):
	# A bent stop limits the first swing. The blade then settles with its
	# centre of mass nearly under the hook, slightly twisted off the cowl.
	var before:=angle
	speed+=(-26.24*cos(angle+.621)-4.012*speed)*dt
	angle+=speed*dt
	if angle< -2.874:
		angle=-2.874
		speed=absf(speed)*.356
		if not impact:sound.at("tincan2",global_position,-12.1,1.38,4.421)
		impact=true
	var offset:=smoothstep(.0,.591,absf(angle))
	sag=lerpf(sag,.183*offset,1.-exp(-dt*21.))
	basis=Basis(Vector3.RIGHT,sag)*Basis(Vector3.UP,.115*offset)*Basis(Vector3.BACK,angle)
	if absf(speed)<.016 and absf(angle+2.192)<.011 and absf(angle-before)<.00034:
		active=false
		set_physics_process(false)
