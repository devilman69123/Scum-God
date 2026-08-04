class_name SpatialGrid
extends RefCounted

const CELL_SIZE: int = 8

var _cells: Dictionary = {}
var _entity_cells: Dictionary = {}

func clear() -> void:
	_cells.clear()
	_entity_cells.clear()

func insert(entity_id: int, pos: Vector2) -> void:
	remove(entity_id)
	var cell := _cell_from_pos(pos)
	var key := _key(cell)
	if not _cells.has(key):
		_cells[key] = []
	(_cells[key] as Array).append(entity_id)
	_entity_cells[entity_id] = cell

func remove(entity_id: int) -> void:
	if not _entity_cells.has(entity_id):
		return
	var cell: Vector2i = _entity_cells[entity_id]
	var key := _key(cell)
	if _cells.has(key):
		(_cells[key] as Array).erase(entity_id)
		if (_cells[key] as Array).is_empty():
			_cells.erase(key)
	_entity_cells.erase(entity_id)

func update_position(entity_id: int, pos: Vector2) -> void:
	var cell := _cell_from_pos(pos)
	if _entity_cells.has(entity_id) and _entity_cells[entity_id] == cell:
		return
	insert(entity_id, pos)

func rebuild(entities: Dictionary) -> void:
	clear()
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.alive and not entity.is_building() and not entity.is_crop():
			continue
		insert(id, entity.position)

func query_near(center: Vector2, radius: float) -> Array:
	var results: Array = []
	var cell_radius: int = int(ceil(radius / float(CELL_SIZE))) + 1
	var center_cell := _cell_from_pos(center)
	var radius_sq: float = radius * radius
	for dy in range(-cell_radius, cell_radius + 1):
		for dx in range(-cell_radius, cell_radius + 1):
			var key := _key(Vector2i(center_cell.x + dx, center_cell.y + dy))
			if not _cells.has(key):
				continue
			for entity_id in _cells[key]:
				results.append(entity_id)
	return results

func query_nearest_id(
	center: Vector2,
	entities: Dictionary,
	max_radius: float,
	predicate: Callable
) -> int:
	var best_id := -1
	var best_dist_sq := max_radius * max_radius
	for entity_id in query_near(center, max_radius):
		if not entities.has(entity_id):
			continue
		if predicate.is_valid() and not predicate.call(entities[entity_id]):
			continue
		var dist_sq: float = center.distance_squared_to(entities[entity_id].position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best_id = entity_id
	return best_id

func has_blocking_at(wx: int, wy: int, entities: Dictionary) -> bool:
	var key := _key(Vector2i(wx / CELL_SIZE, wy / CELL_SIZE))
	if not _cells.has(key):
		return false
	for entity_id in _cells[key]:
		if not entities.has(entity_id):
			continue
		var other: SimEntity = entities[entity_id]
		if not other.alive and not other.is_building():
			continue
		if other.entity_type == SimEntity.EntityType.TREE:
			if int(other.position.x) == wx and int(other.position.y) == wy:
				return true
		if other.is_building():
			var half := int(other.size / GameConfig.TILE_SIZE / 2) + 1
			if absi(int(other.position.x) - wx) <= half and absi(int(other.position.y) - wy) <= half:
				return true
	return false

func _cell_from_pos(pos: Vector2) -> Vector2i:
	return Vector2i(int(pos.x) / CELL_SIZE, int(pos.y) / CELL_SIZE)

func _key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]
