extends Node3D

const SHELL := "fff1cb"
const PAINT := "ff5027"
const METAL := "203353"
const GLASS := "135985"
const LIGHT := "54fff8"

var gear: Array[Node3D] = []
var jets: Array[MeshInstance3D] = []
var materials := {}


func _ready() -> void:
	# Keel, pressure hull, nose stripe and a recessed bubble canopy.
	loft([[ -3.3,0.05,0.08,-0.08],[-2.6,0.52,0.29,0],[-0.6,1,0.64,0],
			[1.3,0.91,0.59,0],[2.1,0.57,0.35,0.1]], SHELL)
	loft([[-3.36,0.05,0.06,-0.08],[-2.55,0.22,0.18,0.14],[-1,0.28,0.25,0.36],
			[1.75,0.3,0.3,0.29]], PAINT)
	oval(Vector3(0,0.42,0),Vector3(0.8,0.74,1.54),METAL)
	oval(Vector3(0,0.52,-0.04),Vector3(0.74,0.72,1.44),GLASS)
	oval(Vector3(0,0.53,0.56),Vector3(0.73,0.68,0.125),SHELL)
	oval(Vector3(0,-0.28,0.15),Vector3(0.86,0.49,1.49),METAL)
	for side in [-1,1]:
		for j in 8:
			var angle := TAU*j/8
			var vent := oval(Vector3(side*2.18+sin(angle)*0.49,0.18+cos(angle)*0.49,2.21),Vector3(0.054,0.106,0.24),SHELL)
			vent.rotation.z = -angle
		for j in 3:
			oval(Vector3(side*0.48,0.022+j*0.095,1.97-j*0.05),Vector3(0.16,0.022,0.084),METAL)
		var wing := loft([[-1.2,0.1,0.16,0,0.76],[0,1.37,0.2,0,1.97],
				[1.7,1.9,0.13,0.15,2.62],[2.4,0.44,0.06,0.27,4.14]], SHELL)
		wing.scale.x = side
		var fin := loft([[0.2,0.09,0.12,0.1,3.15],[1.4,0.38,0.34,0.32,4.05],
				[2.4,0.15,0.66,0.82,4.45],[2.65,0.06,0.07,1.54,4.6]],PAINT)
		fin.scale.x = side
		var stripe := loft([[0.37,0.08,0.04,0.19,2.99],[1.7,0.25,0.065,0.31,3.55],
				[2.32,0.11,0.046,0.35,4.02]],PAINT)
		stripe.scale.x = side
		for j in 3:
			oval(Vector3(side*(1.04+0.22*j),0.19,1.41),Vector3(0.071,0.045,0.37),METAL)
		oval(Vector3(side*0.54,0.12,1.89),Vector3(0.18,0.063,0.12),LIGHT)
		var x: float = side * 2.18
		oval(Vector3(x,0.18,0.57),Vector3(0.59,0.64,1.94),PAINT)
		for spec in [[-1.03,0.39,0.24,METAL],[-1.17,0.31,0.09,LIGHT],
				[-1.22,0.23,0.09,METAL],[0.04,0.65,0.2,SHELL],
				[1.54,0.58,0.4,METAL],[1.8,0.6,0.14,SHELL],
				[2.04,0.5,0.4,METAL],[2.27,0.4,0.08,LIGHT],[2.33,0.31,0.09,GLASS]]:
			barrel(Vector3(x,0.18,spec[0]),spec[1],spec[2],spec[3])
		jets.append(oval(Vector3(x,0.18,2.43),Vector3(0.26,0.26,0.32),LIGHT))
		for j in 4:
			oval(Vector3(x,0.79-j*0.025,0.4+j*0.21),Vector3(0.26,0.065,0.068),METAL)
		oval(Vector3(side*4.53,1.4,2.46),Vector3(0.1,0.18,0.22),LIGHT)
		for z in [-1.35,1.26]:
			var pivot := Node3D.new()
			add_child(pivot)
			pivot.position = Vector3(side*0.67,-0.15,z)
			gear.append(pivot)
			var strut := oval(Vector3(0,-0.47,0),Vector3(0.12,0.56,0.12),METAL)
			var foot := oval(Vector3(0,-0.97,0),Vector3(0.29,0.1,0.49),PAINT)
			strut.reparent(pivot,false)
			foot.reparent(pivot,false)


func retract(airborne: bool) -> void:
	for pivot in gear:
		pivot.create_tween().set_trans(Tween.TRANS_SINE).tween_property(
				pivot,"rotation:z",-signf(pivot.position.x)*1.47 if airborne else 0.0,0.55)


func loft(sections: Array, tint: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sections.size():
		var ring: Array = sections[i]
		for j in 16:
			var angle := TAU*j/16
			var offset: float = ring[4] if ring.size()>4 else 0.0
			st.add_vertex(Vector3(offset+cos(angle)*ring[1],ring[3]+sin(angle)*ring[2],ring[0]))
			if i > 0:
				var a := (i-1)*16+j
				var b := (i-1)*16+(j+1)%16
				for k in [a,a+16,b,b,a+16,b+16]:
					st.add_index(k)
	for j in range(1,15):
		var end := (sections.size()-1)*16
		for k in [0,j,j+1,end,end+j+1,end+j]:
			st.add_index(k)
	st.generate_normals()
	return piece(st.commit(),Vector3.ZERO,tint)


func oval(p: Vector3, radii: Vector3, tint: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1
	mesh.height = 2
	var node := piece(mesh,p,tint)
	node.scale = radii
	return node


func barrel(p: Vector3, radius: float, length: float, tint: String) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	piece(mesh,p,tint).rotation.x = PI/2


func piece(mesh: Mesh, p: Vector3, tint: String) -> MeshInstance3D:
	if not materials.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.metallic = 0.48 if tint in [METAL, GLASS] else 0.16
		if tint in [SHELL, PAINT, METAL]:
			preload("res://starfall/finishes.gd").coat(mat,"panel",0.7)
			mat.uv1_world_triplanar = false
		mat.clearcoat_enabled = tint in [PAINT, GLASS, SHELL]
		mat.clearcoat = 0.6
		mat.roughness = 0.13 if tint == GLASS else 0.33
		if tint == LIGHT:
			mat.emission_enabled = true
			mat.emission = Color(tint)
			mat.emission_energy_multiplier = 3
		materials[tint] = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = materials[tint]
	node.position = p
	add_child(node)
	return node
