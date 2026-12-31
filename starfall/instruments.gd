extends Control

const ICE := Color("67fff2")
const GOLD := Color("ffcf54")
const INK := Color("101831ec")
var game
var font := ThemeDB.fallback_font


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func caption(point: Vector2, message: String, tint: Color, pixels := 25) -> void:
	var width := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	draw_string(font,point+Vector2(-width/2,0),message,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,tint)


func marker(target: Vector3, title: String, tint: Color) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var local := cam.to_local(target)
	var at := cam.unproject_position(target)
	if local.z >= -0.1:
		at = Vector2(size.x if local.x > 0 else 0,size.y*0.54)
	var anchor := at.clamp(Vector2(142,182),size-Vector2(142,160))
	var off := at.distance_to(anchor)>5
	var dir := (at-anchor).normalized() if off else Vector2.DOWN
	var side := dir.orthogonal()
	draw_colored_polygon([anchor+dir*14,anchor-dir*10+side*12,anchor-dir*10-side*12],tint)
	if title:
		var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+24
		draw_rect(Rect2(anchor-Vector2(width/2,57),Vector2(width,36)),INK)
		caption(anchor-Vector2(0,31),title,tint,23)


func _draw() -> void:
	if not game or not game.world or game.town.room or game.town.active:
		return
	if game.won:
		draw_rect(Rect2(Vector2.ZERO,size),Color("090e29dc"))
		caption(size/2-Vector2(0,104),"P I P    /    T R A N S M I S S I O N",ICE,26)
		caption(size/2,"STARFALL",GOLD,96)
		caption(size/2+Vector2(0,64),"All three beacons are online. The star lanes are open!",Color.WHITE,34)
		caption(size/2+Vector2(0,158),"ENTER   Keep exploring        ESC   Main menu",ICE)
		return
	if game.orbit:
		for i in 3:
			var planet = game.orbit.planets[i]
			var id: int = game.orbit.seeds[i]
			var label: String = game.Orbit.planet_name(id)
			label += "  /  " + str(game.Landscape.THEMES[id%3][0])
			if game.restored.has(posmod(id,3)):
				label += "  OK"
			marker(planet.position+Vector3.UP*planet.scale.x*0.45,label,ICE if game.restored.has(posmod(id,3)) else GOLD)
		return
	var pos: Vector3 = game.ship.position if game.flying else game.player.position
	var offset: Vector2 = game.world.city_offset(Vector2(pos.x,pos.z))
	var city := Vector3(pos.x-offset.x,3,pos.z-offset.y)
	var task := "Light the beacon on foot"
	if game.restored.has(posmod(game.world_seed,3)):
		task = "Beacon online   /   Board and press J for orbit"
	elif game.guards:
		task = "Clear the sentries   /   %d left" % game.guards
		if not game.flying:
			for bot in game.patrol.get_children():
				if not bot.dead:
					var title := "WARDEN  %d" % bot.health if bot.name == "Warden" else ""
					marker(bot.position+Vector3.UP*3.8,title,Color("ff6947"))
	if game.flying or not game.guards:
		marker(city,"City   %d m" % offset.length(),GOLD)
	if game.flying and game.guards:
		marker(Vector3.UP*3,"Patrol",Color("ff7353"))
	if not game.flying:
		if game.ship.position.distance_to(pos) > 8:
			marker(game.ship.position+Vector3.UP*2,"Skiff",ICE)
		draw_rect(Rect2(24,96,391,50),INK)
		for i in 6:
			draw_rect(Rect2(39+34*i,111,29,19),ICE if game.shield>i else Color("544461"))
		caption(Vector2(326,130),"Q   READY" if game.pulse == 0 else "Q   %.1f" % game.pulse,GOLD,23)
		if game.grace > 0.9 and game.grace <= 1.2 and game.shield < 6:
			draw_rect(Rect2(Vector2.ZERO,size),Color("ff41132d"))
	var width := font.get_string_size(task,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+38
	draw_rect(Rect2(size.x-width-24,24,width,58),INK)
	caption(Vector2(size.x-width/2-24,62),task,GOLD)
