class_name WorldData
extends RefCounted

var chunks: Dictionary = {}
var biome_registry: BiomeRegistry

func _init(registry: BiomeRegistry) -> void:
	biome_registry = registry

func get_chunk(chunk_x: int, chunk_y: int) -> ChunkData:
	var key := "%d,%d" % [chunk_x, chunk_y]
	if not chunks.has(key):
		var chunk := ChunkData.new(chunk_x, chunk_y)
		chunks[key] = chunk
	return chunks[key]

func get_tile(world_x: int, world_y: int) -> WorldTile:
	if world_x < 0 or world_y < 0:
		return null
	if world_x >= GameConfig.WORLD_WIDTH or world_y >= GameConfig.WORLD_HEIGHT:
		return null
	var cx: int = int(world_x / GameConfig.CHUNK_SIZE)
	var cy: int = int(world_y / GameConfig.CHUNK_SIZE)
	var lx: int = world_x % GameConfig.CHUNK_SIZE
	var ly: int = world_y % GameConfig.CHUNK_SIZE
	return get_chunk(cx, cy).get_tile(lx, ly)

func set_tile(world_x: int, world_y: int, tile: WorldTile) -> void:
	if world_x < 0 or world_y < 0:
		return
	if world_x >= GameConfig.WORLD_WIDTH or world_y >= GameConfig.WORLD_HEIGHT:
		return
	var cx: int = int(world_x / GameConfig.CHUNK_SIZE)
	var cy: int = int(world_y / GameConfig.CHUNK_SIZE)
	var lx: int = world_x % GameConfig.CHUNK_SIZE
	var ly: int = world_y % GameConfig.CHUNK_SIZE
	get_chunk(cx, cy).set_tile(lx, ly, tile)
	EventBus.tile_changed.emit(world_x, world_y)
	EventBus.chunk_dirty.emit(cx, cy, lx, ly)

func mark_tile_dirty(world_x: int, world_y: int) -> void:
	if world_x < 0 or world_y < 0:
		return
	if world_x >= GameConfig.WORLD_WIDTH or world_y >= GameConfig.WORLD_HEIGHT:
		return
	var cx: int = int(world_x / GameConfig.CHUNK_SIZE)
	var cy: int = int(world_y / GameConfig.CHUNK_SIZE)
	var lx: int = world_x % GameConfig.CHUNK_SIZE
	var ly: int = world_y % GameConfig.CHUNK_SIZE
	get_chunk(cx, cy).mark_tile_dirty(lx, ly)
	EventBus.chunk_dirty.emit(cx, cy, lx, ly)

func update_biome(world_x: int, world_y: int) -> void:
	var tile := get_tile(world_x, world_y)
	if tile == null:
		return
	tile.biome_id = biome_registry.resolve_biome(tile.elevation, tile.moisture, tile.temperature)

func is_walkable(world_x: int, world_y: int) -> bool:
	var tile := get_tile(world_x, world_y)
	if tile == null:
		return false
	return biome_registry.is_walkable(tile.biome_id)

func get_biome_color(biome_id: String) -> Color:
	return biome_registry.get_color(biome_id)

func reset_modified_flags() -> void:
	for key in chunks:
		chunks[key].modified = false

func to_dict() -> Dictionary:
	var modified_chunks: Dictionary = {}
	for key in chunks:
		if chunks[key].modified:
			modified_chunks[key] = chunks[key].to_dict()
	return {"modified_chunks": modified_chunks}

func from_dict(data: Dictionary) -> void:
	var modified_chunks: Dictionary = data.get("modified_chunks", {})
	for key in modified_chunks:
		var chunk := ChunkData.new()
		chunk.from_dict(modified_chunks[key])
		chunks[key] = chunk

func get_all_dirty_chunks() -> Array:
	var result: Array = []
	for key in chunks:
		if chunks[key].dirty:
			result.append(chunks[key])
	return result

func mark_all_dirty() -> void:
	for key in chunks:
		chunks[key].dirty = true
