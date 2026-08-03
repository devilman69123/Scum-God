class_name ChunkData
extends RefCounted

var chunk_x: int = 0
var chunk_y: int = 0
var tiles: Array = []
var dirty: bool = true
var modified: bool = false

func _init(cx: int = 0, cy: int = 0) -> void:
	chunk_x = cx
	chunk_y = cy
	_init_tiles()

func _init_tiles() -> void:
	tiles.clear()
	for y in GameConfig.CHUNK_SIZE:
		var row: Array = []
		for x in GameConfig.CHUNK_SIZE:
			row.append(WorldTile.new())
		tiles.append(row)

func get_tile(local_x: int, local_y: int) -> WorldTile:
	if local_x < 0 or local_y < 0:
		return null
	if local_x >= GameConfig.CHUNK_SIZE or local_y >= GameConfig.CHUNK_SIZE:
		return null
	return tiles[local_y][local_x]

func set_tile(local_x: int, local_y: int, tile: WorldTile) -> void:
	if local_x < 0 or local_y < 0:
		return
	if local_x >= GameConfig.CHUNK_SIZE or local_y >= GameConfig.CHUNK_SIZE:
		return
	tiles[local_y][local_x] = tile
	dirty = true
	modified = true

func mark_tile_dirty(local_x: int, local_y: int) -> void:
	dirty = true

func to_dict() -> Dictionary:
	var tile_data: Array = []
	for y in GameConfig.CHUNK_SIZE:
		for x in GameConfig.CHUNK_SIZE:
			tile_data.append(tiles[y][x].to_dict())
	return {
		"chunk_x": chunk_x,
		"chunk_y": chunk_y,
		"tiles": tile_data,
	}

func from_dict(data: Dictionary) -> void:
	chunk_x = data.get("chunk_x", 0)
	chunk_y = data.get("chunk_y", 0)
	var tile_data: Array = data.get("tiles", [])
	var idx := 0
	for y in GameConfig.CHUNK_SIZE:
		for x in GameConfig.CHUNK_SIZE:
			if idx < tile_data.size():
				tiles[y][x].from_dict(tile_data[idx])
			idx += 1
	dirty = true
	modified = true
