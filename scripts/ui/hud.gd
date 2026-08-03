extends CanvasLayer

@onready var tool_label: Label = $TopBar/HBox/ToolLabel
@onready var pop_label: Label = $TopBar/HBox/PopLabel
@onready var time_label: Label = $TopBar/HBox/TimeLabel
@onready var brush_radius_slider: HSlider = $BottomBar/HBox/BrushRadius
@onready var brush_strength_slider: HSlider = $BottomBar/HBox/BrushStrength
@onready var pause_btn: Button = $BottomBar/HBox/PauseBtn
@onready var speed_btns: HBoxContainer = $BottomBar/HBox/SpeedBtns
@onready var tool_btns: HBoxContainer = $BottomBar/HBox/ToolBtns
@onready var save_btn: Button = $BottomBar/HBox/SaveBtn
@onready var load_btn: Button = $BottomBar/HBox/LoadBtn
@onready var chronicle_panel: PanelContainer = $ChroniclePanel
@onready var chronicle_text: RichTextLabel = $ChroniclePanel/Margin/VBox/ChronicleText
@onready var chronicle_toggle: Button = $BottomBar/HBox/ChronicleBtn
@onready var inspect_panel: PanelContainer = $InspectPanel
@onready var radial_menu: Control = $RadialMenu
@onready var day_night_overlay: ColorRect = $DayNightOverlay

var god_tool_manager: Node2D
var spawn_manager: Node2D
var world_manager: Node2D
var current_speed_index: int = 1
var _speed_button_refs: Array = []

var _touch_index: int = -1
var _touch_start_pos: Vector2 = Vector2.ZERO
var _touch_start_time: float = 0.0
var _long_press_triggered: bool = false

func _ready() -> void:
	WorldboxTheme.apply_to_hud(self)
	WorldboxTheme.style_slider(brush_radius_slider)
	WorldboxTheme.style_slider(brush_strength_slider)

	brush_radius_slider.value_changed.connect(_on_radius_changed)
	brush_strength_slider.value_changed.connect(_on_strength_changed)
	pause_btn.pressed.connect(_on_pause_pressed)
	save_btn.pressed.connect(_on_save_pressed)
	load_btn.pressed.connect(_on_load_pressed)
	chronicle_toggle.pressed.connect(_on_chronicle_toggle)
	EventBus.tool_changed.connect(_on_tool_changed)
	EventBus.chronicle_entry_added.connect(_on_chronicle_entry)
	EventBus.sim_speed_changed.connect(_on_speed_changed)
	EventBus.sim_paused.connect(_on_sim_paused)

	_setup_speed_buttons()

func setup(gtm: Node2D, sm: Node2D, wm: Node2D) -> void:
	god_tool_manager = gtm
	spawn_manager = sm
	world_manager = wm
	inspect_panel.setup(wm, sm)
	_setup_tool_buttons()

	var tool_names: Array = []
	for tool in gtm.tools:
		tool_names.append(tool.name)
	radial_menu.setup(gtm, tool_names)
	radial_menu.tool_selected.connect(_on_radial_tool_selected)

func _setup_speed_buttons() -> void:
	var labels := ["⏸", "1×", "3×", "10×"]
	for i in labels.size():
		var btn := Button.new()
		btn.text = labels[i]
		btn.custom_minimum_size = Vector2(40, 30)
		btn.pressed.connect(_on_speed_button_pressed.bind(i))
		WorldboxTheme.style_button(btn)
		speed_btns.add_child(btn)
		_speed_button_refs.append(btn)
	_update_speed_button_styles()

func _setup_tool_buttons() -> void:
	if god_tool_manager == null:
		return
	var quick_tools := [0, 1, 4, 5, 9, 10, 11]  # raise, lower, human, animal, hut, farm, granary
	for idx in quick_tools:
		if idx < god_tool_manager.tools.size():
			var tool: GodTool = god_tool_manager.tools[idx]
			var btn := Button.new()
			btn.text = tool.name.substr(0, 4)
			btn.custom_minimum_size = Vector2(50, 30)
			btn.pressed.connect(_on_quick_tool_pressed.bind(idx))
			WorldboxTheme.style_button(btn)
			tool_btns.add_child(btn)

func _process(_delta: float) -> void:
	if spawn_manager:
		pop_label.text = "👥 %d" % spawn_manager.get_human_count()
	if TimeManager:
		time_label.text = TimeManager.get_time_label()

	if day_night_overlay and TimeManager:
		var factor := 1.0 - TimeManager.get_day_night_factor()
		day_night_overlay.color = Color(0.06, 0.04, 0.14, factor * 0.22)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touch_index = st.index
			_touch_start_pos = st.position
			_touch_start_time = Time.get_ticks_msec() / 1000.0
			_long_press_triggered = false
		else:
			if st.index == _touch_index:
				_touch_index = -1
				_long_press_triggered = false
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			if sd.position.distance_to(_touch_start_pos) >= GameConfig.TOUCH_DRAG_THRESHOLD:
				_touch_index = -1

func _physics_process(_delta: float) -> void:
	if _touch_index < 0 or _long_press_triggered:
		return
	var elapsed := Time.get_ticks_msec() / 1000.0 - _touch_start_time
	if elapsed >= GameConfig.TOUCH_LONG_PRESS:
		_long_press_triggered = true
		radial_menu.show_at(_touch_start_pos)
		if god_tool_manager:
			god_tool_manager.notify_radial_menu_opened()

func _on_radius_changed(value: float) -> void:
	if god_tool_manager:
		god_tool_manager.set_brush_radius(value)

func _on_strength_changed(value: float) -> void:
	if god_tool_manager:
		god_tool_manager.set_brush_strength(value)

func _on_pause_pressed() -> void:
	if spawn_manager == null:
		return
	var new_paused: bool = not spawn_manager.paused
	_set_paused(new_paused)
	if not new_paused and current_speed_index == 0:
		_set_speed_index(1)

func _on_speed_button_pressed(index: int) -> void:
	_set_speed_index(index)

func _set_speed_index(index: int) -> void:
	current_speed_index = index
	if spawn_manager:
		spawn_manager.set_sim_speed_index(index)
	if index == 0:
		_set_paused(true)
	else:
		_set_paused(false)
	_update_speed_button_styles()

func _set_paused(paused: bool) -> void:
	if spawn_manager:
		spawn_manager.set_paused(paused)
	EventBus.sim_paused.emit(paused)
	pause_btn.text = "▶" if paused else "⏸"

func _on_sim_paused(paused: bool) -> void:
	pause_btn.text = "▶" if paused else "⏸"
	_update_speed_button_styles()

func _on_speed_changed(_speed: float) -> void:
	_update_speed_button_styles()

func _update_speed_button_styles() -> void:
	for i in _speed_button_refs.size():
		var btn: Button = _speed_button_refs[i]
		btn.modulate = Color(1.3, 1.15, 0.7) if i == current_speed_index else Color.WHITE

func _on_quick_tool_pressed(index: int) -> void:
	if god_tool_manager:
		god_tool_manager.select_tool(index)

func _on_radial_tool_selected(index: int) -> void:
	if god_tool_manager:
		god_tool_manager.select_tool(index)

func _on_tool_changed(tool_name: String) -> void:
	tool_label.text = "⚡ " + tool_name

func _on_save_pressed() -> void:
	SaveManager.save_game()

func _on_load_pressed() -> void:
	SaveManager.load_game()

func _on_chronicle_toggle() -> void:
	chronicle_panel.visible = not chronicle_panel.visible
	if chronicle_panel.visible:
		_refresh_chronicle()

func _on_chronicle_entry(_year: int, _text: String) -> void:
	if chronicle_panel.visible:
		_refresh_chronicle()

func _refresh_chronicle() -> void:
	var entries := ChronicleManager.get_recent(20)
	chronicle_text.text = "\n".join(entries)
