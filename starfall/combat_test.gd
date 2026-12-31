# Deterministic shooting range on the expedition's central clearing.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game = load("res://starfall/expedition.tscn").instantiate()
	root.add_child(game)
	var bot = game.patrol.get_child(0)
	bot.position = Vector3(0,0.2,10)
	game.ship.position.x = 10
	game.grace = 0
	for i in 780:
		await physics_frame
		if game.shield < 6:
			break
	print("Enemy laser test ",game.shield," target ",bot.player," state ",bot.state)
	var damaged: bool = game.shield < 6
	var control = game.player.player_input
	Input.action_press("shoot")
	for i in 260:
		await physics_frame
		if bot.dead: break
		var cam: Camera3D = control.camera_camera
		var target: Vector3 = bot.position+Vector3.UP*1.3
		var error: Vector2 = cam.unproject_position(target)-control.crosshair.get_rect().get_center()
		control.rotate_camera(error*0.0006)
	Input.action_release("shoot")
	print("Rifle test ",bot.health," guards ",game.guards)
	var killed: bool = bot.dead and game.guards == 4
	game.queue_free()
	# The audio mixer drains playback on wall time, even under --fixed-fps.
	var until := Time.get_ticks_msec()+180
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(0 if damaged and killed else 1)
