extends Node2D

var biome_registry: BiomeRegistry
var world_data: WorldData
var world_generator: WorldGenerator
var chunk_renderers: Dictionary = {}
var world_seed: int = 0
var _visibility_timer: float = 0.0

func _ready() -> void:
	biome_registry = BiomeRegistry.new()
	biome_registry.load_from_json("res://data/biomes.json")
	world_data = WorldData.new(biome_registry)
	world_generator = WorldGenerator.new()
	EventBus.chunk_dirty.connect(_on_chunk_dirty)
	set_process(true)

func _process(delta: float) -> void:
	_visibility_timer += delta
	var interval := 0.12 if GameConfig.is_mobile_profile else 0.05
	if _visibility_timer >= interval:
		_visibility_timer = 0.0
		_update_chunk_visibility()

func _update_chunk_visibility() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var zoom := camera.zoom.x
	var half_px := vp_size / (2.0 * zoom)
	var center := camera.get_screen_center_position()
	var chunk_px := float(GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE)
	var margin := chunk_px
	var visible := Rect2(center - half_px - Vector2(margin, margin), half_px * 2.0 + Vector2(margin * 2.0, margin * 2.0))
	for key in chunk_renderers:
		var renderer: ChunkRenderer = chunk_renderers[key]
		var chunk_rect := Rect2(renderer.position, Vector2(chunk_px, chunk_px))
		renderer.visible = visible.intersects(chunk_rect)

func generate_world(seed_value: int = 0) -> void:
	world_seed = seed_value
	world_generator.generate(world_data, seed_value)
	world_data.reset_modified_flags()
	_create_chunk_renderers()
	EventBus.world_generated.emit()

func _create_chunk_renderers() -> void:
	for child in get_children():
		child.queue_free()
	chunk_renderers.clear()

	var cx_count := GameConfig.get_chunk_count_x()
	var cy_count := GameConfig.get_chunk_count_y()
	for cy in cy_count:
		for cx in cx_count:
			var chunk := world_data.get_chunk(cx, cy)
			var renderer := ChunkRenderer.new()
			renderer.setup(chunk, biome_registry)
			add_child(renderer)
			chunk_renderers["%d,%d" % [cx, cy]] = renderer

func _on_chunk_dirty(chunk_x: int, chunk_y: int, local_x: int, local_y: int) -> void:
	var key := "%d,%d" % [chunk_x, chunk_y]
	if not chunk_renderers.has(key):
		return
	var renderer: ChunkRenderer = chunk_renderers[key]
	if local_x >= 0 and local_y >= 0:
		renderer.refresh_tile(local_x, local_y)
	else:
		renderer.refresh()

func apply_brush(world_x: int, world_y: int, radius: float, strength: float, callback: Callable) -> void:
	if radius <= 0.0:
		return
	var r := int(ceil(radius))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var dist := Vector2(dx, dy).length()
			if dist > radius:
				continue
			var wx := world_x + dx
			var wy := world_y + dy
			if wx < 0 or wy < 0 or wx >= GameConfig.WORLD_WIDTH or wy >= GameConfig.WORLD_HEIGHT:
				continue
			var falloff := 1.0 - (dist / radius)
			var amount := strength * falloff
			callback.call(wx, wy, amount)

func _modify_tile(world_x: int, world_y: int) -> void:
	world_data.update_biome(world_x, world_y)
	var cx: int = int(world_x / GameConfig.CHUNK_SIZE)
	var cy: int = int(world_y / GameConfig.CHUNK_SIZE)
	var lx: int = world_x % GameConfig.CHUNK_SIZE
	var ly: int = world_y % GameConfig.CHUNK_SIZE
	var chunk := world_data.get_chunk(cx, cy)
	chunk.modified = true
	chunk.dirty = true
	EventBus.chunk_dirty.emit(cx, cy, lx, ly)

func set_tile_properties(world_x: int, world_y: int, props: Dictionary) -> bool:
	var tile := world_data.get_tile(world_x, world_y)
	if tile == null:
		return false
	if props.has("elevation"):
		tile.elevation = clampf(float(props["elevation"]), 0.0, 1.0)
	if props.has("moisture"):
		tile.moisture = clampf(float(props["moisture"]), 0.0, 1.0)
	if props.has("temperature"):
		tile.temperature = clampf(float(props["temperature"]), 0.0, 1.0)
	if props.has("fertility"):
		tile.fertility = clampf(float(props["fertility"]), 0.0, 1.0)
	if props.has("biome_id"):
		tile.biome_id = str(props["biome_id"])
	_modify_tile(world_x, world_y)
	return true

func reload_biomes() -> void:
	var path := "res://data/biomes.json"
	var mod_loader := get_node_or_null("/root/ModLoader")
	if mod_loader:
		path = mod_loader.get_data_path("biomes.json")
	biome_registry.load_from_json(path)
	for key in chunk_renderers:
		var renderer: ChunkRenderer = chunk_renderers[key]
		renderer.biome_registry = biome_registry
		renderer.refresh()

func raise_land(world_x: int, world_y: int, amount: float) -> void:
	var tile := world_data.get_tile(world_x, world_y)
	if tile == null:
		return
	tile.elevation = clampf(tile.elevation + amount, 0.0, 1.0)
	_modify_tile(world_x, world_y)

func lower_land(world_x: int, world_y: int, amount: float) -> void:
	raise_land(world_x, world_y, -amount)

func add_moisture(world_x: int, world_y: int, amount: float) -> void:
	var tile := world_data.get_tile(world_x, world_y)
	if tile == null:
		return
	tile.moisture = clampf(tile.moisture + amount, 0.0, 1.0)
	_modify_tile(world_x, world_y)

func add_temperature(world_x: int, world_y: int, amount: float) -> void:
	var tile := world_data.get_tile(world_x, world_y)
	if tile == null:
		return
	tile.temperature = clampf(tile.temperature + amount, 0.0, 1.0)
	_modify_tile(world_x, world_y)

func is_walkable(world_x: int, world_y: int) -> bool:
	return world_data.is_walkable(world_x, world_y)

func get_world_data() -> WorldData:
	return world_data

func get_biome_registry() -> BiomeRegistry:
	return biome_registry

func get_world_seed() -> int:
	return world_seed

func serialize() -> Dictionary:
	return {
		"seed": world_seed,
		"world": world_data.to_dict(),
	}

func load_map_snapshot(data: Dictionary) -> void:
	world_seed = int(data.get("seed", 0))
	world_generator.generate(world_data, world_seed)
	world_data.reset_modified_flags()
	world_data.from_dict(data.get("world", {}))
	world_data.mark_all_dirty()
	_create_chunk_renderers()
	EventBus.world_generated.emit()

func deserialize(data: Dictionary) -> void:
	world_seed = data.get("seed", 0)
	world_generator.generate(world_data, world_seed)
	world_data.reset_modified_flags()
	world_data.from_dict(data.get("world", {}))
	world_data.mark_all_dirty()
	_create_chunk_renderers()
