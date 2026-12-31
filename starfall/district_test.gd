extends SceneTree

const Landscape := preload("res://starfall/landscape.gd")
const Resident := preload("res://starfall/resident.gd")
const CENTER := Vector3(0,0,64)
const KEY := Vector2i(0,2)
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func residents(tile: Node3D) -> Array:
	return tile.get_children().filter(func(n): return n is Resident)


func run() -> void:
	for style in 3:
		var world := Landscape.new()
		root.add_child(world)
		world.generate(42000+style)
		world.stream(CENTER)
		var district: Node3D = world.tiles[KEY]
		var crowd := residents(district)
		check(crowd.size() == 16, "Missing residents")
		check(district.has_node("Beacon"), "Missing beacon")
		var layout := []
		for obstacle in district.get_node("Obstacles").get_children():
			layout.append([obstacle.position,obstacle.shape.radius,obstacle.shape.height])
		for citizen in crowd:
			var start: Vector3 = citizen.position
			var travel := 0.0
			for step in 180:
				citizen._process(0.2)
				var local: Vector3 = citizen.route.affine_inverse()*citizen.position
				check(absf(local.x) < 0.45 and absf(local.z) <= 7.01,"Left the sidewalk")
				travel = maxf(travel,start.distance_to(citizen.position))
			check(travel > 6.9, "Stationary resident")
		world.stream(CENTER+Vector3.RIGHT*288)
		await process_frame
		check(not is_instance_valid(district), "District survived eviction")
		check(not world.tiles.has(KEY), "Evicted tile still registered")
		world.stream(CENTER)
		var rebuilt: Node3D = world.tiles[KEY]
		check(residents(rebuilt).size() == 16, "Wrong population on return")
		var restored := []
		for obstacle in rebuilt.get_node("Obstacles").get_children():
			restored.append([obstacle.position,obstacle.shape.radius,obstacle.shape.height])
		check(layout == restored,"Collision layout changed on return")
		print(world.theme[0]," checked ",crowd.size()," routes and ",layout.size()," obstacles")
		world.queue_free()
		await process_frame
	quit(int(failed))
