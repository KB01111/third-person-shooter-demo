extends Node3D

# A paired ground pickup and aerial accelerator. Geometry is shared by all relays.
const NAVY := "19294b"
const IVORY := "fff1ce"
const RED := "ff4724"
const GOLD := "ffb526"
const ARC := "43ffff"
const ALTITUDE := 9.5
var rotor := Node3D.new()
var core := Node3D.new()
var cache: Dictionary


func build(shared: Dictionary) -> void:
	cache = shared
	add_child(core)
	add_child(rotor)
	rotor.position.y = ALTITUDE
	for spec in [[2.5,0.24,-0.06,NAVY],[2.2,0.16,0.12,IVORY],[1.96,0.12,0.22,RED],
			[1.78,0.12,0.29,NAVY],[1.46,0.04,0.37,ARC],[1.28,0.08,0.40,NAVY]]:
		cylinder(self,spec[0],spec[1],Vector3.UP*spec[2],spec[3],12)
	for i in 12:
		var radial := Basis(Vector3.UP, i*TAU/12)
		panel(self,radial*Vector3(0,0.23,2.13),Vector3(0.26,0.08,0.32),radial,GOLD)
	for side in [-1.0,1.0]:
		var foot := Vector3(side*5.9,0,0)
		for spec in [[1.14,1.6,0.18,NAVY],[1.02,0.22,1.04,ARC],[1,0.64,1.43,RED],
				[0.83,0.26,1.83,IVORY],[0.58,3.6,3.7,NAVY],[0.66,0.27,4.72,GOLD]]:
			cylinder(self,spec[0],spec[1],foot+Vector3.UP*spec[2],spec[3],10)
		for j in 4:
			var rib := Basis(Vector3.UP,j*PI/2)
			panel(self,foot+rib*Vector3(0,3.36,0.58),Vector3(0.12,2.48,0.07),rib,ARC)
		var brace := Basis(Vector3.BACK,-side*0.25)
		panel(self,foot+Vector3(0,4.25,0),Vector3(0.96,4.4,1.42),brace,IVORY)
		for sign_z in [-1,1]:
			panel(self,foot+Vector3(0,4.25,sign_z*0.72),Vector3(0.21,3.3,0.06),brace,RED)
	for spec in [[5.32,6.05,NAVY],[5.12,5.34,ARC],[6.07,6.18,GOLD]]:
		var torus := TorusMesh.new()
		torus.inner_radius = spec[0]
		torus.outer_radius = spec[1]
		piece(rotor,torus,Vector3.ZERO,Basis(Vector3.RIGHT,PI/2),spec[2],"rim"+spec[2])
	for i in 24:
		var radial := Basis(Vector3.BACK,i*TAU/24)
		panel(rotor,radial.y*5.75,Vector3(1.12,0.63,0.75),radial,RED if i%3 else IVORY)
		if i%4 == 0:
			panel(rotor,radial.y*6.29,Vector3(0.55,0.56,0.49),radial,GOLD)
			panel(rotor,radial.y*6.61,Vector3(0.28,0.14,0.32),radial,ARC)
		for side in [-1,1]:
			panel(rotor,radial.y*5.75+Vector3.BACK*0.39*side,Vector3(0.63,0.17,0.04),radial,ARC)
	for spec in [[0.42,0.9,0.0,ARC],[0.54,0.18,0.47,GOLD],[0.54,0.18,-0.47,GOLD],
			[0.38,0.13,0.61,NAVY],[0.38,0.13,-0.61,NAVY]]:
		cylinder(core,spec[0],spec[1],Vector3.UP*spec[2],spec[3],6)
	for i in 3:
		var radial := Basis(Vector3.UP,i*TAU/3)
		panel(core,radial.z*0.4,Vector3(0.14,0.86,0.12),radial,GOLD)


func animate(time: float) -> void:
	rotor.rotation.z = time*0.22
	core.rotation.y = time*2.2
	core.position.y = 1.6+0.2*sin(time*3.2)


func cylinder(parent: Node3D, radius: float, h: float, pos: Vector3, tint: String, sides: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = h
	piece(parent,mesh,pos,Basis.IDENTITY,tint,str([radius,h,tint,sides]))


func panel(parent: Node3D, pos: Vector3, size: Vector3, rot: Basis, tint: String) -> void:
	piece(parent,BoxMesh.new(),pos,rot.scaled_local(size),tint,"panel"+tint)


func piece(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, rot: Basis, tint: String, key: String) -> void:
	if not cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = 0.32
		mat.metallic = 0.42
		if tint == ARC:
			mat.emission_enabled = true
			mat.emission = Color(ARC)
			mat.emission_energy_multiplier = 2.4
		mesh.material = mat
		cache[key] = mesh
	var node := MeshInstance3D.new()
	node.mesh = cache[key]
	node.transform = Transform3D(rot,pos)
	parent.add_child(node)
