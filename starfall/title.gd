extends Control

const SAVE := "user://starfall.cfg"
const AMBER := Color("ffbf32")
const CREAM := Color("fff3cf")


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var buttons := get_parent()
	var saved := ConfigFile.new()
	var resume := saved.load(SAVE) == OK
	buttons.get_node("Expedition").text = "CONTINUE" if resume else "START EXPEDITION"
	if resume:
		var reset := Button.new()
		reset.text = "NEW EXPEDITION"
		reset.position = Vector2(100,790)
		reset.size = Vector2(420,58)
		reset.alignment = HORIZONTAL_ALIGNMENT_LEFT
		reset.add_theme_font_size_override("font_size",30)
		buttons.add_child(reset)
		var confirm := ConfirmationDialog.new()
		confirm.title = "New expedition"
		confirm.dialog_text = "Replace the saved expedition and start on a new planet?"
		reset.add_child(confirm)
		var error := AcceptDialog.new()
		error.title = "New expedition"
		error.dialog_text = "The saved expedition could not be removed. Please try again."
		reset.add_child(error)
		reset.pressed.connect(func(): confirm.popup_centered())
		confirm.confirmed.connect(func():
			if DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE)) == OK:
				buttons.get_node("Expedition").pressed.emit()
			else:
				error.popup_centered()
		)
	for item in buttons.get_children():
		if item is Button:
			item.add_theme_color_override("font_focus_color",AMBER)
			item.add_theme_color_override("font_hover_color",AMBER)
			item.add_theme_color_override("font_color",CREAM)


func _draw() -> void:
	var font := get_theme_default_font()
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-0.18,1),Vector2(110,192)))
	draw_string(font,Vector2(0,8),"STARFALL",HORIZONTAL_ALIGNMENT_LEFT,-1,128,Color("e54c29"))
	draw_string(font,Vector2.ZERO,"STARFALL",HORIZONTAL_ALIGNMENT_LEFT,-1,128,CREAM)
	draw_colored_polygon([Vector2(0,25),Vector2(630,25),Vector2(0,33)],AMBER)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_string(font,Vector2(108,270),"R E L I G H T   T H E   S T A R   L A N E S",HORIZONTAL_ALIGNMENT_LEFT,-1,24,AMBER)
