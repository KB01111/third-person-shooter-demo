extends RefCounted

# Keep the imported rigs and weapon sockets intact. Each fitting inherits
# animation (including cannon recoil) from its existing mount.
const INK := "203353"
const SHELL := "fff1cb"
const SIGNAL := "ff5027"
const ARC := "54fff8"
static var meshes := {}


static func fitting(parent: Node3D, at: Vector3, size: Vector3, paint: String) -> MeshInstance3D:
	if not meshes.has(paint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(paint)
		mat.metallic = 0.42
		mat.roughness = 0.28
		mat.emission_enabled = paint in [ARC, SIGNAL]
		mat.emission = Color(paint)
		mat.emission_energy_multiplier = 1.8
		var box := BoxMesh.new()
		if not mat.emission_enabled:
			preload("res://starfall/finishes.gd").coat(mat,"panel",0.27)
		box.material = mat
		meshes[paint] = box
	var piece := MeshInstance3D.new()
	piece.mesh = meshes[paint]
	piece.position = at
	piece.scale = size
	parent.add_child(piece)
	return piece


static func pilot(actor: Node3D) -> void:
	var rig: Skeleton3D = actor.get_node("PlayerModel/Robot_Skeleton/Skeleton3D")
	var pack := BoneAttachment3D.new()
	rig.add_child(pack)
	pack.bone_name = "chest"
	fitting(pack,Vector3(0,0.025,-0.22),Vector3(0.35,0.34,0.15),INK)
	for side in [-1,1]:
		fitting(pack,Vector3(side*0.156,0.03,-0.253),Vector3(0.072,0.39,0.12),SHELL)
		fitting(pack,Vector3(side*0.156,-0.16,-0.253),Vector3(0.066,0.054,0.115),ARC)
	for j in 3:
		fitting(pack,Vector3(0,0.1-j*0.075,-0.299),Vector3(0.15-j*0.03,0.033,0.015),ARC)
	var gun := rig.get_node("GunBone")
	fitting(gun,Vector3(0,0.201,0.106),Vector3(0.078,0.07,0.144),INK)
	fitting(gun,Vector3(0,0.205,0.031),Vector3(0.054,0.042,0.009),ARC)
	for side in [-1,1]:
		fitting(gun,Vector3(side*0.046,0.136,0.31),Vector3(0.012,0.018,0.16),ARC)


static func sentry(actor: Node3D, boss: bool) -> void:
	var cannon := actor.get_node("RedRobotModel/Armature/Skeleton3D/RayFrom")
	for j in 8:
		var radial := Basis(Vector3.UP,j*TAU/8)
		var shell := fitting(cannon,radial.z*0.42+Vector3.UP*0.79,Vector3(0.28,0.39,0.1),INK)
		shell.basis = radial*shell.basis
		var light := fitting(cannon,radial.z*0.42+Vector3.UP,Vector3(0.22,0.06,0.095),ARC if boss else SIGNAL)
		light.basis = radial*light.basis
	if boss:
		for j in 8:
			var radial := Basis(Vector3.UP,j*TAU/8)
			var prong := fitting(actor,radial.z*0.7+Vector3.UP*3.43,Vector3(0.13,0.46 if j%2 else 0.72,0.13),"ffb129")
			prong.basis = radial*Basis(Vector3.RIGHT,0.32)*prong.basis
