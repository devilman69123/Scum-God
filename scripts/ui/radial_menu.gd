extends Control

var center: Vector2 = Vector2.ZERO
var radius: float = 90.0
var buttons: Array = []
var tool_manager: Node2D
var visible_menu: bool = false
var selected_index: int = -1

const QUICK_TOOL_INDICES: Array = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]

signal tool_selected(index: int)
signal menu_closed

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
	menu_closed.emit()

func _draw() -> void:
	if not visible_menu:
		return
	draw_circle(center, radius + 14, Color(0, 0, 0, 0.78))
	draw_arc(center, radius + 4, 0, TAU, 64, Color("#4a3525"), 4.0)
	draw_arc(center, radius, 0, TAU, 64, Color("#e8b830"), 2.5)

	for i in buttons.size():
		var btn: Dictionary = buttons[i]
		var angle: float = btn["angle"]
		var btn_pos := center + Vector2(cos(angle), sin(angle)) * radius * 0.62
		var btn_radius := 22.0
		var tool_index: int = btn.get("tool_index", i)
		var selected := i == selected_index
		var bg := Color("#6b4c28") if selected else Color("#3a2818")
		draw_circle(btn_pos, btn_radius, bg)
		draw_arc(btn_pos, btn_radius, 0, TAU, 24, Color("#e8b830") if selected else Color("#6b4c35"), 2.5)
		var icon_tex: Texture2D = ToolIcons.get_tool_icon(tool_index)
		if icon_tex:
			var icon_size := 20.0
			var icon_rect := Rect2(btn_pos - Vector2(icon_size / 2.0, icon_size / 2.0), Vector2(icon_size, icon_size))
			draw_texture_rect(icon_tex, icon_rect, false)

func _gui_input(event: InputEvent) -> void:
	if not visible_menu:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed:
			_check_selection(st.position)
			hide_menu()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_check_selection(mb.position)
			hide_menu()
			get_viewport().set_input_as_handled()

func _check_selection(pos: Vector2) -> void:
	for i in buttons.size():
		var btn: Dictionary = buttons[i]
		var angle: float = btn["angle"]
		var btn_pos := center + Vector2(cos(angle), sin(angle)) * radius * 0.62
		if pos.distance_to(btn_pos) < 28.0:
			selected_index = i
			var tool_index: int = btn.get("tool_index", i)
			tool_selected.emit(tool_index)
			return
