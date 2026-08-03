extends CanvasLayer

@onready var tool_label: Label = $TopBar/ToolLabel
@onready var pop_label: Label = $TopBar/PopLabel
@onready var time_label: Label = $TopBar/TimeLabel
@onready var brush_radius_slider: HSlider = $BottomBar/BrushRadius
@onready var brush_strength_slider: HSlider = $BottomBar/BrushStrength
@onready var pause_btn: Button = $BottomBar/PauseBtn
@onready var speed_btns: HBoxContainer = $BottomBar/SpeedBtns
@onready var tool_btns: HBoxContainer = $BottomBar/ToolBtns
@onready var save_btn: Button = $BottomBar/SaveBtn
@onready var load_btn: Button = $BottomBar/LoadBtn
@onready var chronicle_panel: PanelContainer = $ChroniclePanel
@onready var chronicle_text: RichTextLabel = $ChroniclePanel/Margin/VBox/ChronicleText
@onready var chronicle_toggle: Button = $BottomBar/ChronicleBtn
@onready var inspect_panel: PanelContainer = $InspectPanel
@onready var radial_menu: Control = $RadialMenu
@onready var day_night_overlay: ColorRect = $DayNightOverlay

var god_tool_manager: Node2D
var spawn_manager: Node2D
var world_manager: Node2D
var current_speed_index: int = 1
var long_press_timer: float = 0.0
var long_press_pos: Vector2 = Vector2.ZERO
const LONG_PRESS_TIME: float = 0.5

func _ready() -> void:
	brush_radius_slider.value_changed.connect(_on_radius_changed)
	brush_strength_slider.value_changed.connect(_on_strength_changed)
	pause_btn.pressed.connect(_on_pause_pressed)
	save_btn.pressed.connect(_on_save_pressed)
	load_btn.pressed.connect(_on_load_pressed)
	chronicle_toggle.pressed.connect(_on_chronicle_toggle)
	EventBus.tool_changed.connect(_on_tool_changed)
	EventBus.chronicle_entry_added.connect(_on_chronicle_entry)
	EventBus.sim_speed_changed.connect(_on_speed_changed)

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
		speed_btns.add_child(btn)

func _setup_tool_buttons() -> void:
	if god_tool_manager == null:
		return
	var quick_tools := [0, 1, 4, 9, 14]  # raise, lower, human, animal, hut
	for idx in quick_tools:
		if idx < god_tool_manager.tools.size():
			var tool: GodTool = god_tool_manager.tools[idx]
			var btn := Button.new()
			btn.text = tool.name.substr(0, 4)
			btn.custom_minimum_size = Vector2(50, 30)
			btn.pressed.connect(_on_quick_tool_pressed.bind(idx))
			tool_btns.add_child(btn)

func _process(delta: float) -> void:
	if spawn_manager:
		pop_label.text = "Pop: %d" % spawn_manager.get_human_count()
	if TimeManager:
		time_label.text = TimeManager.get_time_label()

	# Day/night overlay
	if day_night_overlay and TimeManager:
		var factor := 1.0 - TimeManager.get_day_night_factor()
		day_night_overlay.color = Color(0.05, 0.05, 0.2, factor * 0.4)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			long_press_timer = 0.0
			long_press_pos = st.position
		else:
			long_press_timer = 0.0

	if event is InputEventScreenDrag:
		long_press_timer = 0.0

func _physics_process(delta: float) -> void:
	if long_press_timer >= 0.0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) == false:
		if Input.get_connected_joypads().size() > 0 or DisplayServer.is_touchscreen_available():
			long_press_timer += delta
			if long_press_timer >= LONG_PRESS_TIME:
				radial_menu.show_at(long_press_pos)
				long_press_timer = -1.0

func _on_radius_changed(value: float) -> void:
	if god_tool_manager:
		god_tool_manager.set_brush_radius(value)

func _on_strength_changed(value: float) -> void:
	if god_tool_manager:
		god_tool_manager.set_brush_strength(value)

func _on_pause_pressed() -> void:
	if spawn_manager:
		var new_paused: bool = not spawn_manager.paused
		spawn_manager.set_paused(new_paused)
		EventBus.sim_paused.emit(new_paused)
		pause_btn.text = "▶" if new_paused else "⏸"

func _on_speed_button_pressed(index: int) -> void:
	current_speed_index = index
	if spawn_manager:
		spawn_manager.set_sim_speed_index(index)
	if index == 0:
		spawn_manager.set_paused(true)
		EventBus.sim_paused.emit(true)
		pause_btn.text = "▶"
	else:
		spawn_manager.set_paused(false)
		EventBus.sim_paused.emit(false)
		pause_btn.text = "⏸"

func _on_quick_tool_pressed(index: int) -> void:
	if god_tool_manager:
		god_tool_manager.select_tool(index)

func _on_radial_tool_selected(index: int) -> void:
	if god_tool_manager:
		god_tool_manager.select_tool(index)

func _on_tool_changed(tool_name: String) -> void:
	tool_label.text = "Tool: " + tool_name

func _on_save_pressed() -> void:
	SaveManager.save_game()

func _on_load_pressed() -> void:
	SaveManager.load_game()

func _on_chronicle_toggle() -> void:
	chronicle_panel.visible = not chronicle_panel.visible
	if chronicle_panel.visible:
		_refresh_chronicle()

func _on_chronicle_entry(_year: int, text: String) -> void:
	if chronicle_panel.visible:
		_refresh_chronicle()

func _refresh_chronicle() -> void:
	var entries := ChronicleManager.get_recent(20)
	chronicle_text.text = "\n".join(entries)

func _on_speed_changed(speed: float) -> void:
	pass
