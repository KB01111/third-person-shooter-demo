extends Node3D

const Kit := preload("res://starfall/equipment.gd")
const INK := "203353"
const CREAM := "fff1cb"
const LIGHT := "54fff8"


func block(at: Vector3, size: Vector3, tint: String, solid := false) -> void:
	Kit.fitting(self,at,size,tint)
	if solid:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		collision.shape = box
		body.add_child(collision)
		body.position = at
		add_child(body)


func build(theme: Array, style: int) -> void:
	block(Vector3(0,-0.2,0),Vector3(14,0.4,16),INK,true)
	block(Vector3(0,6,0),Vector3(14,0.3,16),INK,true)
	for side in [-1,1]:
		block(Vector3(side*7,3,0),Vector3(0.3,6,16),theme[5],true)
		block(Vector3(0,3,side*8),Vector3(14,6,0.3),theme[5],true)
		block(Vector3(side*2,0.015,0),Vector3(0.065,0.02,15.6),LIGHT)
		block(Vector3(side*1.45,1.65,7.77),Vector3(0.12,3.3,0.09),LIGHT)
		for z in [-5,0,5]:
			block(Vector3(side*6.65,3,z),Vector3(0.34,5.9,0.35),CREAM)
			block(Vector3(0,5.74,z),Vector3(10,0.08,0.22),LIGHT)
		for z in [-3,2]:
			var base := Vector3(side*5.6,0,z)
			block(base+Vector3.UP*0.56,Vector3(2,1.12,3.4),CREAM,true)
			for i in 3:
				var display := base+Vector3(0,1.12,i-1)
				match style:
					0:
						for j in 5:
							var leaf := Basis(Vector3.UP,j*TAU/5)
							var petal := Kit.fitting(self,display+leaf.z*0.25+Vector3.UP*0.46,Vector3(0.26,1,0.19),theme[2])
							petal.basis = leaf*Basis(Vector3.RIGHT,0.55)*petal.basis
					1:
						block(display+Vector3.UP*0.39,Vector3(1,0.78,0.84),theme[4])
						block(display+Vector3.UP*0.41,Vector3(1.02,0.16,0.86),INK)
					2:
						var globe := MeshInstance3D.new()
						globe.mesh = SphereMesh.new()
						globe.position = display+Vector3.UP*0.66
						preload("res://starfall/orbit.gd").paint(globe,i)
						add_child(globe)
	block(Vector3(0,1.62,7.8),Vector3(2.9,3.24,0.09),INK)
	block(Vector3(0,3.31,7.75),Vector3(3,0.12,0.12),LIGHT)
	block(Vector3(0,0.6,-4),Vector3(6,1.2,1.6),theme[4],true)
	block(Vector3(0,1.22,-4),Vector3(6.1,0.12,1.7),CREAM)
	block(Vector3(0,1.49,-4),Vector3(0.94,0.53,0.32),INK)
	block(Vector3(0,1.5,-3.82),Vector3(0.76,0.35,0.04),LIGHT)
	for i in 7:
		block(Vector3((i-3)*1.3,2.6,-7.74),Vector3(1,3.6,0.12),INK)
		block(Vector3((i-3)*1.3,3,-7.65),Vector3(0.16,1.2+sin(i),0.06),LIGHT)
	for side in [-1,1]:
		for i in 3:
			var at := Vector3(side*(1.08+i*0.62),1.45,-4)
			block(at,Vector3(0.52,0.35,0.52),INK)
			block(at+Vector3.UP*0.16,Vector3(0.54,0.064,0.54),theme[2])
			block(at+Vector3.BACK*0.27,Vector3(0.27,0.072,0.02),LIGHT)
		for j in 5:
			block(Vector3(side*6.77,1.55+j*0.52,0),Vector3(0.1,0.08,15.6),CREAM)
		block(Vector3(side*3.8,0.04,0),Vector3(0.22,0.05,15.6),theme[4])
	var clerk := preload("res://starfall/resident.gd").new()
	add_child(clerk)
	clerk.build(style,theme[4])
	clerk.set_process(false)
	clerk.position = Vector3(-0.68,0.36,-5.25)
	clerk.scale = Vector3.ONE*1.18
	block(Vector3(-0.68,0.18,-5.25),Vector3(1.3,0.36,1.1),INK,true)
	var signboard := Label3D.new()
	signboard.text = "O U T F I T T E R"
	signboard.font_size = 96
	signboard.pixel_size = 0.007
	signboard.position = Vector3(0,4.24,-7.5)
	signboard.modulate = Color(LIGHT)
	add_child(signboard)
	for z in [-4,3]:
		var light := OmniLight3D.new()
		light.position = Vector3(0,4,z)
		light.omni_range = 11
		light.light_energy = 3
		add_child(light)
