extends Node2D

var tools: Array = []
var current_tool_index: int = 0
var brush_radius: float = GameConfig.DEFAULT_BRUSH_RADIUS
var brush_strength: float = GameConfig.DEFAULT_BRUSH_STRENGTH
var world_manager: Node2D
var spawn_manager: Node2D
var village_manager: Node
var game_camera: Camera2D
var is_applying: bool = false

# Mouse input
var mouse_press_active: bool = false
var mouse_press_pos: Vector2 = Vector2.ZERO
var mouse_press_time: float = 0.0
var mouse_dragging: bool = false
var mouse_long_press_fired: bool = false

# Touch input
var touch_active: bool = false
var touch_start_pos: Vector2 = Vector2.ZERO
var touch_start_time: float = 0.0
var touch_dragging: bool = false
var touch_handled_by_menu: bool = false
var menu_blocking: bool = false

func _ready() -> void:
	pass

func setup(wm: Node2D, sm: Node2D, vm: Node, camera: Camera2D) -> void:
	world_manager = wm
	spawn_manager = sm
	village_manager = vm
	game_camera = camera
	_init_tools()

func _init_tools() -> void:
	tools.clear()
	tools.append(TerraformTool.new(TerraformTool.Mode.RAISE))
	tools.append(TerraformTool.new(TerraformTool.Mode.LOWER))
	tools.append(TerraformTool.new(TerraformTool.Mode.MOISTURE))
	tools.append(TerraformTool.new(TerraformTool.Mode.TEMPERATURE))

	var spawn_types := [
		"HUMAN", "DEER", "BOAR", "SHEEP", "COW", "HORSE", "DOG",
		"WHEAT_SEED", "CORN_SEED", "CARROT_SEED",
		"FOOD", "TREE",
	]
	for st in spawn_types:
		var tool := SpawnTool.new(st)
		tool.set_spawn_manager(spawn_manager)
		tools.append(tool)

	for bid in _placeable_building_ids():
		var bt := BuildingTool.new(bid)
		bt.set_managers(spawn_manager, village_manager)
		tools.append(bt)
		build_tool_indices.append(tools.size() - 1)

	select_tool(0)

func _placeable_building_ids() -> Array:
	var ids: Array = []
	if spawn_manager == null:
		return ["hut", "farm", "granary"]
	for bid in spawn_manager.building_defs:
		var def: Dictionary = spawn_manager.building_defs[bid]
		if bool(def.get("is_village_hq", false)):
			continue
		if def.get("god_placeable", true) == false:
			continue
		ids.append(bid)
	ids.sort()
	return ids

func get_build_tool_indices() -> Array:
	return build_tool_indices.duplicate()

var build_tool_indices: Array = []

func _physics_process(_delta: float) -> void:
	if mouse_press_active and not mouse_dragging and not mouse_long_press_fired and not menu_blocking:
		var elapsed := Time.get_ticks_msec() / 1000.0 - mouse_press_time
		if elapsed >= GameConfig.TOUCH_LONG_PRESS:
			mouse_long_press_fired = true
			menu_blocking = true
			EventBus.radial_menu_requested.emit(mouse_press_pos)

func get_current_tool() -> GodTool:
	if current_tool_index >= 0 and current_tool_index < tools.size():
		return tools[current_tool_index]
	return null

func select_tool(index: int) -> void:
	if index < 0 or index >= tools.size():
		return
	current_tool_index = index
	var tool := get_current_tool()
	if tool:
		EventBus.tool_changed.emit(tool.name)

func next_tool() -> void:
	select_tool((current_tool_index + 1) % tools.size())

func prev_tool() -> void:
	select_tool((current_tool_index - 1 + tools.size()) % tools.size())

func set_brush_radius(r: float) -> void:
	brush_radius = clampf(r, 1.0, 50.0)

func set_brush_strength(s: float) -> void:
	brush_strength = clampf(s, 0.01, 1.0)

func notify_radial_menu_opened() -> void:
	touch_handled_by_menu = true
	menu_blocking = true

func notify_radial_menu_closed() -> void:
	touch_handled_by_menu = false
	menu_blocking = false
	mouse_long_press_fired = false

func _unhandled_input(event: InputEvent) -> void:
	if menu_blocking and not (event is InputEventMouseButton and not event.pressed):
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				mouse_press_active = true
				mouse_dragging = false
				mouse_long_press_fired = false
				mouse_press_pos = mb.position
				mouse_press_time = Time.get_ticks_msec() / 1000.0
			else:
				if mouse_press_active and not mouse_long_press_fired and not menu_blocking:
					if not mouse_dragging:
						_apply_at_screen(mb.position)
				mouse_press_active = false
				mouse_dragging = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_inspect_at_screen(mb.position)

	if event is InputEventMouseMotion and mouse_press_active:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if mm.position.distance_to(mouse_press_pos) >= GameConfig.TOUCH_DRAG_THRESHOLD:
				mouse_dragging = true
			if mouse_dragging and not menu_blocking and not mouse_long_press_fired:
				_apply_at_screen(mm.position)

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			touch_active = true
			touch_dragging = false
			touch_handled_by_menu = false
			touch_start_pos = st.position
			touch_start_time = Time.get_ticks_msec() / 1000.0
		else:
			_handle_touch_release(st.position)

	if event is InputEventScreenDrag and touch_active:
		if touch_handled_by_menu or menu_blocking:
			return
		var sd := event as InputEventScreenDrag
		if sd.position.distance_to(touch_start_pos) >= GameConfig.TOUCH_DRAG_THRESHOLD:
			touch_dragging = true
			_apply_at_screen(sd.position)

func _handle_touch_release(pos: Vector2) -> void:
	if not touch_active:
		return
	var elapsed := Time.get_ticks_msec() / 1000.0 - touch_start_time
	if touch_handled_by_menu:
		pass
	elif touch_dragging:
		pass
	elif elapsed >= GameConfig.TOUCH_LONG_PRESS:
		pass  # Radial menu handles long press via HUD
	else:
		_inspect_at_screen(pos)
	touch_active = false
	touch_dragging = false
	touch_handled_by_menu = false

func _screen_to_tile(screen_pos: Vector2) -> Vector2i:
	if game_camera:
		return game_camera.screen_to_tile(screen_pos)
	return Vector2i(
		int(screen_pos.x / GameConfig.TILE_SIZE),
		int(screen_pos.y / GameConfig.TILE_SIZE)
	)

func _apply_at_screen(screen_pos: Vector2) -> void:
	if world_manager == null or menu_blocking:
		return
	var world_pos: Vector2i = _screen_to_tile(screen_pos)
	var tool := get_current_tool()
	if tool:
		tool.apply(world_manager, world_pos.x, world_pos.y, brush_radius, brush_strength)

func _inspect_at_screen(screen_pos: Vector2) -> void:
	if world_manager == null:
		return
	var world_pos: Vector2i = _screen_to_tile(screen_pos)
	EventBus.inspect_tile.emit(world_pos.x, world_pos.y)

	if spawn_manager:
		var entity: SimEntity = spawn_manager.get_entity_at(Vector2(world_pos))
		if entity:
			if spawn_manager.is_village_hq_building(entity.building_type) and entity.village_id >= 0:
				EventBus.village_hq_clicked.emit(entity.village_id)
			EventBus.inspect_entity.emit(entity.id)

func apply_tool_at(world_x: int, world_y: int) -> void:
	var tool := get_current_tool()
	if tool and world_manager:
		tool.apply(world_manager, world_x, world_y, brush_radius, brush_strength)
		var audio := get_node_or_null("/root/AudioManager")
		if audio and audio.has_method("play_event"):
			audio.play_event("tool")
