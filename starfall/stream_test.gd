extends SceneTree

var failed := false


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game = load("res://starfall/expedition.tscn").instantiate()
	root.add_child(game)
	for i in 55:
		await physics_frame
	var world = game.world
	var relay_pos: Vector3 = world.relays[Vector2i.ONE].position
	var old_tile: int = world.tiles[Vector2i.ONE].get_instance_id()
	var layout: Transform3D = world.tiles[Vector2i.ONE].get_node("Obstacles").get_child(3).transform
	game.player.position = relay_pos+Vector3.UP
	for i in 12:
		await physics_frame
	check(world.collected.has(Vector2i.ONE), "Relay pickup failed")
	game.set_flight(true)
	game.ship.position = relay_pos+Vector3.UP*9.5-Vector3(4,0,4)
	game.ship.rotation.y = -3*PI/4
	Input.action_press("move_forward")
	var boosted := false
	for i in 410:
		await physics_frame
		boosted = boosted or game.boost > 0
		check(world.tiles.size() <= 49, "Tile count exceeded streaming budget")
		check(world.tiles.has(world.center), "Missing current tile")
	Input.action_release("move_forward")
	print("TEST flight distance ",game.ship.position.length()," active tiles ",world.tiles.size())
	check(boosted, "Ring did not activate")
	check(game.ship.position.length() > 190, "Flight stopped at old map edge")
	check(not is_instance_id_valid(old_tile), "Original tile stayed loaded")
	var remote := Vector2i(7,7)
	game.ship.position = Vector3(219,22,219)
	for i in 4:
		await physics_frame
	check(world.tiles.has(remote), "Remote tile not loaded")
	game.land()
	check(not game.flying, "Remote landing failed")
	for i in 45:
		await physics_frame
	check(game.player.is_on_floor() and game.player.position.length()>280, "Remote terrain collision failed")
	# Reload the tile without getting close enough to collect a respawned cell.
	game.player.position = relay_pos+Vector3(8,2,0)
	for i in 8:
		await physics_frame
	check(not world.relays[Vector2i.ONE].core.visible, "Cell respawned on revisit")
	check(layout == world.tiles[Vector2i.ONE].get_node("Obstacles").get_child(3).transform, "Seeded scenery changed")
	print("TEST streaming ", "FAILED" if failed else "passed")
	game.queue_free()
	# The audio mixer drains playback on wall time, even under --fixed-fps.
	var until := Time.get_ticks_msec()+180
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(int(failed))
