extends CanvasLayer

const CATEGORIES := [
	{"name": "Main", "tools": []},
	{"name": "Terrain", "tools": [0, 1, 2, 3]},
	{"name": "Life", "tools": [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]},
	{"name": "Build", "tools": []},
]

const MAIN_ACTIONS := [
	{"id": "save", "icon": "save"},
	{"id": "load", "icon": "load"},
	{"id": "menu", "icon": "editor"},
	{"id": "chronicle", "icon": "chronicle"},
	{"id": "diplomacy", "icon": "diplomacy"},
	{"id": "auto", "icon": "auto"},
	{"id": "editor", "icon": "editor"},
]

const SPEED_LABELS := ["⏸", "1×", "3×", "10×"]

@onready var left_dock: PanelContainer = $LeftDock
@onready var left_margin: MarginContainer = $LeftDock/Margin
@onready var category_tabs: VBoxContainer = $LeftDock/Margin/HBox/CategoryTabs
@onready var power_scroll: ScrollContainer = $LeftDock/Margin/HBox/PowerScroll
@onready var power_grid: HBoxContainer = $LeftDock/Margin/HBox/PowerScroll/PowerGrid
@onready var top_info: PanelContainer = $TopInfo
@onready var tool_label: Label = $TopInfo/Margin/HBox/ToolLabel
@onready var pop_label: Label = $TopInfo/Margin/HBox/PopLabel
@onready var time_label: Label = $TopInfo/Margin/HBox/TimeLabel
@onready var time_dock: PanelContainer = $TimeDock
@onready var pause_btn: TextureButton = $TimeDock/Margin/HBox/PauseBtn
@onready var speed_btn: TextureButton = $TimeDock/Margin/HBox/SpeedBtn
@onready var speed_label: Label = $TimeDock/Margin/HBox/SpeedLabel
@onready var brush_panel: PanelContainer = $BrushPanel
@onready var brush_radius_slider: HSlider = $BrushPanel/Margin/VBox/BrushRadius
@onready var brush_strength_slider: HSlider = $BrushPanel/Margin/VBox/BrushStrength
@onready var chronicle_panel: PanelContainer = $ChroniclePanel
@onready var diplomacy_panel: PanelContainer = $DiplomacyPanel
@onready var editor_panel: PanelContainer = $EditorPanel
@onready var village_management_panel: PanelContainer = $VillageManagementPanel
@onready var chronicle_text: RichTextLabel = $ChroniclePanel/Margin/VBox/ChronicleText
@onready var inspect_panel: PanelContainer = $InspectPanel
@onready var radial_menu: Control = $RadialMenu
@onready var day_night_overlay: ColorRect = $DayNightOverlay

var god_tool_manager: Node2D
var spawn_manager: Node2D
var world_manager: Node2D
var village_manager: Node
var game_camera: Camera2D
var current_speed_index: int = 1
var _layout_mode: ScreenLayout.LayoutMode = ScreenLayout.LayoutMode.PHONE_PORTRAIT
var _current_category: int = 1
var _selected_tool_index: int = 0
var _category_tab_refs: Array = []
var _power_btn_refs: Dictionary = {}
var _icon_btn_size: int = 40
var _last_camera_layout_mode: int = -1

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
	speed_btn.pressed.connect(_on_speed_cycle_pressed)
	EventBus.tool_changed.connect(_on_tool_changed)
	EventBus.tool_feedback.connect(_on_tool_feedback)
	EventBus.chronicle_entry_added.connect(_on_chronicle_entry)
	EventBus.sim_speed_changed.connect(_on_speed_changed)
	EventBus.sim_paused.connect(_on_sim_paused)
	EventBus.radial_menu_requested.connect(_on_radial_menu_requested)
	EventBus.game_loaded.connect(_on_game_loaded)
	EventBus.village_hq_clicked.connect(_on_village_hq_clicked)
	EventBus.world_automatic_changed.connect(_on_world_automatic_changed)

	_setup_category_tabs()
	_setup_time_buttons()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	call_deferred("apply_responsive_layout")

func setup(gtm: Node2D, sm: Node2D, wm: Node2D, camera: Camera2D = null, vm: Node = null) -> void:
	god_tool_manager = gtm
	spawn_manager = sm
	world_manager = wm
	game_camera = camera
	village_manager = vm
	if village_manager == null and sm:
		village_manager = sm.village_manager
	inspect_panel.setup(wm, sm, village_manager, editor_panel, village_management_panel)
	if diplomacy_panel and diplomacy_panel.has_method("setup"):
		diplomacy_panel.setup(village_manager)
	if editor_panel and editor_panel.has_method("setup"):
		editor_panel.setup(wm, sm, village_manager)
	if village_management_panel and village_management_panel.has_method("setup"):
		village_management_panel.setup(village_manager)
	_update_world_automatic_label()
	_apply_default_sim_speed()
	_selected_tool_index = gtm.current_tool_index
	_sync_category_for_tool(_selected_tool_index)
	_rebuild_power_grid()

	var tool_names: Array = []
	for tool in gtm.tools:
		tool_names.append(tool.name)
	radial_menu.setup(gtm, tool_names)
	radial_menu.tool_selected.connect(_on_radial_tool_selected)
	if not radial_menu.menu_closed.is_connected(_on_radial_menu_closed):
		radial_menu.menu_closed.connect(_on_radial_menu_closed)
	_update_brush_panel_visibility()
	_update_auto_action_style()
	apply_responsive_layout()

func apply_responsive_layout() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0 or vp_size.y <= 0:
		return

	_layout_mode = ScreenLayout.get_mode(vp_size)
	var insets: Dictionary = ScreenLayout.get_safe_margin_insets(get_viewport())
	var font_size: int = ScreenLayout.get_font_size(_layout_mode)
	var compact: bool = ScreenLayout.is_compact(_layout_mode)
	_icon_btn_size = ScreenLayout.get_icon_button_size(_layout_mode)

	_apply_inner_margin(left_margin, 4)
	_apply_inner_margin($TopInfo/Margin, 6)
	_apply_inner_margin($TimeDock/Margin, 4)
	_apply_inner_margin($BrushPanel/Margin, 6)

	var dock_w: float = ScreenLayout.get_left_dock_width(_layout_mode, not compact)
	left_dock.position = Vector2(float(insets["left"]), float(insets["top"]) + ScreenLayout.get_top_info_height() + 6.0)
	left_dock.size = Vector2(dock_w, vp_size.y - float(insets["top"]) - float(insets["bottom"]) - ScreenLayout.get_top_info_height() - ScreenLayout.get_time_dock_height() - 18.0)

	top_info.position = Vector2(float(insets["left"]) + 4.0, float(insets["top"]) + 4.0)
	top_info.size = Vector2(minf(360.0, vp_size.x * 0.55), ScreenLayout.get_top_info_height())

	var time_w: float = 130.0 if compact else 150.0
	time_dock.position = Vector2(vp_size.x - time_w - float(insets["right"]) - 4.0, vp_size.y - ScreenLayout.get_time_dock_height() - float(insets["bottom"]) - 4.0)
	time_dock.size = Vector2(time_w, ScreenLayout.get_time_dock_height())

	var brush_w: float = minf(180.0, vp_size.x * 0.4)
	brush_panel.position = Vector2(float(insets["left"]) + 4.0, time_dock.position.y - 72.0)
	brush_panel.size = Vector2(brush_w, 68.0)

	power_scroll.visible = (not compact) or _current_category == 0
	if compact:
		tool_label.tooltip_text = "Long-press the map for god tools"

	for label in [tool_label, pop_label, time_label, speed_label]:
		label.add_theme_font_size_override("font_size", font_size)

	var chronicle_w: float = ScreenLayout.get_chronicle_width(vp_size)
	chronicle_panel.offset_left = -chronicle_w - float(insets["right"])
	chronicle_panel.offset_top = ScreenLayout.get_top_info_height() + float(insets["top"]) + 8.0
	chronicle_panel.offset_bottom = -(ScreenLayout.get_time_dock_height() + float(insets["bottom"]) + 8.0)
	if diplomacy_panel:
		diplomacy_panel.offset_left = -chronicle_w - float(insets["right"])
		diplomacy_panel.offset_top = ScreenLayout.get_top_info_height() + float(insets["top"]) + 8.0
		diplomacy_panel.offset_bottom = -(ScreenLayout.get_time_dock_height() + float(insets["bottom"]) + 8.0)
	if editor_panel:
		editor_panel.offset_left = -chronicle_w - float(insets["right"])
		editor_panel.offset_top = ScreenLayout.get_top_info_height() + float(insets["top"]) + 8.0
		editor_panel.offset_bottom = -(ScreenLayout.get_time_dock_height() + float(insets["bottom"]) + 8.0)
	if village_management_panel:
		village_management_panel.offset_left = -chronicle_w - float(insets["right"])
		village_management_panel.offset_top = ScreenLayout.get_top_info_height() + float(insets["top"]) + 8.0
		village_management_panel.offset_bottom = -(ScreenLayout.get_time_dock_height() + float(insets["bottom"]) + 8.0)

	var inspect_w: float = minf(240.0, vp_size.x * 0.55)
	inspect_panel.position = Vector2(float(insets["left"]) + 4.0, top_info.position.y + top_info.size.y + 6.0)
	inspect_panel.size = Vector2(inspect_w, minf(200.0, vp_size.y * 0.28))

	_resize_icon_buttons()
	if game_camera and game_camera.has_method("apply_viewport_fit"):
		var mode_key: int = int(_layout_mode)
		if mode_key != _last_camera_layout_mode:
			_last_camera_layout_mode = mode_key
			game_camera.apply_viewport_fit()

func _apply_inner_margin(mc: MarginContainer, pad: int) -> void:
	mc.add_theme_constant_override("margin_left", pad)
	mc.add_theme_constant_override("margin_right", pad)
	mc.add_theme_constant_override("margin_top", pad)
	mc.add_theme_constant_override("margin_bottom", pad)

func _apply_margin_insets(mc: MarginContainer, insets: Dictionary, left: bool, right: bool, top: bool, bottom: bool) -> void:
	if left:
		mc.add_theme_constant_override("margin_left", insets["left"])
	if right:
		mc.add_theme_constant_override("margin_right", insets["right"])
	if top:
		mc.add_theme_constant_override("margin_top", insets["top"])
	if bottom:
		mc.add_theme_constant_override("margin_bottom", insets["bottom"])

func _setup_category_tabs() -> void:
	for i in CATEGORIES.size():
		var btn := TextureButton.new()
		btn.name = "Cat%d" % i
		btn.custom_minimum_size = Vector2(_icon_btn_size, _icon_btn_size)
		btn.texture_normal = ToolIcons.get_category_icon(i)
		btn.pressed.connect(_on_category_pressed.bind(i))
		WorldboxTheme.style_tab_button(btn, i == _current_category)
		category_tabs.add_child(btn)
		_category_tab_refs.append(btn)

func _setup_time_buttons() -> void:
	pause_btn.texture_normal = ToolIcons.get_ui_icon("pause")
	pause_btn.custom_minimum_size = Vector2(_icon_btn_size, _icon_btn_size)
	WorldboxTheme.style_icon_button(pause_btn)
	speed_btn.texture_normal = ToolIcons.get_ui_icon("speed")
	speed_btn.custom_minimum_size = Vector2(_icon_btn_size, _icon_btn_size)
	WorldboxTheme.style_icon_button(speed_btn)
	speed_label.text = _speed_label_for_index(current_speed_index)

func _speed_label_for_index(index: int) -> String:
	var speeds: Array = GameConfig.sim_speeds
	if index <= 0 or index >= speeds.size():
		return "⏸"
	var speed: float = float(speeds[index])
	if speed <= 0.0:
		return "⏸"
	if is_equal_approx(speed, floor(speed)):
		return "%d×" % int(speed)
	return "%.1f×" % speed

func _setup_power_button(tool_index: int) -> TextureButton:
	var btn := TextureButton.new()
	btn.name = "Tool%d" % tool_index
	btn.custom_minimum_size = Vector2(_icon_btn_size, _icon_btn_size)
	btn.texture_normal = ToolIcons.get_tool_icon(tool_index)
	btn.pressed.connect(_on_power_pressed.bind(tool_index))
	var selected := tool_index == _selected_tool_index
	WorldboxTheme.style_icon_button(btn, selected)
	power_grid.add_child(btn)
	_power_btn_refs[tool_index] = btn
	return btn

func _setup_action_button(action_id: String, icon_id: String) -> TextureButton:
	var btn := TextureButton.new()
	btn.name = action_id.capitalize() + "Btn"
	btn.custom_minimum_size = Vector2(_icon_btn_size, _icon_btn_size)
	btn.texture_normal = ToolIcons.get_ui_icon(icon_id)
	btn.pressed.connect(_on_main_action_pressed.bind(action_id))
	WorldboxTheme.style_icon_button(btn)
	power_grid.add_child(btn)
	return btn

func _rebuild_power_grid() -> void:
	for child in power_grid.get_children():
		child.queue_free()
	_power_btn_refs.clear()

	if _current_category == 0:
		for action in MAIN_ACTIONS:
			_setup_action_button(action["id"], action["icon"])
	else:
		var cat: Dictionary = CATEGORIES[_current_category]
		var tool_list: Array = cat["tools"]
		if _current_category == 3 and god_tool_manager and god_tool_manager.has_method("get_build_tool_indices"):
			tool_list = god_tool_manager.get_build_tool_indices()
		for tool_idx in tool_list:
			if god_tool_manager and tool_idx < god_tool_manager.tools.size():
				_setup_power_button(tool_idx)

func _resize_icon_buttons() -> void:
	var sz := Vector2(_icon_btn_size, _icon_btn_size)
	for btn in _category_tab_refs:
		btn.custom_minimum_size = sz
		WorldboxTheme.style_tab_button(btn, _category_tab_refs.find(btn) == _current_category)
	pause_btn.custom_minimum_size = sz
	speed_btn.custom_minimum_size = sz
	for btn in power_grid.get_children():
		if btn is TextureButton:
			btn.custom_minimum_size = sz

func _update_category_tab_styles() -> void:
	for i in _category_tab_refs.size():
		WorldboxTheme.style_tab_button(_category_tab_refs[i], i == _current_category)

func _update_power_selection_styles() -> void:
	for tool_idx in _power_btn_refs:
		var btn: TextureButton = _power_btn_refs[tool_idx]
		WorldboxTheme.style_icon_button(btn, tool_idx == _selected_tool_index)

func _update_power_scroll_visibility() -> void:
	power_scroll.visible = (not ScreenLayout.is_compact(_layout_mode)) or _current_category == 0

func _sync_category_for_tool(tool_index: int) -> void:
	if god_tool_manager and god_tool_manager.has_method("get_build_tool_indices"):
		if tool_index in god_tool_manager.get_build_tool_indices():
			_current_category = 3
			_update_category_tab_styles()
			return
	for i in range(1, CATEGORIES.size() - 1):
		if tool_index in CATEGORIES[i]["tools"]:
			_current_category = i
			_update_category_tab_styles()
			return
	_current_category = 1
	_update_category_tab_styles()

func _update_brush_panel_visibility() -> void:
	brush_panel.visible = _current_category == 1

func _on_radial_menu_requested(screen_pos: Vector2) -> void:
	radial_menu.show_at(screen_pos)
	if god_tool_manager:
		god_tool_manager.notify_radial_menu_opened()

func _on_radial_menu_closed() -> void:
	if god_tool_manager:
		god_tool_manager.notify_radial_menu_closed()

func _on_category_pressed(index: int) -> void:
	_current_category = index
	_update_category_tab_styles()
	_rebuild_power_grid()
	_update_brush_panel_visibility()
	_update_power_scroll_visibility()

func _on_power_pressed(tool_index: int) -> void:
	if god_tool_manager:
		god_tool_manager.select_tool(tool_index)
	_selected_tool_index = tool_index
	_update_power_selection_styles()

func _apply_default_sim_speed() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings:
		_set_speed_index(settings.default_sim_speed_index)

func _on_main_action_pressed(action_id: String) -> void:
	match action_id:
		"save":
			if SaveManager.save_game():
				tool_label.text = "Saved"
			else:
				tool_label.text = "Save failed"
		"load":
			if not SaveManager.has_save(SaveManager.get_active_slot()):
				tool_label.text = "No save found"
			elif SaveManager.load_game():
				tool_label.text = "Loaded"
			else:
				tool_label.text = "Load failed"
		"menu":
			_return_to_main_menu()
		"chronicle":
			_toggle_chronicle()
			if diplomacy_panel:
				diplomacy_panel.visible = false
			if village_management_panel:
				village_management_panel.visible = false
		"diplomacy":
			_toggle_diplomacy()
			chronicle_panel.visible = false
			if editor_panel:
				editor_panel.visible = false
			if village_management_panel:
				village_management_panel.visible = false
		"auto":
			_toggle_world_automatic()
		"editor":
			_toggle_editor()
			chronicle_panel.visible = false
			if diplomacy_panel:
				diplomacy_panel.visible = false
			if village_management_panel:
				village_management_panel.visible = false

func _toggle_world_automatic() -> void:
	if village_manager and village_manager.has_method("set_world_automatic"):
		village_manager.set_world_automatic(not GameConfig.world_automatic)
	else:
		GameConfig.world_automatic = not GameConfig.world_automatic
		EventBus.world_automatic_changed.emit(GameConfig.world_automatic)
	_update_world_automatic_label()

func _on_world_automatic_changed(_enabled: bool) -> void:
	_update_world_automatic_label()
	_update_auto_action_style()

func _update_world_automatic_label() -> void:
	if GameConfig.world_automatic:
		tool_label.text = "World: Automatic"
	else:
		tool_label.text = "World: Manual"

func _update_auto_action_style() -> void:
	for child in power_grid.get_children():
		if child is TextureButton and child.name == "AutoBtn":
			WorldboxTheme.style_icon_button(child, GameConfig.world_automatic)

func _on_village_hq_clicked(village_id: int) -> void:
	_open_village_management(village_id)

func _open_village_management(village_id: int) -> void:
	chronicle_panel.visible = false
	if diplomacy_panel:
		diplomacy_panel.visible = false
	if editor_panel:
		editor_panel.visible = false
	if village_management_panel and village_management_panel.has_method("open_for_village"):
		village_management_panel.open_for_village(village_id)

func _on_viewport_size_changed() -> void:
	apply_responsive_layout()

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
	if new_paused:
		_set_paused(true)
	else:
		if current_speed_index == 0:
			_set_speed_index(1)
		else:
			_set_paused(false)

func _on_speed_cycle_pressed() -> void:
	var next := (current_speed_index + 1) % GameConfig.sim_speeds.size()
	_set_speed_index(next)

func _set_speed_index(index: int) -> void:
	current_speed_index = index
	if spawn_manager:
		spawn_manager.set_sim_speed_index(index)
	if index == 0:
		_set_paused(true)
	else:
		_set_paused(false)
	speed_label.text = _speed_label_for_index(index)
	pause_btn.texture_normal = ToolIcons.get_ui_icon("play" if index == 0 or (spawn_manager and spawn_manager.paused) else "pause")

func _set_paused(paused: bool) -> void:
	if spawn_manager:
		spawn_manager.set_paused(paused)
	EventBus.sim_paused.emit(paused)
	pause_btn.texture_normal = ToolIcons.get_ui_icon("play" if paused else "pause")

func _on_sim_paused(paused: bool) -> void:
	pause_btn.texture_normal = ToolIcons.get_ui_icon("play" if paused else "pause")
	if paused:
		speed_label.text = "⏸"
	elif spawn_manager:
		speed_label.text = _speed_label_for_index(spawn_manager.sim_speed_index)

func _on_speed_changed(_speed: float) -> void:
	if spawn_manager:
		current_speed_index = spawn_manager.sim_speed_index
		if not spawn_manager.paused:
			speed_label.text = _speed_label_for_index(current_speed_index)

func _on_radial_tool_selected(index: int) -> void:
	if god_tool_manager:
		god_tool_manager.select_tool(index)
	_selected_tool_index = index
	_sync_category_for_tool(index)
	_rebuild_power_grid()
	_update_brush_panel_visibility()
	_update_power_selection_styles()

func _on_tool_changed(tool_name: String) -> void:
	tool_label.text = tool_name
	if god_tool_manager:
		_selected_tool_index = god_tool_manager.current_tool_index
		_update_power_selection_styles()

func _on_tool_feedback(message: String) -> void:
	tool_label.text = message

func _toggle_chronicle() -> void:
	chronicle_panel.visible = not chronicle_panel.visible
	if chronicle_panel.visible:
		_refresh_chronicle()

func _toggle_diplomacy() -> void:
	if diplomacy_panel and diplomacy_panel.has_method("toggle"):
		diplomacy_panel.toggle()

func _return_to_main_menu() -> void:
	if spawn_manager:
		spawn_manager.set_paused(true)
	GameSession.reset()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _toggle_editor() -> void:
	if editor_panel and editor_panel.has_method("toggle"):
		editor_panel.toggle()

func _on_game_loaded(_slot: String) -> void:
	if inspect_panel and inspect_panel.has_method("hide_panel"):
		inspect_panel.hide_panel()
	if diplomacy_panel:
		diplomacy_panel.visible = false
	if editor_panel:
		editor_panel.visible = false
	if village_management_panel and village_management_panel.has_method("close_panel"):
		village_management_panel.close_panel()
	chronicle_panel.visible = false
	_refresh_chronicle()

func _on_chronicle_entry(_year: int, _text: String) -> void:
	if chronicle_panel.visible:
		_refresh_chronicle()

func _refresh_chronicle() -> void:
	if ChronicleManager.has_method("get_recent_formatted"):
		chronicle_text.text = ChronicleManager.get_recent_formatted(20)
	else:
		chronicle_text.text = "\n".join(ChronicleManager.get_recent(20))

func get_layout_mode() -> ScreenLayout.LayoutMode:
	return _layout_mode
