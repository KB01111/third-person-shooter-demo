extends "res://starfall/skiff.gd"

# Pip's two articulated induction coils double as the pulse emitters.
var coils: Array[MeshInstance3D] = []

func _ready() -> void:
	oval(Vector3.ZERO,Vector3(0.29,0.255,0.23),"ffb129")
	oval(Vector3(0,0.01,0.074),Vector3(0.26,0.21,0.194),METAL)
	for side in [-1,1]:
		oval(Vector3(0.086*side,0.03,0.247),Vector3(0.032,0.061,0.026),LIGHT)
		oval(Vector3(0.17*side,-0.067,0.202),Vector3(0.046,0.015,0.023),PAINT)
		oval(Vector3(0.389*side,0,0),Vector3(0.014,0.06,0.06),LIGHT)
		var coil := oval(Vector3(0.31*side,0,0),Vector3(0.07,0.142,0.14),SHELL)
		coils.append(coil)
		oval(Vector3(0.37*side,0,0),Vector3(0.025,0.09,0.09),PAINT)
	oval(Vector3(0,0.29,0),Vector3(0.014,0.105,0.014),METAL)
	oval(Vector3(0,0.4,0),Vector3.ONE*0.048,LIGHT)
	oval(Vector3(0,-0.245,0),Vector3(0.13,0.054,0.13),METAL)
	oval(Vector3(0,-0.284,0),Vector3(0.092,0.058,0.092),LIGHT)


func follow(pilot: Player, time: float) -> void:
	var axis := pilot.player_input.camera_base.global_basis
	position = pilot.position + axis.x*0.94 + axis.z*0.28 + Vector3.UP*(1.65+0.075*sin(time*4))
	look_at(pilot.player_input.camera_camera.global_position,Vector3.UP,true)
	rotation.z = 0.13*sin(time*3)
	for i in coils.size():
		coils[i].rotation.z = (1 if i else -1)*0.26*sin(time*4)
