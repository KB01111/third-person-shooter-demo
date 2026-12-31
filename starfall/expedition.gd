extends Node3D

signal quit

const Landscape := preload("res://starfall/landscape.gd")
const Skiff := preload("res://starfall/skiff.gd")
const Pilot := preload("res://player/player.tscn")
const Guard := preload("res://enemies/red_robot/red_robot.tscn")
const PAD := Vector3(4, 1.22, 6)

var world_seed := randi_range(10000, 99999)
var world: Landscape
var player: Player
var ship := Skiff.new()
var chase := Camera3D.new()
var hud := Label.new()
var hint := Label.new()
var flying := false
var speed := Vector3.ZERO
var guards := 0
var patrol: Node3D
var moon := MeshInstance3D.new()
var hull := StaticBody3D.new()
var elapsed := 0.0
var boost := 0.0
var reward := 0.0
var landing_warning := 0.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			world_seed = arg.trim_prefix("--seed=").to_int()
	setup_sky()
	add_child(ship)
	ship.add_child(hull)
	for x in [-2.18, 0.0, 2.18]:
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.55, 2.0, 4.65) if x == 0 else Vector3(1.1, 1.1, 3.5)
		collision.shape = box
		collision.position = Vector3(x, 0, -0.3 if x == 0 else 0.5)
		hull.add_child(collision)
	add_child(chase)
	chase.fov = 68
	var layer := CanvasLayer.new()
	add_child(layer)
	for label in [hud,hint]:
		layer.add_child(label)
		label.add_theme_font_size_override("font_size", 19)
		label.add_theme_color_override("font_color",Color("fff9dd"))
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("112340df")
		panel.set_corner_radius_all(12)
		panel.set_content_margin_all(12)
		label.add_theme_stylebox_override("normal",panel)
	hud.position = Vector2(24,24)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -32
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	generate()


func generate() -> void:
	if world:
		remove_child(world)
		world.queue_free()
	boost = 0.0
	reward = 0.0
	world = Landscape.new()
	add_child(world)
	world.generate(world_seed)
	ship.position = PAD
	ship.rotation = Vector3(0,-2.27,0)
	player = Pilot.instantiate()
	player.position = Vector3(0,0.25,0)
	world.add_child(player)
	patrol = Node3D.new()
	world.add_child(patrol)
	guards = 5
	for i in guards:
		var pos := Vector3(0,0,15+i*4).rotated(Vector3.UP, i*1.25)
		var robot := Guard.instantiate()
		robot.position = pos + Vector3.UP*(world.height(pos.x,pos.z)+1)
		robot.exploded.connect(func(): guards -= 1, CONNECT_ONE_SHOT)
		patrol.add_child(robot,true)
	set_flight(false)


func setup_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("333093")
	sky.sky_horizon_color = Color("ffd2ad")
	sky.sky_curve = 0.16
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("ffcbcf")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d6deff")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = Settings.config_file.get_value("rendering", "bloom")
	env.fog_enabled = true
	env.fog_sky_affect = 0.24
	env.fog_light_color = Color("ffcfdd")
	env.fog_density = 0.007
	var background := WorldEnvironment.new()
	background.environment = env
	add_child(background)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-38,0)
	sun.light_color = Color("ffe5be")
	sun.light_energy = 1.05
	sun.shadow_enabled = Settings.config_file.get_value("rendering", "shadow_mapping")
	sun.directional_shadow_max_distance = 86
	add_child(sun)
	moon.mesh = SphereMesh.new()
	moon.position = Vector3(-57,35,136)
	moon.scale = Vector3.ONE*60
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("e58477")
	moon.material_override = mat
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)
	for r in [0.74,0.81,0.85]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = r
		torus.outer_radius = r+0.028
		ring.mesh = torus
		ring.scale.y = 0.16
		ring.rotation.z = -0.34
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moon.add_child(ring)


func set_flight(active: bool) -> void:
	flying = active
	hull.collision_layer = 0 if active else 1
	speed = Vector3.ZERO
	player.visible = not active
	player.process_mode = Node.PROCESS_MODE_DISABLED if active else Node.PROCESS_MODE_INHERIT
	if active:
		ship.position.y += 7
		chase.make_current()
		update_camera()
	else:
		player.player_input.camera_camera.make_current()
		ship.rotation.z = 0
		landing_warning = 0
		for jet in ship.jets:
			jet.scale.z = 0.32


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		quit.emit()
	elif flying and event is InputEventMouseMotion:
		ship.rotation.y -= event.screen_relative.x*0.004
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			if flying:
				land()
			elif player.position.distance_to(ship.position) < 8:
				set_flight(true)
		elif flying and event.physical_keycode == KEY_N:
			world_seed += 1
			generate()


func land() -> void:
	var yaw := Basis(Vector3.UP,ship.rotation.y)
	var exit := ship.position + yaw.z*4.2
	exit.y = world.height(exit.x,exit.z)+0.4
	var floor_y := world.height(ship.position.x,ship.position.z)
	if not clear_area(exit,0.65) or not clear_area(Vector3(ship.position.x,floor_y,ship.position.z),3.0):
		landing_warning = 2.0
		return
	ship.position.y = floor_y+1.25
	player.position = exit
	player.velocity = Vector3.ZERO
	player.initial_position = exit
	player.player_input.camera_base.rotation.y = ship.rotation.y+PI
	set_flight(false)


func clear_area(pos: Vector3, radius: float) -> bool:
	for tile in world.tiles.values():
		for shape in tile.get_node("Obstacles").get_children():
			if Vector2(pos.x-shape.position.x,pos.z-shape.position.z).length() < radius+shape.shape.radius:
				return false
	for dir in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var edge: Vector3 = pos + dir*radius
		if absf(world.height(edge.x,edge.z)-pos.y)>1.05:
			return false
	return true


func _physics_process(delta: float) -> void:
	elapsed += delta
	var focus := ship.position if flying else player.position
	world.stream(focus)
	boost = maxf(0,boost-delta)
	reward = maxf(0,reward-delta)
	for key in world.relays:
		var relay: Landscape.Relay = world.relays[key]
		relay.animate(elapsed)
		var local := relay.to_local(focus)
		if flying:
			var portal := local - Vector3.UP*relay.ALTITUDE
			if absf(portal.z)<1 and Vector2(portal.x,portal.y).length()<5 and speed.length()>4:
				boost = 2.5
		elif relay.core.visible and local.length()<2.6:
			relay.core.hide()
			world.collected[key] = true
			reward = 2.0
	moon.position = Vector3(focus.x+64,42,focus.z+133)
	var nearby := Vector2(focus.x,focus.z).length() < 60
	patrol.visible = nearby
	patrol.process_mode = Node.PROCESS_MODE_INHERIT if nearby else Node.PROCESS_MODE_DISABLED
	hud.text = "STARFALL    /    %s  %d     •     %d sentries   /   %d cells" % [world.theme[0],world_seed,guards,world.collected.size()]
	if not flying:
		var distance := player.position.distance_to(ship.position)
		var bearing := player.player_input.camera_base.to_local(ship.global_position)
		var direction := "ahead" if bearing.z > 0 else "behind"
		if absf(bearing.x) > absf(bearing.z):
			direction = "left" if bearing.x > 0 else "right"
		var mission := "Clear the sentries" if guards else "Sector clear!"
		hint.text = "E    Pilot skiff" if distance < 8 else "Skiff   %d m %s    •    %s" % [distance,direction,mission]
		if reward > 0:
			hint.text = "Power cell recovered!    +5% base speed" if world.collected.size() <= 8 else "Power cell recovered!    Engines fully tuned"
		return
	var input := Input.get_vector("move_left","move_right","move_forward","move_back")
	var lift := float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL))
	var heading := Basis(Vector3.UP,ship.rotation.y)
	var cruise := 45.0 if boost > 0 else 25.0 + 1.25 * mini(8, world.collected.size())
	var desired := heading * Vector3(input.x * 16, lift * 14, input.y * cruise)
	speed = speed.lerp(desired, 1 - exp(-delta * 4))
	ship.position += speed*delta
	ship.position.y = clampf(ship.position.y,world.height(ship.position.x,ship.position.z)+8,52)
	ship.rotation.z = lerpf(ship.rotation.z,-input.x*0.32,delta*5)
	for jet in ship.jets:
		jet.scale.z = 0.7+speed.length()*0.044+0.08*sin(elapsed*36)
	update_camera()
	hint.text = "WASD   Fly     •     Mouse   Turn     •     Space / Ctrl   Height     •     E   Land on open ground     •     N   Next world"
	chase.fov = lerpf(chase.fov, 82 if boost > 0 else 68, 1-exp(-delta*6))
	if boost > 0:
		hint.text = "BOOST    /    %.1f s" % boost
	landing_warning -= delta
	if landing_warning > 0:
		hint.text = "Landing blocked    /    Find a flatter clearing"


func update_camera() -> void:
	var heading := Basis(Vector3.UP,ship.rotation.y)
	chase.position = ship.position+heading*Vector3(0,4.8,11)
	chase.look_at(ship.position-heading.z*4)
