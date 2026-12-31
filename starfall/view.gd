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
	scene.enter_orbit()
	await snap("space")
	scene.quit.emit()
	for i in 5: await process_frame
	print("Menu return ",main.get_child(0).has_node("UI/Main/Expedition"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print(OS.get_user_data_dir())
	quit()
