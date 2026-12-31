# Graphical smoke test. Never write to the player's checkpoint.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func snap(label: String) -> void:
	for i in 36:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://"+label+".png")


func run() -> void:
	var path := "user://preview-%d.cfg" % OS.get_process_id()
	node_added.connect(func(node):
		if node.scene_file_path == "res://starfall/expedition.tscn":
			node.save_path = path
	)
	var main = load("res://main/main.tscn").instantiate()
	root.add_child(main)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1120,630)
	await snap("title")
	main.get_child(0).get_node("UI/Main/Expedition").pressed.emit()
	for i in 5: await process_frame
	var scene = main.get_child(0)
	await snap("foot")
	scene.set_flight(true)
	await snap("air")
	scene.ship.position = Vector3(0,11,34)
	scene.ship.rotation.y = PI
	await snap("city")
	scene.hud.get_parent().hide()
	var camera := Camera3D.new()
	scene.add_child(camera)
	for i in 3:
		scene.world_seed = scene.first+i
		scene.generate()
		scene.set_flight(true)
		scene.ship.position = Vector3(0,12,32)
		camera.make_current()
		camera.position = Vector3(-2.0,1.48,46)
		camera.look_at(Vector3(0,2.9,63))
		await snap("street%d" % i)
		camera.position = Vector3(-16,32,19)
		camera.look_at(Vector3(0,9,64))
		await snap("skyline%d" % i)
	camera.queue_free()
	scene.hud.get_parent().show()
	scene.enter_orbit()
	await snap("space")
	scene.quit.emit()
	for i in 5: await process_frame
	var menu_returned: bool = main.get_child_count() > 0 and main.get_child(0).has_node("UI/Main/Expedition")
	print("Menu return ",menu_returned)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print(OS.get_user_data_dir())
	quit(0 if menu_returned else 1)
