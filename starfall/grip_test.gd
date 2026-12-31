extends SceneTree

var errors := Vector2.ZERO
var frames := 0


func _initialize() -> void:
	run.call_deferred()


func inspect(sk: Skeleton3D) -> void:
	var mount: Node3D = sk.get_node("GunBone")
	for i in 2:
		var name := "hand.R" if i == 0 else "hand.L"
		var wrist := sk.get_bone_global_pose(sk.find_bone(name))
		var socket := Vector3(-0.075,0.065,-0.19) if i == 0 else Vector3(0.075,-0.125,0.017)
		var error := wrist.origin.distance_to(mount.transform * socket)
		errors[i] = maxf(errors[i],error)
	frames += 1


func run() -> void:
	var game = load("res://starfall/expedition.tscn").instantiate()
	root.add_child(game)
	for i in 20:
		await physics_frame
	var sk: Skeleton3D = game.player.get_node("PlayerModel/Robot_Skeleton/Skeleton3D")
	sk.skeleton_updated.connect(inspect.bind(sk))
	var failed := false
	for action in ["idle","move_forward","aim","shoot","up","down","jump"]:
		if action in ["move_forward","aim","shoot","jump"]:
			Input.action_press(action)
		if action in ["up","down"]:
			game.player.player_input.camera_rot.rotation.x = -1.42 if action == "up" else 1.18
		var observed := false
		for i in 30:
			await physics_frame
			match action:
				"jump":
					observed = observed or game.player.current_animation == game.player.Animations.JUMP_UP
				"move_forward":
					observed = observed or game.player.velocity.length() > 0.5
				"shoot":
					observed = observed or sk.get_node("RiflePose").kick > 0
				"aim","up","down":
					observed = observed or game.player.current_animation == game.player.Animations.STRAFE
				"idle":
					observed = observed or game.player.is_on_floor()
		if not observed:
			push_error("Missing pose: " + action)
			failed = true
		print("TEST ",action," samples ",frames," wrist error ",errors)
		failed = failed or frames == 0 or errors.length() > 0.005
		errors = Vector2.ZERO
		frames = 0
		if action in ["move_forward","shoot","jump"]:
			Input.action_release(action)
		if action == "down":
			Input.action_release("aim")
	sk.skeleton_updated.disconnect(inspect.bind(sk))
	game.queue_free()
	# The audio mixer drains playback on wall time, even under --fixed-fps.
	var until := Time.get_ticks_msec()+180
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(int(failed))
