extends Node3D

var planets: Array[MeshInstance3D] = []
var seeds: Array[int] = []


static func planet_name(id: int) -> String:
	return ["Vela","Nix","Orra","Mira","Cyra","Juno","Pavo","Kora"][posmod(hash(id),8)] + "-" + str(posmod(id,1000))


static func paint(body: MeshInstance3D, id: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://starfall/planet.gdshader")
	var colors: Array = preload("res://starfall/landscape.gd").THEMES[posmod(id,3)]
	mat.set_shader_parameter("sea",Color(colors[5]).darkened(0.28))
	mat.set_shader_parameter("land",Color(colors[2]))
	mat.set_shader_parameter("seed_offset",float(posmod(id,809))*0.31)
	body.material_override = mat


func build(first: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = first
	for i in 3:
		var body := MeshInstance3D.new()
		body.mesh = SphereMesh.new()
		body.scale = Vector3.ONE*rng.randf_range(37,56)
		body.position = Vector3(0,0,-rng.randf_range(115,155)).rotated(Vector3.UP, (1-i)*0.71)
		paint(body,first+i)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
		planets.append(body)
		seeds.append(first+i)
	var stars := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radial_segments = 5
	dot.rings = 2
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(3,3,4)
	dot.material = glow
	batch.mesh = dot
	batch.instance_count = 3600
	for i in batch.instance_count:
		var p := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()*680
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*rng.randf_range(0.4,2.2)),p))
	stars.multimesh = batch
	add_child(stars)
