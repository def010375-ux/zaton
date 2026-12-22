extends RefCounted

# Gauntlet pivots are in the wrist joints of deckhand.py. Keep both elbows
# under the shoulders when a hand moves back towards the chest.
const TARGET_R:=Vector3(.326,-.486,.103)
const TARGET_L:=Vector3(-.311,-.514,.088)
var cuff:Node3D
var from_wrist:Vector3
var elbow:Vector3
var hand:Node3D

func _init(glove:Node3D,pose:int):
	hand=glove
	cuff=glove.find_child("Gauntlet",true,false)
	var at:Vector3=[Vector3(.294,-.202,.304),Vector3(-.498,-.183,.154),Vector3(-.391,-.294,.171)][pose]
	from_wrist=(at-cuff.position).normalized()
	elbow=TARGET_R if pose==0 else TARGET_L

func point_elbow(slot:Node3D,influence:float):
	if influence<=.00001:
		cuff.quaternion=Quaternion.IDENTITY
		return
	var palm:Transform3D=slot.transform*hand.transform
	var wrist:Vector3=palm*cuff.position
	var goal:Vector3=palm.basis.transposed()*wrist.direction_to(elbow)
	var shift:=Quaternion(from_wrist,goal)
	cuff.quaternion=Quaternion.IDENTITY.slerp(shift,clampf(influence,.0,1.))
