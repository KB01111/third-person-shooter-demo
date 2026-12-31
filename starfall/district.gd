extends RefCounted

const Resident := preload("res://starfall/resident.gd")
const INK := "243552"
const TRIM := "fff0d1"
const WARM := "ffcb78"
const PALETTES := [
	["f8e5b6", "e26949", "379ca0"],
	["d87a4c", "f9bf65", "88405b"],
	["c3bbff", "794ba2", "f2d9dc"],
]

var world
var biome: int
var accent: String
var plaza: Vector3


func build(landscape, origin: Vector3, style: int) -> void:
	world = landscape
	plaza = origin
	biome = style
	accent = world.theme[6]
	world.part("tower", plaza - Vector3.UP*0.14, Vector3(25,0.15,25), INK)
	for i in 4:
		var frame := Basis(Vector3.UP, i*PI/2)
		avenue(frame, i)
		for x in [8,16]:
			for z in [8,16]:
				if x == 8 and z == 8:
					market(plaza+frame*Vector3(x,0,z), frame)
					continue
				var stories: int = world.rng.randi_range(2,4) if x == 8 else world.rng.randi_range(5,8)
				if x == 16 and z == 16:
					stories = 9 + i%2
				building(plaza+frame*Vector3(x,0,z), stories, frame, x == 16 and z == 16)


# Local positive Z points along each of the four approaches to the beacon.
func avenue(frame: Basis, index: int) -> void:
	for side in [-1,1]:
		for n in 3:
			var bed := plaza + frame*Vector3(side*(6+n*3),0,21.3-n*0.45)
			world.part("tower",bed,Vector3(1.26,0.34,1.26),TRIM)
			world.part("tower",bed+Vector3.UP*0.35,Vector3(1.17,0.06,1.17),INK)
			world.tree(bed+Vector3.UP*0.4,0.78+n*0.13)
			world.solid(bed,1.26,0.8)
		for j in 10:
			var center := plaza + frame*Vector3(side*3.96,0.03,4+j*2)
			world.part("block",center,Vector3(1.14,0.025,0.977),"8294a6",frame)
			world.part("lamp",center-frame.x*side*1.06,Vector3(0.046,0.03,0.84),accent,frame)
		for j in 3:
			var base := plaza + frame*Vector3(side*4.7,0,5+j*7)
			world.solid(base+Vector3.UP*1.6,0.19,3.2)
			world.part("tower",base+Vector3.UP*1.6,Vector3(0.085,1.6,0.085),INK)
			world.part("block",base+frame*Vector3(-side*0.38,3.18,0),Vector3(0.52,0.09,0.15),TRIM,frame)
			world.part("lamp",base+frame*Vector3(-side*0.55,3.08,0),Vector3(0.31,0.045,0.12),WARM,frame)
			if j == 1:
				world.part("block",base+frame*Vector3(0,2.27,0.42),Vector3(0.042,0.72,0.38),PALETTES[biome][1],frame)
				for k in index+1:
					world.part("lamp",base+frame*Vector3(0,2.65-k*0.25,0.42),Vector3(0.05,0.052,0.24),TRIM,frame)
		for j in 2:
			var resident := Resident.new()
			world.tile.add_child(resident)
			resident.setup(plaza, frame, side, 6.5+j*7.5+index*0.6, (index+j+side+2)%3, PALETTES[biome][j])
	for j in 7:
		world.part("block",plaza+frame*Vector3((j-3)*0.74,0.023,4),Vector3(0.22,0.008,0.51),TRIM,frame)
	for j in 6:
		world.part("block",plaza+frame*Vector3(0,0.023,6+j*3),Vector3(0.063,0.009,0.73),WARM,frame)


# A scalloped canopy over an open counter. The counters are solid, while
# the surrounding sidewalk stays free for residents and the pilot.
func market(base: Vector3, frame: Basis) -> void:
	marker(base, "Market")
	var fabric: String = PALETTES[biome][1]
	world.solid(base+Vector3.UP*1.84,1.89,3.68)
	world.part("tower",base+Vector3.UP*0.51,Vector3(1.8,0.51,1.8),fabric)
	world.part("tower",base+Vector3.UP*1.04,Vector3(1.92,0.075,1.92),TRIM)
	world.part("tower",base+Vector3.UP*1.94,Vector3(0.49,0.95,0.49),INK)
	for j in 12:
		var ray := frame*Basis(Vector3.UP,j*TAU/12)
		if j%3 == 0:
			world.part("tower",base+ray.z*1.56+Vector3.UP*1.86,Vector3(0.072,1.18,0.072),INK)
		else:
			for k in 3:
				var fruit := base+ray*Vector3((k-1)*0.22,1.24,1.44)
				world.part("bud",fruit,Vector3(0.14,0.16,0.14),world.theme[2 if j%2 else 4])
			world.part("lamp",base+ray*Vector3(0,2.5,1.81),Vector3(0.073,0.16,0.073),WARM,ray)
		var canopy := base+ray*Vector3(0,3.09,1.25)
		world.part("bud",canopy,Vector3(0.77,0.18,1.66),fabric if j%2 else TRIM,ray*Basis(Vector3.RIGHT,0.32))
	world.part("tower",base+Vector3.UP*3.49,Vector3(0.48,0.18,0.48),INK)
	world.part("neon",base+Vector3.UP*3.71,Vector3(0.32,0.08,0.32),accent)


func building(base: Vector3, floors: int, frame: Basis, landmark: bool) -> void:
	var color: String = PALETTES[biome][world.rng.randi_range(0,2)]
	var top := floors*2.6
	var roof := base+Vector3.UP*top
	var garden := floors <= 4
	var crown: float = 4.82 if landmark else [1.69,2.8,3.6][biome]
	if garden:
		crown = 1.25
	world.solid(base+Vector3.UP*(top+crown)*0.5,2.93,top+crown)
	world.part("glass",base+Vector3.UP*top/2,Vector3(2.8,top/2,2.8),INK)
	for floor_index in floors:
		var level := base+Vector3.UP*(floor_index*2.6)
		world.part("tower",level+Vector3.UP*0.34,Vector3(2.96,0.34,2.96),color)
		world.part("tower",level+Vector3.UP*0.71,Vector3(3.04,0.055,3.04),TRIM)
		for j in 12:
			var face := frame*Basis(Vector3.UP,j*TAU/12)
			var pane := level+face.z*2.76+Vector3.UP*1.64
			var lit: bool = world.rng.randf() < 0.27
			world.part("lamp" if lit else "window",pane,Vector3(0.68,0.77,0.055),WARM if lit else "286385",face)
			world.part("block",pane+face.z*0.07,Vector3(0.036,0.81,0.04),INK,face)
			if floor_index > 0 and floor_index%3 == 1 and j%3 == 0 and not landmark:
				var deck := level+face.z*3.07
				world.part("block",deck+Vector3.UP*0.71,Vector3(0.96,0.08,0.46),TRIM,face)
				world.part("block",deck+face*Vector3(0,0.99,0.42),Vector3(0.96,0.2,0.05),color,face)
				for pot in 3:
					world.part("bud",deck+face*Vector3(pot*0.52-0.52,1.14,0.23),Vector3(0.31,0.22,0.22),world.theme[2])
			if floor_index == 0 and j%3 == 0:
				shop(base,face,color)
	for j in 6:
		var face := frame*Basis(Vector3.UP,(j+0.25)*TAU/6)
		world.part("block",base+face.z*2.91+Vector3.UP*top/2,Vector3(0.11,top/2,0.15),color,face)
	world.part("tower",roof,Vector3(3.11,0.18,3.11),TRIM)
	world.part("neon",roof+Vector3.UP*0.21,Vector3(3,0.05,3),accent)
	if garden:
		world.part("tower",roof+Vector3.UP*0.32,Vector3(2.64,0.16,2.64),INK)
		for j in 10:
			var radial := frame*Basis(Vector3.UP,j*TAU/10)
			world.part("bud",roof+radial*Vector3(0,0.67,1.91),Vector3(0.78,0.56,0.71),world.theme[2],radial)
			world.part("bud",roof+radial*Vector3(0,1.1,1.91),Vector3(0.23,0.21,0.22),world.theme[4])
	elif biome == 0:
		world.part("bud",roof,Vector3(2.55,1.65,2.55),"38a8af")
		for j in 4:
			world.part("bud",roof,Vector3(2.59,1.69,0.07),TRIM,Basis(Vector3.UP,j*PI/4))
	elif biome == 1:
		for j in 3:
			world.part("tower",roof+Vector3.UP*(0.62+j*0.87),Vector3(2.48-j*0.54,0.44,2.48-j*0.54),color)
			world.part("tower",roof+Vector3.UP*(1+j*0.87),Vector3(2.55-j*0.54,0.09,2.55-j*0.54),INK)
	else:
		for j in 7:
			var face := Basis(Vector3.UP,j*TAU/7)
			world.part("spire",roof+face.z*1.48+Vector3.UP*1.78,Vector3(0.95,1.8,0.95),color,face*Basis(Vector3.RIGHT,-0.34))
		world.part("bud",roof+Vector3.UP*2,Vector3(1.22,1.55,1.22),accent)
	if landmark:
		world.part("tower",roof+Vector3.UP*2.3,Vector3(0.1,2.3,0.1),INK)
		world.part("neon",roof+Vector3.UP*4.6,Vector3(0.19,0.22,0.19),WARM)


func marker(point: Vector3, kind: String) -> void:
	var target := Marker3D.new()
	target.position = point
	target.set_meta("venue",kind)
	world.tile.add_child(target)


func shop(base: Vector3, face: Basis, color: String) -> void:
	var door := base+face.z*2.99
	marker(base+face.z*3.42, "Entrance")
	world.part("block",door+Vector3.UP*1.12,Vector3(0.79,1.12,0.06),INK,face)
	for side in [-1,1]:
		world.part("window",door+face*Vector3(side*0.35,1.09,0.085),Vector3(0.32,0.99,0.04),"367991",face)
		world.part("lamp",door+face*Vector3(side*0.11,1.06,0.14),Vector3(0.029,0.26,0.03),accent,face)
	var signpost := door+face*Vector3(0,2.97,0.24)
	world.part("block",signpost,Vector3(1.08,0.33,0.09),INK,face)
	for j in 5:
		var angle := (j-2)*0.34 if biome == 0 else PI/4 if biome == 1 else -PI/5
		world.part("lamp",signpost+face*Vector3((j-2)*0.39,0,0.1),Vector3(0.086,0.19,0.03),accent,face*Basis(Vector3.BACK,angle))
	for j in 7:
		world.part("block",door+face*Vector3((j-3)*0.34,2.34,0.41),Vector3(0.17,0.1,0.69),TRIM if j%2 else color,face*Basis(Vector3.RIGHT,0.23))
