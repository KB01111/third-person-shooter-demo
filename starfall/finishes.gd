extends RefCounted

# Shared seamless colour and relief maps. World projection keeps texel density
# constant across differently scaled masonry, walkways and interior panels.
static var maps := {}


static func coat(mat: StandardMaterial3D, kind: String, scale: float) -> void:
	if not maps.has(kind):
		build(kind)
	mat.albedo_texture = maps[kind][0]
	mat.normal_enabled = true
	mat.normal_texture = maps[kind][1]
	mat.normal_scale = 0.48
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func build(kind: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 740
	var color := Image.create(256,256,false,Image.FORMAT_RGB8)
	var height := Image.create(256,256,false,Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var grain := rng.randf_range(-0.029,0.029)
			var value := 0.88+grain
			var relief := 0.5+grain
			if kind == "panel":
				var u := x%128
				var v := y%64
				var seam := mini(mini(u,127-u),mini(v,63-v))
				var bolt := Vector2(mini(u,127-u),mini(v,63-v)).distance_to(Vector2(7,7))
				if seam < 1 or bolt < 2.2:
					value = 0.52
					relief = 0.16
				elif seam < 3 or bolt < 3:
					value = 1.0
					relief = 0.68
				else:
					value += 0.035*sin(y*0.12)
			else:
				var vein := sin(x*TAU/128+sin(y*TAU/64)*2+sin((x+y)*TAU/32))
				value += 0.015*vein+grain
				relief += 0.1*vein
			color.set_pixel(x,y,Color(value,value,value))
			height.set_pixel(x,y,Color(relief,relief,relief))
	height.bump_map_to_normal_map(2.0)
	color.generate_mipmaps()
	height.generate_mipmaps()
	maps[kind] = [ImageTexture.create_from_image(color),ImageTexture.create_from_image(height)]
