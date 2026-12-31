extends RefCounted

const Resident := preload("res://starfall/resident.gd")
const Interior := preload("res://starfall/interior.gd")
const JOBS := ["Porter","Surveyor","Gardener"]
const TIPS := [
	"Need a ride? Press R on open ground to recall your skiff.",
	"Fly through a relay ring to boost. Collect its cell on foot below.",
	"Clear the patrol, then walk up to the gold star to restore the city.",
]
const ROOMS := ["Conservatory","Workshop","Observatory"]
var room: Interior
var outside: Vector3
var facing: Vector3
var pitch: float
var active := false
var speaker: Resident
var message := ""
var spent := 0
var met := {}
var upgrades := {}


func load_planet(game) -> void:
	var key := str(game.world_seed)
	spent = game.checkpoint.get_value("spent",key,0)
	met = game.checkpoint.get_value("contacts",key,{})
	upgrades = game.checkpoint.get_value("run","upgrades",{})


func save(game) -> void:
	var key := str(game.world_seed)
	game.checkpoint.set_value("spent",key,spent)
	game.checkpoint.set_value("contacts",key,met)
	game.checkpoint.set_value("run","upgrades",upgrades)


func balance(game) -> int:
	return game.world.collected.size()+met.size()-spent


func nearest(game) -> Node3D:
	var p: Vector3 = game.player.position
	var offset: Vector2 = game.world.city_offset(Vector2(p.x,p.z))
	if offset.length() > 26 or absf(p.y) > 2.5:
		return null
	var key := Vector2i((Vector2(p.x,p.z)-offset)/game.Landscape.SIZE)
	var tile: Node3D = game.world.tiles.get(key)
	if not tile:
		return null
	var best: Node3D
	var score := 2.1
	for node in tile.get_children():
		if not (node is Resident or node.has_meta("venue")):
			continue
		var distance := p.distance_to(node.position)
		if node.get_meta("venue","") == "Market":
			distance -= 1.55
		if distance < score:
			score = distance
			best = node
	return best


func near_counter(p: Vector3) -> bool:
	return p.z < -1.1 and p.z > -5 and absf(p.x) < 3.2


func prompt(game) -> String:
	if room:
		var p := room.to_local(game.player.position)
		if p.z > 5:
			return "F  Return to street"
		if near_counter(p):
			return "F  Shop at the counter"
		return "%s    /    Shop at the lit counter    /    Exit through the cyan door" % ROOMS[game.world_seed%3]
	var target := nearest(game)
	if target is Resident:
		return "F  Talk to "+JOBS[target.occupation]
	if target:
		return "F  Browse market" if target.get_meta("venue") == "Market" else "F  Enter "+ROOMS[game.world_seed%3]
	return ""


func interact(game) -> void:
	if room:
		var p := room.to_local(game.player.position)
		if p.z > 5:
			game.player.position = outside
			game.player.initial_position = outside
			game.player.player_input.camera_base.rotation = facing
			game.player.player_input.camera_rot.rotation.x = pitch
			game.player.velocity = Vector3.ZERO
			room.queue_free()
			room = null
			game.grace = 2
			return
		if not near_counter(p):
			return
	else:
		var target := nearest(game)
		if not target:
			return
		if target is Resident:
			speaker = target
			speaker.set_process(false)
			var toward: Vector3 = game.player.position-speaker.position
			speaker.rotation.y = atan2(toward.x,toward.z)
			var job := speaker.occupation
			message = JOBS[job]+"   /   "+TIPS[job]
			if not met.has(job):
				met[job] = true
				message += "\nFirst introduction   +1 cell"
				game.save_run()
		elif target.get_meta("venue") == "Entrance":
			outside = game.player.position
			facing = game.player.player_input.camera_base.rotation
			pitch = game.player.player_input.camera_rot.rotation.x
			room = Interior.new()
			game.add_child(room)
			room.position = Vector3(outside.x,100,outside.z)
			room.build(game.world.theme,game.world_seed%3)
			game.player.position = room.position+Vector3(0,0.2,3)
			game.player.orientation.basis = Basis(Vector3.UP,PI)
			game.player.initial_position = game.player.position
			game.player.velocity = Vector3.ZERO
			game.player.player_input.camera_base.rotation = Vector3(0,PI,0)
			game.player.player_input.camera_rot.rotation.x = -0.12
			return
	active = true
	game.player.process_mode = Node.PROCESS_MODE_DISABLED
	game.patrol.process_mode = Node.PROCESS_MODE_DISABLED
	draw_menu(game)


func draw_menu(game) -> void:
	game.hud.text = "%s    /    %d %s" % [game.world.theme[0],balance(game),"cell" if balance(game) == 1 else "cells"]
	if speaker:
		game.hint.text = message+"\nF  Goodbye"
		return
	var pulse := "Installed" if upgrades.has(2) else "2 cells"
	var rifle := "Installed" if upgrades.has(3) else "3 cells"
	game.hint.text = "OUTFITTER   /   %d cells    •    F  Close\n1  Shield refill  ·  1 cell     2  Faster pulse  ·  %s     3  Rapid fire  ·  %s\n%s" % [balance(game),pulse,rifle,message]


func input(game, key: Key) -> void:
	if key in [KEY_F,KEY_ESCAPE]:
		if speaker:
			speaker.set_process(true)
			speaker = null
		active = false
		message = ""
		game.player.process_mode = Node.PROCESS_MODE_INHERIT
		game.notice = 0
		return
	if speaker or key not in [KEY_1,KEY_2,KEY_3]:
		return
	var price := int(key)-int(KEY_1)+1
	if upgrades.has(price):
		message = "Already installed"
	elif price == 1 and game.shield == 6:
		message = "Shield already full"
	elif balance(game) < price:
		message = "Collect a relay cell or introduce yourself to a new resident."
	else:
		spent += price
		if price == 1:
			game.shield = 6
		else:
			upgrades[price] = true
			game.update_rifle()
		message = ["","Shield restored","Pulse recharge reduced to 3 seconds","Rifle cooldown reduced"][price]
		game.save_run()
	draw_menu(game)
