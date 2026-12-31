extends Node3D

const Relay := preload("res://starfall/relay.gd")
const SIZE := 32
const RADIUS := 3
const CITY_RADIUS := 32.0
const THEMES := [
	["Lagoon", "228985", "9cd950", "edb577", "ff5860", "137b82", "4aeac5"],
	["Ember", "93415e", "ff9354", "f5ca80", "52e7ff", "663878", "ffbf38"],
	["Orchid", "30659a", "c894ed", "f8cdb2", "ffbc32", "454394", "59ffdb"],
]
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var theme: Array
var batches := {}
var horizon := MeshInstance3D.new()
var tiles := {}
var relays := {}
var collected := {}
var relay_meshes := {}
var pending: Array[Vector2i] = []
var center := Vector2i.MAX
var terrain_material: StandardMaterial3D
var meshes := {}
var tile: Node3D
var obstacles: StaticBody3D


func height(x: float, z: float) -> float:
	var point := Vector2(x,z)
	var city := city_offset(point)
	if city.length() < CITY_RADIUS:
		return lerpf(0, raw_height(x,z), smoothstep(26,CITY_RADIUS,city.length()))
	var center_point := relay_center(point)
	var distance := point.distance_to(center_point)
	if distance < 16:
		return lerpf(raw_height(center_point.x,center_point.y), raw_height(x,z), smoothstep(10,16,distance))
	return raw_height(x,z)


func relay_center(point: Vector2) -> Vector2:
	return (point-Vector2.ONE*SIZE).snapped(Vector2.ONE*SIZE*3)+Vector2.ONE*SIZE


func raw_height(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var n := noise.get_noise_2d(x, z)
	var elevation := smoothstep(13, 30, d) * (n * 12 + 2.0 * sin(n * 4)) + smoothstep(40, 96, d) * 15 * noise.get_noise_2d(x*0.36, z*0.36)
	# Keep deep valleys above the original character's fall-fade threshold.
	return maxf(-15, elevation)


func generate(world_seed: int) -> void:
	rng.seed = world_seed
	noise.seed = world_seed
	noise.frequency = [0.021, 0.028, 0.018][posmod(noise.seed, 3)]
	noise.fractal_octaves = 3
	theme = THEMES[posmod(world_seed, THEMES.size())]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.92
	var grain := FastNoiseLite.new()
	grain.frequency = 0.038
	grain.fractal_octaves = 5
	var texture := NoiseTexture2D.new()
	texture.noise = grain
	texture.seamless = true
	texture.color_ramp = Gradient.new()
	texture.color_ramp.colors = PackedColorArray([Color("c7b6b1"),Color.WHITE])
	mat.albedo_texture = texture
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.085
	var finishes := preload("res://starfall/finishes.gd")
	if not finishes.maps.has("stone"):
		finishes.build("stone")
	mat.detail_enabled = true
	mat.detail_albedo = finishes.maps["stone"][0]
	mat.uv2_triplanar = true
	mat.uv2_scale = Vector3.ONE*0.55
	mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	terrain_material = mat
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(horizon)
	stream(Vector3.ZERO)


func stream(focus: Vector3) -> void:
	var next := Vector2i(floori((focus.x+16)/SIZE), floori((focus.z+16)/SIZE))
	if next != center:
		center = next
		update_horizon()
		pending.clear()
		for key: Vector2i in tiles.keys():
			var offset := (key-center).abs()
			if maxi(offset.x,offset.y) > RADIUS:
				tiles[key].queue_free()
				tiles.erase(key)
				relays.erase(key)
		for z in range(-RADIUS, RADIUS+1):
			for x in range(-RADIUS, RADIUS+1):
				var key := center + Vector2i(x,z)
				if tiles.has(key):
					continue
				if maxi(absi(x),absi(z)) <= 1:
					build_tile(key)
				else:
					pending.append(key)
		pending.sort_custom(func(a,b): return a.distance_squared_to(center) > b.distance_squared_to(center))
	if not pending.is_empty():
		build_tile(pending.pop_back())


# Coarse terrain continues beyond the collision tiles, including during streaming.
func update_horizon() -> void:
	const STEP := 6
	const HALF := 42
	const WIDTH := HALF*2+1
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_color(Color(theme[1]).srgb_to_linear())
	for z in range(-HALF, HALF+1):
		for x in range(-HALF, HALF+1):
			var point := center*SIZE + Vector2i(x,z)*STEP
			var d := maxi(absi(x),absi(z))*STEP
			var y := raw_height(point.x,point.y)
			# Include a cell diagonal so triangles crossing the city edge stay low.
			if city_offset(Vector2(point)).length() <= CITY_RADIUS + STEP * sqrt(2.0):
				y = minf(y,0)
			y -= lerpf(9,1,smoothstep(68,108,d))
			surface.add_vertex(Vector3(point.x,y,point.y))
			if x < HALF and z < HALF and d > 54:
				var i := (z+HALF)*WIDTH+x+HALF
				var j := i+WIDTH
				for k in [i,i+1,j,j,i+1,j+1]:
					surface.add_index(k)
	surface.generate_normals()
	surface.set_material(terrain_material)
	horizon.mesh = surface.commit()


func build_tile(key: Vector2i) -> void:
	var origin := key*SIZE - Vector2i(16,16)
	rng.seed = hash([noise.seed, key])
	tile = Node3D.new()
	tiles[key] = tile
	add_child(tile)
	obstacles = StaticBody3D.new()
	obstacles.name = "Obstacles"
	tile.add_child(obstacles)
	# The shared edge of adjacent tiles uses identical world-space samples.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(origin.y, origin.y + SIZE + 1):
		for x in range(origin.x, origin.x + SIZE + 1):
			var y := height(x, z)
			var normal := Vector3(height(x-1,z)-height(x+1,z), 2, height(x,z-1)-height(x,z+1)).normalized()
			var patch := noise.get_noise_2d(x * 3 + 330, z * 3)
			var color := Color(theme[1]).lerp(Color(theme[2]), smoothstep(-0.45, 0.45, patch))
			color = color.lerp(Color(theme[3]), maxf(smoothstep(0.94, 0.73, normal.y), smoothstep(3.8, 1.2, absf(x + 2*sin(z*0.15)))))
			var plaza := city_offset(Vector2(x,z))
			var paving := Color("414561") if minf(absf(plaza.x),absf(plaza.y)) < 5 else Color("a599a1")
			color = color.lerp(paving, smoothstep(27,24,plaza.length()))
			surface.set_color(color.srgb_to_linear())
			surface.set_normal(normal)
			surface.add_vertex(Vector3(x,y,z))
			if x < origin.x+SIZE and z < origin.y+SIZE:
				var i := (z-origin.y) * (SIZE+1) + x-origin.x
				var j := i + SIZE + 1
				for k in [i, i+1, j, j, i+1, j+1]:
					surface.add_index(k)
	surface.set_material(terrain_material)
	var ground := MeshInstance3D.new()
	ground.mesh = surface.commit()
	tile.add_child(ground)
	ground.create_trimesh_collision()
	var has_relay := posmod(key.x,3) == 1 and posmod(key.y,3) == 1
	if has_relay:
		var relay := Relay.new()
		relay.position = Vector3(key.x*SIZE,height(key.x*SIZE,key.y*SIZE),key.y*SIZE)
		relay.rotation.y = PI/4
		tile.add_child(relay)
		relay.build(relay_meshes)
		relay.core.visible = not collected.has(key)
		relays[key] = relay
		for side in [-1,1]:
			solid(relay.position+relay.basis.x*5.9*side+Vector3.UP*3,1.05,6.5)
		solid(relay.position+Vector3.UP*0.15,2.1,0.4)
	build_district(key)
	for i in 168:
		var x := origin.x + rng.randf()*SIZE
		var z := origin.y + rng.randf()*SIZE
		var pos := Vector3(x,height(x,z),z)
		if city_offset(Vector2(x,z)).length() < 26:
			continue
		if has_relay and Vector2(x-key.x*SIZE,z-key.y*SIZE).length() < 10:
			continue
		if pos.length() < (13 if i < 16 else 2) or absf(x + 2*sin(z*0.15)) < 2.6:
			continue
		var size := rng.randf_range(0.6,1.55)
		if i < 16 and near_spawn(pos):
			continue
		if i < [8, 4, 11][posmod(noise.seed, 3)]:
			tree(pos, size)
		elif i < 16:
			rock(pos, size * (2.3 if size > 1.4 and pos.length() > 62 else 1.0))
		else:
			for j in 4:
				var rot := Basis(Vector3.UP, j*1.57+size) * Basis(Vector3.RIGHT, 0.55)
				var leaf := rot.y * size * 0.22
				part("blade", pos+leaf, Vector3(0.075,0.32,0.035)*size, theme[2], rot)
			if i % 5 == 0:
				part("bud",pos+Vector3.UP*0.32*size,Vector3(0.16,0.22,0.16)*size,theme[4])
	flush()


func near_spawn(pos: Vector3) -> bool:
	for i in 5:
		var spawn := Vector3(0,0,15+i*4).rotated(Vector3.UP, i*1.25)
		if Vector2(pos.x-spawn.x,pos.z-spawn.z).length() < 3:
			return true
	return false


func tree(p: Vector3, s: float) -> void:
	for j in 4:
		var root := Basis(Vector3.UP, j*PI/2+s)
		part("stem", p+root.x*0.38*s, Vector3(0.81,0.24,0.21)*s, "693855", root*Basis(Vector3.BACK,-0.35))
	var trunk := Vector3(0.42, 2.3, 0.22)*s
	part("stem",p+trunk*0.43,Vector3(0.38,1.45,0.38)*s,"693855",Basis(Vector3.BACK,-0.18))
	for branch in 3:
		var rot := Basis(Vector3.UP, branch*2.094+s)
		var tip := p+trunk+rot.x*0.84*s+Vector3.UP*branch*0.48*s
		part("stem",tip-rot.x*0.49*s-Vector3.UP*0.57*s,Vector3(0.18,0.88,0.18)*s,"a44f56",rot*Basis(Vector3.BACK,-0.7))
		for i in 6:
			var fan := Basis(Vector3.UP,i*PI/3+branch)*Basis(Vector3.BACK,0.28)
			part("leaf",tip+fan.x*0.63*s,Vector3(1.1,0.31,0.56)*s,theme[5] if branch == 0 else theme[1],fan)
		for petal in 5:
			var bloom := Basis(Vector3.UP,petal*TAU/5)*Basis(Vector3.BACK,0.38)
			part("leaf",tip+bloom.x*0.58*s+Vector3.UP*0.26*s,Vector3(0.7,0.17,0.34)*s,theme[4],bloom)
		part("cap",tip+Vector3.UP*0.28*s,Vector3(0.78,0.61,0.78)*s,theme[4])
		for j in 3:
			part("bud",tip+rot.z*(j-1)*0.28*s+Vector3.UP*0.82*s,Vector3(0.13,0.17,0.13)*s,theme[6])
	solid(p+trunk*0.45,0.36*s,2.8*s)


func rock(p: Vector3, s: float) -> void:
	var rot := Basis(Vector3.UP, s*4)*Basis(Vector3.RIGHT,0.16)
	for j in 3:
		part("stone",p+Vector3.UP*j*0.8*s,Vector3(1.5-j*0.22,0.72,1.35-j*0.18)*s,
				["543753","98515d",theme[3]][j],rot)
	for i in 3:
		var face := rot * Basis(Vector3.UP, i*0.52)
		part("spire",p+(face.z*1.04+Vector3.UP*0.74)*s,Vector3(0.23,0.85-i*0.16,0.23)*s,theme[6],face*Basis(Vector3.RIGHT,0.4))
	solid(p+Vector3.UP*0.7*s,s,2.4*s)


func solid(location: Vector3, radius: float, h: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = h
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = location
	obstacles.add_child(node)


# Cross sections form a raised midrib, a curled tip and a scalloped edge.
func frond(material: StandardMaterial3D) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var t := i / 10.0
		var width := pow(maxf(0,sin(PI*t)),0.66) * (0.83 if i%2 else 1.0)
		for j in 5:
			var v := j*0.5-1.0
			var arch := 0.65*sin(PI*t) - 1.8*t*t + (1-absf(v))*width*0.54
			var shade := lerpf(0.52,1.1,t) + (0.32 if j == 2 else 0.0)
			surface.set_color(Color(shade,shade,shade))
			surface.add_vertex(Vector3(2*t-1,arch,width*v))
			if i < 10 and j < 4:
				var a := i*5+j
				for k in [a,a+5,a+1,a+1,a+5,a+6]:
					surface.add_index(k)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	surface.set_material(material)
	surface.generate_normals()
	return surface.commit()


func part(kind: String, p: Vector3, size: Vector3, tint: String, rot := Basis.IDENTITY) -> void:
	var key := kind + tint
	if not meshes.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = 1
		mesh.height = 2
		mesh.radial_segments = 7 if kind in ["stone","blade"] else 12
		mesh.rings = 2 if kind in ["blade","stone"] else 5
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(tint)
		material.roughness = 0.75
		if kind == "stone":
			preload("res://starfall/finishes.gd").coat(material,"stone",0.28)
		mesh.material = material
		if kind in ["block", "lamp", "window"]:
			var box := BoxMesh.new()
			box.size = Vector3.ONE * 2
			material.roughness = 0.44 if kind == "block" else 0.19
			material.metallic = 0.22
			if kind == "lamp":
				material.emission_enabled = true
				material.emission = Color(tint)
				material.emission_energy_multiplier = 1.35
			if kind == "window":
				var pane := ShaderMaterial.new()
				pane.shader = preload("res://starfall/glazing.gdshader")
				box.material = pane
			else:
				if kind == "block":
					preload("res://starfall/finishes.gd").coat(material,"panel",0.26)
				box.material = material
			meshes[key] = box
		elif kind in ["tower","glass","neon","spire"]:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.08 if kind == "spire" else 1
			cylinder.bottom_radius = 1
			cylinder.height = 2
			cylinder.radial_segments = 24
			material.metallic = 0.36
			material.roughness = 0.27
			if kind == "neon":
				material.emission_enabled = true
				material.emission = Color(tint)
				material.emission_energy_multiplier = 2.5
			if kind == "tower":
				preload("res://starfall/finishes.gd").coat(material,"panel",0.22)
			cylinder.material = material
			meshes[key] = cylinder
		elif kind == "leaf":
			meshes[key] = frond(material)
		else:
			meshes[key] = mesh
	if not batches.has(key):
		batches[key] = [meshes[key], []]
	batches[key][1].append(Transform3D(rot.scaled_local(size),p))


func flush() -> void:
	for batch in batches.values():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = batch[0]
		multi.instance_count = batch[1].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i,batch[1][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		tile.add_child(node)
	batches.clear()


const CITY := Vector2(0,64)
const SPACING := 288.0


func city_offset(point: Vector2) -> Vector2:
	var relative := point - CITY
	return relative - relative.snapped(Vector2.ONE * SPACING)


# Each district owns its whole skyline so it streams in as a unit.
func build_district(key: Vector2i) -> void:
	var center_xz := Vector2(key) * SIZE
	if city_offset(center_xz).length() > 0.1:
		return
	var plaza := Vector3(center_xz.x,0,center_xz.y)
	var accent: String = theme[6]
	preload("res://starfall/district.gd").new().build(self, plaza, posmod(noise.seed, 3))
	var star := Node3D.new()
	star.name = "Beacon"
	star.position = plaza + Vector3.UP*2.5
	tile.add_child(star)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffcc38")
	gold.emission_enabled = true
	gold.emission = Color("ff9f05")
	gold.emission_energy_multiplier = 2
	var lens := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.46
	sphere.height = 0.92
	lens.mesh = sphere
	lens.material_override = gold
	star.add_child(lens)
	for j in 2:
		var halo := MeshInstance3D.new()
		var orbit := TorusMesh.new()
		orbit.inner_radius = 1.31
		orbit.outer_radius = 1.35
		halo.mesh = orbit
		halo.material_override = gold
		halo.rotation.x = 0.45 if j else -0.45
		star.add_child(halo)
	for i in 6:
		var point := MeshInstance3D.new()
		var crystal := CylinderMesh.new()
		crystal.radial_segments = 4
		crystal.top_radius = 0
		crystal.bottom_radius = 0.43
		crystal.height = 1.22
		point.mesh = crystal
		point.material_override = gold
		point.rotation.z = i*TAU/6
		point.position = point.basis.y*0.55
		star.add_child(point)
	for side in [-1,1]:
		for i in 24:
			var theta := TAU*i/24
			var edge := Vector3(sin(theta)*3.25,0.05,side*10+cos(theta)*3.25)
			part("neon",plaza+edge,Vector3(0.35,0.04,0.085),"ffce48",Basis(Vector3.UP,theta))
	for y in [0.04,0.14,0.24]:
		part("neon" if y == 0.14 else "tower",plaza+Vector3.UP*y,Vector3(2.4-y,0.06,2.4-y),accent if y == 0.14 else "263654")
	solid(plaza,2.4,0.5)
