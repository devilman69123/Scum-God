extends Node2D

var biome_registry: BiomeRegistry
var world_data: WorldData
var world_generator: WorldGenerator
var chunk_renderers: Dictionary = {}
var world_seed: int = 0

func _ready() -> void:
	biome_registry = BiomeRegistry.new()
	biome_registry.load_from_json("res://data/biomes.json")
	world_data = WorldData.new(biome_registry)
	world_generator = WorldGenerator.new()
	EventBus.chunk_dirty.connect(_on_chunk_dirty)

func generate_world(seed_value: int = 0) -> void:
	world_seed = seed_value
	world_generator.generate(world_data, seed_value)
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
			var renderer := ChunkRenderer.new(chunk, biome_registry)
			add_child(renderer)
			chunk_renderers["%d,%d" % [cx, cy]] = renderer

func _on_chunk_dirty(chunk_x: int, chunk_y: int) -> void:
	var key := "%d,%d" % [chunk_x, chunk_y]
	if chunk_renderers.has(key):
		chunk_renderers[key].refresh()

func apply_brush(world_x: int, world_y: int, radius: float, strength: float, callback: Callable) -> void:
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

func raise_land(world_x: int, world_y: int, amount: float) -> void:
	var tile := world_data.get_tile(world_x, world_y)
	if tile == null:
		return
	tile.elevation = clampf(tile.elevation + amount, 0.0, 1.0)
	world_data.update_biome(world_x, world_y)
	var cx := world_x / GameConfig.CHUNK_SIZE
	var cy := world_y / GameConfig.CHUNK_SIZE
	EventBus.chunk_dirty.emit(cx, cy)

func lower_land(world_x: int, world_y: int, amount: float) -> void:
	raise_land(world_x, world_y, -amount)

func add_moisture(world_x: int, world_y: int, amount: float) -> void:
	var tile := world_data.get_tile(world_x, world_y)
	if tile == null:
		return
	tile.moisture = clampf(tile.moisture + amount, 0.0, 1.0)
	world_data.update_biome(world_x, world_y)
	var cx := world_x / GameConfig.CHUNK_SIZE
	var cy := world_y / GameConfig.CHUNK_SIZE
	EventBus.chunk_dirty.emit(cx, cy)

func add_temperature(world_x: int, world_y: int, amount: float) -> void:
	var tile := world_data.get_tile(world_x, world_y)
	if tile == null:
		return
	tile.temperature = clampf(tile.temperature + amount, 0.0, 1.0)
	world_data.update_biome(world_x, world_y)
	var cx := world_x / GameConfig.CHUNK_SIZE
	var cy := world_y / GameConfig.CHUNK_SIZE
	EventBus.chunk_dirty.emit(cx, cy)

func get_tile_at_screen(screen_pos: Vector2) -> Vector2i:
	var local := to_local(screen_pos)
	var wx := int(local.x / GameConfig.TILE_SIZE)
	var wy := int(local.y / GameConfig.TILE_SIZE)
	return Vector2i(wx, wy)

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

func deserialize(data: Dictionary) -> void:
	world_seed = data.get("seed", 0)
	world_data.from_dict(data.get("world", {}))
	_create_chunk_renderers()
