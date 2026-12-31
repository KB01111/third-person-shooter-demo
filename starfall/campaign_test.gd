# godot --headless --fixed-fps 60 --script starfall/campaign_test.gd -- --seed=42000
extends SceneTree

var game
var failed := false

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

func run() -> void:
	game = load("res://starfall/expedition.tscn").instantiate()
	root.add_child(game)
	for i in 35: await physics_frame
	for i in 6:
		game.grace = 0
		game.player.hit()
	check(game.shield == 6 and game.grace > 4,"Respawn")
	for stage in 3:
		check(game.world_seed == 42000+stage,"Wrong destination")
		for i in 35: await physics_frame
		for bot in game.patrol.get_children():
			if bot.dead: continue
			# Arrange a close encounter, then dispatch the real pulse input.
			game.player.position = bot.position+Vector3.UP*3
			for shot in 10:
				if bot.dead: break
				game.pulse = 0
				await press(KEY_Q)
		check(game.guards == 0,"Patrol survived")
		game.player.position = Vector3.UP
		await press(KEY_E)
		check(game.flying,"Boarding")
		game.ship.rotation.y = PI-0.06
		Input.action_press("move_forward")
		for i in 420:
			await physics_frame
			if game.ship.position.z > 67: break
		Input.action_release("move_forward")
		for i in 50: await physics_frame
		print("Approach ",game.ship.position)
		await press(KEY_E)
		check(not game.flying,"Landing")
		if game.flying: break
		Input.action_press("move_back")
		for i in 160:
			await physics_frame
			if game.restored.size() > stage: break
		Input.action_release("move_back")
		print("Beacon ",stage," ",game.player.position," ",game.restored)
		check(game.restored.size() == stage+1,"Beacon activation")
		if stage == 2: break
		await press(KEY_R)
		await press(KEY_E)
		await press(KEY_J)
		check(game.orbit != null,"Orbit")
		if not game.orbit: break
		game.ship.rotation.y = -stage*0.71
		Input.action_press("move_forward")
		for i in 480:
			await physics_frame
			if not game.orbit: break
		Input.action_release("move_forward")
	check(game.won,"Victory")
	await press(KEY_ENTER)
	check(not game.won and game.player.can_process(),"Free exploration")
	var holder := Node.new()
	root.add_child(holder)
	game.persistent = true
	game.save_path = "user://test-%d.cfg" % OS.get_process_id()
	var saved_seed: int = game.world_seed
	check(game.save_run(),"Checkpoint save")
	var copy = load("res://starfall/expedition.tscn").instantiate()
	copy.save_path = game.save_path
	copy.use_seed_override = false
	game.queue_free()
	await process_frame
	holder.add_child(copy)
	check(copy.world_seed == saved_seed,"Checkpoint seed restore")
	check(copy.restored.size() == 3 and copy.guards == 0,"Checkpoint restore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copy.save_path))
	print("Campaign ", "FAILED" if failed else "passed")
	quit(int(failed))
