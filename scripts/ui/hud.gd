extends CanvasLayer

@onready var top_bar: PanelContainer = $TopBar
@onready var top_safe_margin: MarginContainer = $TopBar/TopSafeMargin
@onready var tool_label: Label = $TopBar/TopSafeMargin/HBox/ToolLabel
@onready var pop_label: Label = $TopBar/TopSafeMargin/HBox/PopLabel
@onready var time_label: Label = $TopBar/TopSafeMargin/HBox/TimeLabel
@onready var bottom_bar: PanelContainer = $BottomBar
@onready var bottom_safe_margin: MarginContainer = $BottomBar/BottomSafeMargin
@onready var tool_scroll: ScrollContainer = $BottomBar/BottomSafeMargin/VBox/ToolScroll
@onready var brush_radius_slider: HSlider = $BottomBar/BottomSafeMargin/VBox/SliderRow/BrushRadius
@onready var brush_strength_slider: HSlider = $BottomBar/BottomSafeMargin/VBox/SliderRow/BrushStrength
@onready var pause_btn: Button = $BottomBar/BottomSafeMargin/VBox/PrimaryRow/PauseBtn
@onready var speed_btns: HBoxContainer = $BottomBar/BottomSafeMargin/VBox/PrimaryRow/SpeedBtns
@onready var tool_btns: HBoxContainer = $BottomBar/BottomSafeMargin/VBox/ToolScroll/ToolBtns
@onready var save_btn: Button = $BottomBar/BottomSafeMargin/VBox/PrimaryRow/SaveBtn
@onready var load_btn: Button = $BottomBar/BottomSafeMargin/VBox/PrimaryRow/LoadBtn
@onready var chronicle_panel: PanelContainer = $ChroniclePanel
@onready var chronicle_text: RichTextLabel = $ChroniclePanel/Margin/VBox/ChronicleText
@onready var chronicle_toggle: Button = $BottomBar/BottomSafeMargin/VBox/PrimaryRow/ChronicleBtn
@onready var inspect_panel: PanelContainer = $InspectPanel
@onready var radial_menu: Control = $RadialMenu
@onready var day_night_overlay: ColorRect = $DayNightOverlay

var god_tool_manager: Node2D
var spawn_manager: Node2D
var world_manager: Node2D
var game_camera: Camera2D
var current_speed_index: int = 1
var _speed_button_refs: Array = []
var _layout_mode: ScreenLayout.LayoutMode = ScreenLayout.LayoutMode.PHONE_PORTRAIT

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

	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_setup_speed_buttons()
	call_deferred("apply_responsive_layout")

func setup(gtm: Node2D, sm: Node2D, wm: Node2D, camera: Camera2D = null) -> void:
	god_tool_manager = gtm
	spawn_manager = sm
	world_manager = wm
	game_camera = camera
	inspect_panel.setup(wm, sm)
	_setup_tool_buttons()

	var tool_names: Array = []
	for tool in gtm.tools:
		tool_names.append(tool.name)
	radial_menu.setup(gtm, tool_names)
	radial_menu.tool_selected.connect(_on_radial_tool_selected)
	apply_responsive_layout()

func apply_responsive_layout() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0 or vp_size.y <= 0:
		return

	_layout_mode = ScreenLayout.get_mode(vp_size)
	var insets: Dictionary = ScreenLayout.get_safe_margin_insets(get_viewport())
	var font_size: int = ScreenLayout.get_font_size(_layout_mode)
	var top_h: float = ScreenLayout.get_top_bar_height(_layout_mode)
	var bottom_h: float = ScreenLayout.get_bottom_bar_height(_layout_mode)
	var compact: bool = ScreenLayout.is_compact(_layout_mode)

	_apply_margin_container(top_safe_margin, insets, true, false)
	_apply_margin_container(bottom_safe_margin, insets, false, true)

	top_bar.offset_bottom = top_h + float(insets["top"])
	bottom_bar.offset_top = -bottom_h - float(insets["bottom"])

	tool_scroll.visible = not compact
	if compact:
		tool_label.tooltip_text = "Long-press the map for god tools"

	for label in [tool_label, pop_label, time_label]:
		label.add_theme_font_size_override("font_size", font_size)

	var chronicle_w: float = ScreenLayout.get_chronicle_width(vp_size)
	chronicle_panel.offset_left = -chronicle_w - float(insets["right"])
	chronicle_panel.offset_top = top_h + float(insets["top"]) + 4.0
	chronicle_panel.offset_bottom = -(bottom_h + float(insets["bottom"]) + 4.0)

	var inspect_w: float = minf(240.0, vp_size.x * 0.55)
	inspect_panel.position = Vector2(
		float(insets["left"]) + 4.0,
		top_h + float(insets["top"]) + 4.0
	)
	inspect_panel.size = Vector2(inspect_w, minf(200.0, vp_size.y * 0.28))

	if game_camera and game_camera.has_method("apply_viewport_fit"):
		game_camera.apply_viewport_fit()

func _apply_margin_container(mc: MarginContainer, insets: Dictionary, top: bool, bottom: bool) -> void:
	mc.add_theme_constant_override("margin_left", insets["left"])
	mc.add_theme_constant_override("margin_right", insets["right"])
	if top:
		mc.add_theme_constant_override("margin_top", insets["top"])
	if bottom:
		mc.add_theme_constant_override("margin_bottom", insets["bottom"])

func _on_viewport_size_changed() -> void:
	apply_responsive_layout()

func _setup_speed_buttons() -> void:
	var labels := ["⏸", "1×", "3×", "10×"]
	for i in labels.size():
		var btn := Button.new()
		btn.text = labels[i]
		btn.custom_minimum_size = Vector2(36, 32)
		btn.pressed.connect(_on_speed_button_pressed.bind(i))
		WorldboxTheme.style_button(btn)
		speed_btns.add_child(btn)
		_speed_button_refs.append(btn)
	_update_speed_button_styles()

func _setup_tool_buttons() -> void:
	if god_tool_manager == null:
		return
	for child in tool_btns.get_children():
		child.queue_free()
	var quick_tools := [0, 1, 4, 5, 9, 10, 11]
	for idx in quick_tools:
		if idx < god_tool_manager.tools.size():
			var tool: GodTool = god_tool_manager.tools[idx]
			var btn := Button.new()
			btn.text = tool.name.substr(0, 4)
			btn.custom_minimum_size = Vector2(44, 30)
			btn.pressed.connect(_on_quick_tool_pressed.bind(idx))
			WorldboxTheme.style_button(btn)
			tool_btns.add_child(btn)

func _process(_delta: float) -> void:
	if spawn_manager:
		pop_label.text = "👥 %d" % spawn_manager.get_human_count()
	if TimeManager:
		var time_text: String = TimeManager.get_time_label()
		if ScreenLayout.is_compact(_layout_mode) and time_text.length() > 22:
			time_text = time_text.replace("Year ", "Y").replace(", Day ", " D")
		time_label.text = time_text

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

func get_layout_mode() -> ScreenLayout.LayoutMode:
	return _layout_mode
