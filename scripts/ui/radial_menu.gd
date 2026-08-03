extends Control

var center: Vector2 = Vector2.ZERO
var radius: float = 80.0
var buttons: Array = []
var tool_manager: Node2D
var visible_menu: bool = false
var selected_index: int = -1

signal tool_selected(index: int)

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(tm: Node2D, tool_names: Array) -> void:
	tool_manager = tm
	buttons.clear()
	for i in tool_names.size():
		buttons.append({"name": tool_names[i], "angle": 0.0})
	_update_angles()

func _update_angles() -> void:
	if buttons.is_empty():
		return
	var step := TAU / buttons.size()
	for i in buttons.size():
		buttons[i]["angle"] = -PI / 2 + step * i

func show_at(pos: Vector2) -> void:
	center = pos
	visible = true
	visible_menu = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func hide_menu() -> void:
	visible = false
	visible_menu = false
	selected_index = -1
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if not visible_menu:
		return
	# Background circle
	draw_circle(center, radius + 10, Color(0, 0, 0, 0.6))
	draw_arc(center, radius, 0, TAU, 32, Color(0.8, 0.7, 0.4, 0.8), 2.0)

	for i in buttons.size():
		var btn: Dictionary = buttons[i]
		var angle: float = btn["angle"]
		var btn_pos := center + Vector2(cos(angle), sin(angle)) * radius * 0.65
		var btn_radius := 24.0
		var color := Color(0.3, 0.3, 0.4, 0.9) if i != selected_index else Color(0.6, 0.5, 0.2, 0.95)
		draw_circle(btn_pos, btn_radius, color)
		# Label would need a Label node; draw abbreviated text
		var abbrev: String = btn["name"].substr(0, 3)
		draw_string(ThemeDB.fallback_font, btn_pos - Vector2(8, -4), abbrev, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

func _gui_input(event: InputEvent) -> void:
	if not visible_menu:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed:
			_check_selection(st.position)
			hide_menu()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_check_selection(mb.position)
			hide_menu()

func _check_selection(pos: Vector2) -> void:
	for i in buttons.size():
		var btn: Dictionary = buttons[i]
		var angle: float = btn["angle"]
		var btn_pos := center + Vector2(cos(angle), sin(angle)) * radius * 0.65
		if pos.distance_to(btn_pos) < 30.0:
			selected_index = i
			tool_selected.emit(i)
			if tool_manager:
				tool_manager.select_tool(i)
			return
