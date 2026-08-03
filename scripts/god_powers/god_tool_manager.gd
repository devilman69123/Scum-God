extends Node2D

var tools: Array = []
var current_tool_index: int = 0
var brush_radius: float = GameConfig.DEFAULT_BRUSH_RADIUS
var brush_strength: float = GameConfig.DEFAULT_BRUSH_STRENGTH
var world_manager: Node2D
var spawn_manager: Node2D
var village_manager: Node
var is_applying: bool = false
var inspect_mode: bool = false

func _ready() -> void:
	pass

func setup(wm: Node2D, sm: Node2D, vm: Node) -> void:
	world_manager = wm
	spawn_manager = sm
	village_manager = vm
	_init_tools()

func _init_tools() -> void:
	tools.clear()
	tools.append(TerraformTool.new(TerraformTool.Mode.RAISE))
	tools.append(TerraformTool.new(TerraformTool.Mode.LOWER))
	tools.append(TerraformTool.new(TerraformTool.Mode.MOISTURE))
	tools.append(TerraformTool.new(TerraformTool.Mode.TEMPERATURE))

	var spawn_types := ["HUMAN", "ANIMAL", "FOOD", "TREE", "ITEM"]
	for st in spawn_types:
		var tool := SpawnTool.new(st)
		tool.set_spawn_manager(spawn_manager)
		tools.append(tool)

	for bid in ["hut", "farm", "granary"]:
		var bt := BuildingTool.new(bid)
		bt.set_managers(spawn_manager, village_manager)
		tools.append(bt)

	select_tool(0)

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

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_apply_at_screen(mb.position)
			is_applying = true
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			is_applying = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_inspect_at_screen(mb.position)

	if event is InputEventMouseMotion and is_applying:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_apply_at_screen(mm.position)

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_apply_at_screen(st.position)
			is_applying = true
		else:
			is_applying = false

	if event is InputEventScreenDrag and is_applying:
		var sd := event as InputEventScreenDrag
		_apply_at_screen(sd.position)

func _apply_at_screen(screen_pos: Vector2) -> void:
	if world_manager == null:
		return
	var world_pos: Vector2i = world_manager.get_tile_at_screen(screen_pos)
	var tool := get_current_tool()
	if tool:
		tool.apply(world_manager, world_pos.x, world_pos.y, brush_radius, brush_strength)

func _inspect_at_screen(screen_pos: Vector2) -> void:
	if world_manager == null:
		return
	var world_pos: Vector2i = world_manager.get_tile_at_screen(screen_pos)
	EventBus.inspect_tile.emit(world_pos.x, world_pos.y)

	if spawn_manager:
		var entity: SimEntity = spawn_manager.get_entity_at(Vector2(world_pos))
		if entity:
			EventBus.inspect_entity.emit(entity.id)

func apply_tool_at(world_x: int, world_y: int) -> void:
	var tool := get_current_tool()
	if tool and world_manager:
		tool.apply(world_manager, world_x, world_y, brush_radius, brush_strength)
