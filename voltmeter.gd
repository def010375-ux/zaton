extends RefCounted

# A hot amber glass segment represents three cartridges. A partial burst dims
# one segment before it goes out. Each glass keeps its own brief afterglow.
var lamps:Array[MeshInstance3D]=[]
var charge:=PackedFloat32Array()

func setup(gun:Node3D):
	for j in 9:
		var lamp:MeshInstance3D=gun.find_child("Lamp"+str(j),true,false)
		lamps.append(lamp)
		charge.append(1.)
		lamp.set_instance_shader_parameter("fuel",1.)

func update(rounds:int,dt:float):
	for j in lamps.size():
		var ideal:=clampf((rounds-3*j)/3.,.0,1.)
		var current:=charge[j]
		if is_equal_approx(current,ideal):continue
		var level:=lerpf(current,ideal,1.-exp(-dt*(13.72 if ideal<current else 22.87)))
		if absf(level-ideal)<.001:level=ideal
		charge[j]=level
		lamps[j].set_instance_shader_parameter("fuel",level)
