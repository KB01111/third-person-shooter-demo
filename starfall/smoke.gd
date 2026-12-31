# Run after asset import with godot --headless --fixed-fps 60 --script starfall/smoke.gd -- --seed=42000
extends SceneTree

var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func press(code: Key) -> void:
	for state in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = state
		Input.parse_input_event(event)
		await process_frame


func run() -> void:
	var game = load("res://starfall/expedition.tscn").instantiate()
	root.add_child(game)
	var first_seed: int = game.world_seed
	var first_height: float = game.world.height(31, 32)
	var rig: Skeleton3D = game.player.get_node("PlayerModel/Robot_Skeleton/Skeleton3D")
	var weapon: Node3D = rig.get_node("GunBone/AR_12")
	var rest := weapon.transform
	Input.action_press("aim")
	for i in 60:
		await physics_frame
	check(game.player.is_on_floor(), "Missing terrain collision")
	Input.action_press("shoot")
	var fired := false
	for i in 18:
		await physics_frame
		fired = fired or game.player.fire_cooldown.time_left > 0
		check(weapon.transform.is_equal_approx(rest), "Recoil changed rifle mount")
	Input.action_release("shoot")
	Input.action_release("aim")
	check(fired, "No shot")
	await press(KEY_E)
	check(game.flying and game.chase.current, "Boarding failed")
	await press(KEY_E)
	check(not game.flying and game.player.visible, "Landing failed")
	await press(KEY_E)
	var start: Vector3 = game.ship.position
	Input.action_press("move_forward")
	for i in 24:
		await physics_frame
	Input.action_release("move_forward")
	check(start.distance_to(game.ship.position) > 2, "Flight movement failed")
	for i in 2:
		await press(KEY_N)
		check(game.world_seed == first_seed+i+1 and not game.flying, "World jump failed")
		check(game.world.height(31,32) != first_height, "Identical terrain")
		await press(KEY_E)
	game.world_seed = first_seed
	game.generate()
	check(game.world.height(31,32) == first_height, "Seed did not reproduce terrain")
	await process_frame
	print("Starfall smoke ", "FAILED" if failed else "passed")
	quit(int(failed))
