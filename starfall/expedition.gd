extends Node3D

signal quit

const Equipment := preload("res://starfall/equipment.gd")
const Landscape := preload("res://starfall/landscape.gd")
const Skiff := preload("res://starfall/skiff.gd")
const Pilot := preload("res://player/player.tscn")
const Guard := preload("res://enemies/red_robot/red_robot.tscn")
const CHECKPOINT_WARNING := "Checkpoint could not be saved"
const PAD := Vector3(4, 1.22, 6)

const Orbit := preload("res://starfall/orbit.gd")
var save_path := "user://starfall.cfg"
var orbit: Orbit
var pip := preload("res://starfall/pip.gd").new()
var overlay := preload("res://starfall/instruments.gd").new()
var first := 0
var restored := {}
var defeated := {}
var shield := 6
var grace := 0.0
var pulse := 0.0
var banner := ""
var notice := 0.0
var won := false
var checkpoint := ConfigFile.new()
var persistent := false
var use_seed_override := true
var engines := AudioStreamPlayer.new()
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
var town := preload("res://starfall/town.gd").new()
var turn := 0.0
var elevation := 0.0
var landing_warning := 0.0


func _ready() -> void:
	persistent = get_parent() != get_tree().root
	if persistent and checkpoint.load(save_path) == OK:
		world_seed = checkpoint.get_value("run","seed",world_seed)
		restored = checkpoint.get_value("run","cities",{})
		defeated = checkpoint.get_value("run","guards",{})
	if use_seed_override:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--seed="):
				world_seed = arg.trim_prefix("--seed=").to_int()
	first = world_seed - posmod(world_seed,3)
	setup_sky()
	add_child(pip)
	add_child(engines)
	engines.stream = preload("res://starfall/engine.gd").synthesize()
	engines.volume_db = -18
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
	layer.layer = 4
	layer.add_child(overlay)
	overlay.game = self
	for label in [hud,hint]:
		layer.add_child(label)
		label.add_theme_font_size_override("font_size", 26)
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
	if orbit:
		leave_orbit()
	if world:
		remove_child(world)
		world.queue_free()
	Orbit.paint(moon,world_seed+1)
	grace = 3.0
	shield = 6
	pulse = 0
	won = false
	boost = 0.0
	reward = 0.0
	world = Landscape.new()
	add_child(world)
	world.generate(world_seed)
	town.load_planet(self)
	world.collected = checkpoint.get_value("cells",str(world_seed),{})
	for key in world.relays:
		world.relays[key].core.visible = not world.collected.has(key)
	ship.position = PAD
	ship.rotation = Vector3(0,-2.27,0)
	player = Pilot.instantiate()
	player.jet_jump = true
	player.struck.connect(take_hit)
	player.position = Vector3(0,0.25,0)
	world.add_child(player)
	Equipment.pilot(player)
	update_rifle()
	patrol = Node3D.new()
	world.add_child(patrol)
	guards = 0
	for i in 5:
		if defeated.get(world_seed,0) & (1 << i):
			continue
		guards += 1
		var pos := Vector3(0,0,15+i*4).rotated(Vector3.UP, i*1.25)
		var robot := Guard.instantiate()
		robot.position = pos + Vector3.UP*(world.height(pos.x,pos.z)+1)
		robot.rotation.y = atan2(-pos.x,-pos.z)
		robot.shoot_countdown = 1.8+i*0.22
		robot.health = 3 + posmod(world_seed,3)
		if i == 4 and posmod(world_seed,3) == 2:
			robot.health = 16
			robot.name = "Warden"
			var crown := MeshInstance3D.new()
			crown.mesh = TorusMesh.new()
			crown.scale = Vector3.ONE*0.78
			crown.position.y = 3.3
			crown.material_override = pip.materials[pip.LIGHT]
			robot.add_child(crown)
		Equipment.sentry(robot,robot.name == "Warden")
		robot.exploded.connect(salvage.bind(i,robot), CONNECT_ONE_SHOT)
		patrol.add_child(robot,true)
	set_flight(false)
	announce("PIP   /   Clear the sentries, then light the city beacon." if guards else "PIP   /   E  Board the skiff.   J  Launch into orbit.")
	save_run()


func update_rifle() -> void:
	player.fire_cooldown.wait_time = 0.26 - 0.04*mini(restored.size(),3) - (0.04 if town.upgrades.has(3) else 0.0)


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
	env.fog_density = 0.0055
	env.ssao_enabled = Settings.config_file.get_value("rendering","ssao_quality") != -1
	env.ssao_radius = 1.45
	env.ssao_intensity = 2.25
	env.ssao_light_affect = 0.25
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var background := WorldEnvironment.new()
	background.name = "Sky"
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
	ship.retract(active)
	reset_controls()
	pip.visible = not active
	player.collision_layer = 0 if active else 6
	hull.collision_layer = 0 if active else 1
	speed = Vector3.ZERO
	player.visible = not active
	player.process_mode = Node.PROCESS_MODE_DISABLED if active else Node.PROCESS_MODE_INHERIT
	if active:
		engines.play()
		ship.position.y += 7
		chase.make_current()
		update_camera()
	else:
		engines.stop()
		player.player_input.camera_camera.make_current()
		ship.rotation.z = 0
		landing_warning = 0
		for jet in ship.jets:
			jet.scale.z = 0.32


func _unhandled_input(event: InputEvent) -> void:
	if town.active:
		if event is InputEventKey and event.pressed and not event.echo:
			town.input(self,event.physical_keycode)
		return
	if event.is_action_pressed("quit"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		quit.emit()
	elif won:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ENTER:
			won = false
			set_flight(false)
	elif flying and event is InputEventMouseMotion:
		turn = clampf(turn-event.screen_relative.x*0.0035,-PI,PI)
		elevation = clampf(elevation+event.screen_relative.y*0.002,-0.24,0.62)
	elif event is InputEventKey and event.pressed and not event.echo:
		if orbit:
			if event.physical_keycode == KEY_J:
				leave_orbit()
			elif event.physical_keycode == KEY_N:
				first += 3
				enter_orbit()
			return
		if not flying and event.physical_keycode == KEY_F:
			town.interact(self)
			return
		if town.room:
			return
		if event.physical_keycode == KEY_Q and not flying and pulse <= 0:
			shockwave()
		elif event.physical_keycode == KEY_J and flying:
			first = world_seed - posmod(world_seed,3)
			enter_orbit()
		elif event.physical_keycode == KEY_R and not flying:
			recall()
		elif event.physical_keycode == KEY_E:
			if flying:
				land()
			elif player.position.distance_to(ship.position) < 8:
				set_flight(true)
		elif flying and event.physical_keycode == KEY_N:
			world_seed += 1
			generate()


func land() -> void:
	var yaw := Basis(Vector3.UP,ship.rotation.y)
	var landing := ship.position
	var offset := world.city_offset(Vector2(landing.x,landing.z))
	var pad := Vector2(0,10 if offset.y >= 0 else -10)
	if offset.distance_to(pad) < 5:
		landing += Vector3(pad.x-offset.x,0,pad.y-offset.y)
	var exit := landing + yaw.z*4.2
	exit.y = world.height(exit.x,exit.z)+0.4
	var floor_y := world.height(landing.x,landing.z)
	if not clear_area(exit,0.65) or not clear_area(Vector3(landing.x,floor_y,landing.z),3.0):
		landing_warning = 2.0
		return
	ship.position = Vector3(landing.x,floor_y+1.25,landing.z)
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
	if town.active:
		town.draw_menu(self)
		overlay.queue_redraw()
		return
	elapsed += delta
	notice -= delta
	grace -= delta
	pulse = maxf(0,pulse-delta)
	overlay.queue_redraw()
	if flying:
		engines.pitch_scale = 0.72 + speed.length()*0.022
	if won:
		return
	if town.room:
		patrol.process_mode = PROCESS_MODE_DISABLED
		pip.follow(player,elapsed)
		hud.text = "%s   /   %d cells" % [world.theme[0],town.balance(self)]
		hint.text = town.prompt(self)
		return
	if flying:
		var yaw := turn*(1-exp(-delta*12))
		ship.rotation.y += yaw
		turn -= yaw
	if orbit:
		spaceflight(delta)
		return
	if not flying:
		pip.follow(player,elapsed)
		var delta_city := world.city_offset(Vector2(player.position.x,player.position.z))
		if delta_city.length() < 3.6 and player.position.y < 3 and not guards and not restored.has(posmod(world_seed,3)):
			restored[posmod(world_seed,3)] = true
			shield = 6
			var saved := save_run()
			if saved:
				announce("Beacon online!   /   R  Recall skiff     E  Board     J  Launch")
			update_rifle()
			if restored.size() == 3:
				won = true
				player.process_mode = PROCESS_MODE_DISABLED
				hud.hide()
				hint.visible = not saved
				if not saved:
					hint.text = banner
				return
	hud.show()
	hint.show()
	var focus := ship.position if flying else player.position
	world.stream(focus)
	var relative := world.city_offset(Vector2(focus.x,focus.z))
	var district := Vector2i((Vector2(focus.x,focus.z)-relative)/Landscape.SIZE)
	if world.tiles.has(district):
		var star := world.tiles[district].get_node_or_null("Beacon") as Node3D
		if star:
			star.rotation.y = elapsed*1.8
			star.position.y = 2.5+sin(elapsed*3)*0.24
			star.visible = not restored.has(posmod(world_seed,3))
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
			save_run()
			reward = 2.0
	moon.position = Vector3(focus.x+64,42,focus.z+133)
	var nearby := not flying and Vector2(focus.x,focus.z).length() < 60
	patrol.visible = nearby
	patrol.process_mode = Node.PROCESS_MODE_INHERIT if nearby else Node.PROCESS_MODE_DISABLED
	hud.text = "%s   /   %s     •     %d/3 beacons     •     %d cells" % [Orbit.planet_name(world_seed),world.theme[0],restored.size(),town.balance(self)]
	if not flying:
		var action := "LMB  Fire     RMB  Aim     Space ×2  Jet jump     Q  Pulse     R  Recall"
		if player.position.distance_to(ship.position) < 8:
			action = "E  Pilot skiff     •     " + action
		hint.text = banner if notice > 0 else action
		if reward > 0:
			hint.text = "Cell recovered   /   Engines tuned"
		var prompt := town.prompt(self)
		if prompt:
			hint.text = prompt
		if notice > 0 and banner == CHECKPOINT_WARNING:
			hint.text = banner
		return
	var input := Input.get_vector("move_left","move_right","move_forward","move_back")
	var lift := float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL))
	var heading := Basis(Vector3.UP,ship.rotation.y)
	var cruise := 26.0 if boost > 0 else 14.0 + 0.65 * mini(8, world.collected.size())
	var desired := heading * Vector3(input.x * 9, lift * 8, input.y * cruise)
	steer(desired,input,delta)
	var next := ship.position + speed*delta
	var ground := world.height(next.x,next.z)
	var floor_y := ground+8
	var offset := world.city_offset(Vector2(next.x,next.z))
	if offset.length() < 43:
		var district_key := Vector2i((Vector2(next.x,next.z)-offset)/Landscape.SIZE)
		var block: Node3D = world.tiles.get(district_key)
		if block:
			# Rise along a ramp before reaching a rooftop. Keep street flight low
			# when travelling parallel to a row of buildings.
			var direction := Vector2(speed.x,speed.z).normalized()
			var point := Vector2(next.x,next.z)
			for obstacle in block.get_node("Obstacles").get_children():
				var diff: Vector2 = Vector2(obstacle.position.x,obstacle.position.z)-point
				var radius: float = obstacle.shape.radius+2.8
				var top: float = obstacle.position.y+obstacle.shape.height*0.5+1.8
				if top <= floor_y:
					continue
				var along := maxf(0,diff.dot(direction))
				if (diff-direction*along).length() < radius:
					floor_y = maxf(floor_y,top-maxf(0,diff.length()-radius)*1.35)
				if diff.length() < radius and next.y < top-0.45:
					next.x = ship.position.x
					next.z = ship.position.z
					speed.x = 0
					speed.z = 0
	if next.y < floor_y:
		next.y = move_toward(ship.position.y,floor_y,delta*15)
		speed.y = maxf(0,speed.y)
	next.y = clampf(next.y,ground+4,52)
	ship.position = next
	for jet in ship.jets:
		jet.scale.z = 0.7+speed.length()*0.044+0.08*sin(elapsed*36)
	update_camera()
	hint.text = "%.0f m/s    WASD  Fly    Shift  Brake    Space / Ctrl  Lift    E  Land    J  Orbit    N  Next" % speed.length()
	chase.fov = lerpf(chase.fov, 76 if boost > 0 else 62+speed.length()*0.42, 1-exp(-delta*6))
	if boost > 0:
		hint.text = "BOOST    /    %.1f s" % boost
	landing_warning -= delta
	var street := world.city_offset(Vector2(ship.position.x,ship.position.z))
	if street.length() < 25:
		hint.text = "E  Land along the glowing street     /     Walk to the floating star     /     J  Orbit"
	if landing_warning > 0:
		hint.text = "Landing blocked    /    Find a flatter clearing"


func reset_controls() -> void:
	turn = 0
	elevation = 0
	ship.rotation.x = 0
	ship.rotation.z = 0
	chase.fov = 68


func steer(desired: Vector3, input: Vector2, delta: float) -> void:
	var brake := Input.is_physical_key_pressed(KEY_SHIFT)
	var response := 11.0 if brake else 5.4 if desired.is_zero_approx() else 2.8
	speed = speed.lerp(Vector3.ZERO if brake else desired,1-exp(-delta*response))
	var bank := clampf(turn*0.64-input.x*0.32,-0.48,0.48)
	ship.rotation.z = lerpf(ship.rotation.z,0.0 if brake else bank,1-exp(-delta*5))
	ship.rotation.x = lerpf(ship.rotation.x,speed.y*0.024+input.y*0.075,1-exp(-delta*4))


func update_camera() -> void:
	var heading := Basis(Vector3.UP,ship.rotation.y)
	chase.position = ship.position+heading*Vector3(0,4.8+elevation*10,10+speed.length()*0.085)
	chase.look_at(ship.position-heading.z*4)


func save_run() -> bool:
	town.save(self)
	if persistent:
		checkpoint.set_value("run","seed",world_seed)
		checkpoint.set_value("cells",str(world_seed),world.collected)
		checkpoint.set_value("run","cities",restored)
		checkpoint.set_value("run","guards",defeated)
		if checkpoint.save(save_path) != OK:
			announce(CHECKPOINT_WARNING)
			return false
	return true


func announce(message: String) -> void:
	banner = message
	notice = 3.2


func take_hit() -> void:
	if grace > 0 or flying or won:
		return
	shield -= 1
	grace = 1.2
	if shield == 0:
		shield = 6
		grace = 5
		player.position = Vector3.UP*0.5
		player.velocity = Vector3.ZERO
		ship.position = PAD
		announce("PIP   /   Rebuilt at base!   Shield protected for 5 seconds.")


func salvage(index: int, robot: Node3D) -> void:
	defeated[world_seed] = defeated.get(world_seed,0) | (1 << index)
	guards -= 1
	shield = mini(6,shield+1)
	pulse = maxf(0,pulse-1)
	for i in 8:
		var bit := MeshInstance3D.new()
		var shape := TorusMesh.new()
		shape.inner_radius = 0.055
		shape.outer_radius = 0.13
		shape.rings = 8
		shape.ring_segments = 6
		bit.mesh = shape
		bit.material_override = pip.materials["ffb129"]
		world.add_child(bit)
		bit.position = robot.position+Vector3.UP
		bit.rotation = Vector3(PI/2,i*TAU/8,0)
		Equipment.fitting(bit,Vector3.ZERO,Vector3(0.06,0.13,0.06),pip.LIGHT)
		bit.create_tween().tween_property(bit,"rotation:x",PI*2.5,0.62)
		var tween := bit.create_tween()
		tween.tween_property(bit,"position",bit.position+Vector3(sin(i*2.4),randf()*2,cos(i*2.4)),0.23)
		tween.tween_property(bit,"position",player.position+Vector3.UP,0.4+0.03*i)
		tween.tween_callback(bit.queue_free)
	if guards == 0:
		announce("PIP   /   Fly to the city. Land in the street and walk to the beacon.")
	save_run()


func shockwave() -> void:
	pulse = 3.0 if town.upgrades.has(2) else 5.0
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	ring.mesh = torus
	ring.material_override = pip.materials[pip.LIGHT]
	ring.position = player.position + Vector3.UP
	world.add_child(ring)
	for i in 24:
		var angle := i*TAU/24
		var tick := Equipment.fitting(ring,Vector3(sin(angle),0,cos(angle))*0.89,
				Vector3(0.028,0.14,0.085),pip.LIGHT)
		tick.rotation.y = angle
	var tween := ring.create_tween()
	tween.tween_property(ring,"scale",Vector3(14,1,14),0.28)
	tween.tween_callback(ring.queue_free)
	player.sound_effect_shoot.play()
	for bot in patrol.get_children():
		if not bot.dead and bot.position.distance_to(player.position) <= 14:
			for i in 2+restored.size():
				if not bot.dead:
					bot.hit()


func recall() -> void:
	for i in 16:
		var p := player.position + Vector3(0,0,6).rotated(Vector3.UP,i*TAU/16)
		p.y = world.height(p.x,p.z)
		if clear_area(p,3):
			ship.position = p+Vector3.UP*1.25
			announce("PIP   /   Skiff ready!   E  Board")
			return
	announce("PIP   /   Move into an open street to recall the skiff.")


var surface_pose: Transform3D
var daylight: Environment


func enter_orbit() -> void:
	reset_controls()
	if orbit:
		orbit.queue_free()
	else:
		surface_pose = ship.transform
		daylight = $Sky.environment
		var night := Environment.new()
		night.background_mode = Environment.BG_COLOR
		night.background_color = Color("100e32")
		night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		night.ambient_light_color = Color("aca6ff")
		night.ambient_light_energy = 0.65
		$Sky.environment = night
		world.hide()
		world.process_mode = PROCESS_MODE_DISABLED
		moon.hide()
	orbit = Orbit.new()
	add_child(orbit)
	orbit.build(first)
	ship.position = Vector3.ZERO
	ship.rotation = Vector3.ZERO
	speed = Vector3.ZERO
	update_camera()


func leave_orbit() -> void:
	reset_controls()
	orbit.queue_free()
	orbit = null
	$Sky.environment = daylight
	moon.show()
	world.show()
	world.process_mode = PROCESS_MODE_INHERIT
	ship.transform = surface_pose
	speed = Vector3.ZERO
	update_camera()


func spaceflight(delta: float) -> void:
	var input := Input.get_vector("move_left","move_right","move_forward","move_back")
	var heading := Basis(Vector3.UP,ship.rotation.y)
	steer(heading*Vector3(input.x*13,0,input.y*23),input,delta)
	ship.position = (ship.position+speed*delta).limit_length(220)
	chase.fov = lerpf(chase.fov,65+speed.length()*0.42,1-exp(-delta*4))
	update_camera()
	hud.text = "STARFALL    /    System %d     •     %d/3 beacons" % [first/3,restored.size()]
	hint.text = "WASD  Fly to a planet     Mouse  Turn     Shift  Brake     J  Return     N  New system"
	for i in orbit.planets.size():
		var body := orbit.planets[i]
		body.rotation.y += delta*0.08
		if ship.position.distance_to(body.position) < body.scale.x*0.5+10:
			world_seed = orbit.seeds[i]
			generate()
			return
