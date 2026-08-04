class_name PathSystem
extends RefCounted

static func wear(tile: WorldTile, amount: float, has_road_networks: bool) -> bool:
	if tile == null:
		return false
	var old_level: int = tile.road_level
	tile.path_wear = minf(1.0, tile.path_wear + amount)
	if tile.path_wear >= GameConfig.PATH_DIRT_THRESHOLD and tile.road_level < 1:
		tile.road_level = 1
	if has_road_networks and tile.path_wear >= GameConfig.PATH_ROAD_THRESHOLD and tile.road_level < 2:
		tile.road_level = 2
	return tile.road_level != old_level

static func speed_multiplier(tile: WorldTile) -> float:
	if tile == null:
		return 1.0
	if tile.road_level >= 2:
		return 1.0 + GameConfig.PATH_SPEED_ROAD_BONUS
	if tile.road_level >= 1 or tile.path_wear >= GameConfig.PATH_DIRT_THRESHOLD:
		return 1.0 + GameConfig.PATH_SPEED_DIRT_BONUS
	return 1.0

static func preference_bonus(tile: WorldTile) -> float:
	if tile == null:
		return 0.0
	return tile.path_wear * GameConfig.PATH_CHOICE_BIAS + float(tile.road_level) * 0.55
