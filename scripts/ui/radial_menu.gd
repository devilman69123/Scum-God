extends Control

var center: Vector2 = Vector2.ZERO
var radius: float = 90.0
var buttons: Array = []
var tool_manager: Node2D
var visible_menu: bool = false
var selected_index: int = -1

const QUICK_TOOL_INDICES: Array = [0, 1, 2, 4, 5, 9, 14, 15]

signal tool_selected(index: int)

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(tm: Node2D, _tool_names: Array) -> void:
	tool_manager = tm
	buttons.clear()
	for idx in QUICK_TOOL_INDICES:
		if idx < tm.tools.size():
			var tool: GodTool = tm.tools[idx]
			buttons.append({"name": tool.name, "angle": 0.0, "tool_index": idx})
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
	# WorldBox-style golden ring menu
	draw_circle(center, radius + 14, Color(0, 0, 0, 0.75))
	draw_arc(center, radius + 4, 0, TAU, 64, Color("#5c4030"), 4.0)
	draw_arc(center, radius, 0, TAU, 64, Color("#e8c048"), 2.0)

	for i in buttons.size():
		var btn: Dictionary = buttons[i]
		var angle: float = btn["angle"]
		var btn_pos := center + Vector2(cos(angle), sin(angle)) * radius * 0.62
		var btn_radius := 28.0
		var color := Color("#3d2c1e") if i != selected_index else Color("#6b4c28")
		draw_circle(btn_pos, btn_radius, color)
		draw_arc(btn_pos, btn_radius, 0, TAU, 24, Color("#8a6848"), 2.0)
		var label: String = btn["name"]
		if label.length() > 8:
			label = label.substr(0, 7) + "…"
		draw_string(ThemeDB.fallback_font, btn_pos - Vector2(22, -4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f0e4c8"))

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
		var btn_pos := center + Vector2(cos(angle), sin(angle)) * radius * 0.62
		if pos.distance_to(btn_pos) < 32.0:
			selected_index = i
			var tool_index: int = btn.get("tool_index", i)
			tool_selected.emit(tool_index)
			if tool_manager:
				tool_manager.select_tool(tool_index)
			return
