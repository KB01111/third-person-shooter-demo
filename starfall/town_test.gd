extends SceneTree

const Resident := preload("res://starfall/resident.gd")
var game
var failed := false
var path := "user://town-test-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func press(key: Key) -> void:
	for state in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = state
		Input.parse_input_event(event)
		await process_frame


func snap(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://town-"+label+".png")


func start() -> void:
	game = load("res://starfall/expedition.tscn").instantiate()
	game.save_path = path
	root.get_node("Host").add_child(game)
	for i in 20:
		await physics_frame


func run() -> void:
	var host := Node.new()
	host.name = "Host"
	root.add_child(host)
	await start()
	var town = game.town
	game.player.position = Vector3(0,0.3,54)
	game.world.stream(game.player.position)
	var block = game.world.tiles[Vector2i(0,2)]
	var market: Node3D
	var door: Node3D
	for node in block.get_children():
		if node.get_meta("venue","") == "Market":
			market = node
		if node.get_meta("venue","") == "Entrance" and node.position.x < 5 and node.position.x > 0:
			door = node
		if node is Resident and not town.met.has(node.occupation):
			game.player.position = node.position+Vector3(0.15,0.1,0)
			await press(KEY_F)
			check(town.active and town.speaker == node,"Talk")
			await snap("talk")
			await press(KEY_F)
			await press(KEY_F)
			await press(KEY_F)
	check(town.balance(game) == 3,"First contact rewards")
	game.player.position = market.position+Vector3(0,0.2,-2.4)
	await press(KEY_F)
	check(town.active and not town.speaker,"Market")
	await snap("market")
	await press(KEY_2)
	await press(KEY_2)
	await press(KEY_3)
	check(town.balance(game) == 1 and not town.upgrades.has(3),"Duplicate or overdraw")
	await press(KEY_F)
	await press(KEY_Q)
	check(game.pulse > 0 and game.pulse <= 3,"Pulse upgrade")
	var door_position: Vector3 = door.position+Vector3.UP*0.15
	game.player.position = door_position
	await press(KEY_F)
	check(town.room != null,"Entrance")
	if town.room:
		for i in 30: await physics_frame
		check(game.player.is_on_floor(),"Interior floor")
		await snap("inside")
		Input.action_press("move_forward")
		for i in 90: await physics_frame
		Input.action_release("move_forward")
		print("counter ",town.room.to_local(game.player.position),town.prompt(game))
		await press(KEY_F)
		check(town.active,"Walk to counter")
		game.shield = 3
		await press(KEY_1)
		check(game.shield == 6 and town.balance(game) == 0,"Refill")
		await press(KEY_F)
		Input.action_press("move_back")
		for i in 145: await physics_frame
		Input.action_release("move_back")
		print("exit ",town.room.to_local(game.player.position),town.prompt(game))
		await press(KEY_F)
		check(not town.room and game.player.position.y < 2,"Walk to exit")
	game.queue_free()
	await process_frame
	await start()
	check(game.town.balance(game) == 0 and game.town.met.size() == 3 and game.town.upgrades.has(2),"Reload")
	for style in [1,2]:
		game.world_seed = 42000+style
		game.generate()
		game.player.position = door_position
		game.world.stream(door_position)
		await press(KEY_F)
		check(game.town.room != null,"Biome interior")
		await snap("interior%d" % style)
		if style == 1 and game.town.room:
			for i in 3:
				game.world.collected[Vector2i(1+i*3,1)] = true
			game.player.position = game.town.room.position+Vector3(0,0.1,-2)
			await press(KEY_F)
			await press(KEY_3)
			check(game.town.balance(game) == 0 and game.player.fire_cooldown.wait_time < 0.23,"Rapid fire")
			await press(KEY_F)
		if style == 2:
			check(game.player.fire_cooldown.wait_time < 0.23,"Upgrade across planets")
		if game.town.room:
			game.player.position = game.town.room.position+Vector3(0,0.2,6)
			await press(KEY_F)
	game.ship.position = Vector3(0,24,32)
	game.set_flight(true)
	Input.action_press("move_forward")
	for i in 120: await physics_frame
	check(game.speed.length() > 12 and game.speed.length() < 15,"Surface speed")
	Input.action_release("move_forward")
	for i in 60: await physics_frame
	check(game.speed.length() < 0.2,"Hover")
	game.enter_orbit()
	Input.action_press("move_forward")
	for i in 100: await physics_frame
	check(game.speed.length() > 21 and game.speed.length() < 24,"Orbital speed")
	Input.action_release("move_forward")
	game.leave_orbit()
	game.ship.position = Vector3(16,8,33)
	game.ship.rotation = Vector3(0,PI,0)
	Input.action_press("move_forward")
	var max_step := 0.0
	for i in 180:
		var before: float = game.ship.position.y
		await physics_frame
		max_step = maxf(max_step,game.ship.position.y-before)
	Input.action_release("move_forward")
	check(max_step < 0.35 and game.ship.position.y > 25 and game.ship.position.z > 48,"Rooftop approach")
	print("Rooftop ",game.ship.position," peak vertical step ",max_step)
	game.queue_free()
	await process_frame
	var until := Time.get_ticks_msec()+200
	while Time.get_ticks_msec() < until:
		OS.delay_msec(5)
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Town test ", "failed" if failed else "passed")
	quit(int(failed))
