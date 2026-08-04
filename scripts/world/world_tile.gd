class_name WorldTile
extends RefCounted

var elevation: float = 0.5
var moisture: float = 0.5
var temperature: float = 0.5
var biome_id: String = "grassland"
var fertility: float = 0.5
var water_table: float = 0.0
var path_wear: float = 0.0
var road_level: int = 0

func duplicate_tile() -> WorldTile:
	var copy := WorldTile.new()
	copy.elevation = elevation
	copy.moisture = moisture
	copy.temperature = temperature
	copy.biome_id = biome_id
	copy.fertility = fertility
	copy.water_table = water_table
	copy.path_wear = path_wear
	copy.road_level = road_level
	return copy

func to_dict() -> Dictionary:
	return {
		"elevation": elevation,
		"moisture": moisture,
		"temperature": temperature,
		"biome_id": biome_id,
		"fertility": fertility,
		"water_table": water_table,
		"path_wear": path_wear,
		"road_level": road_level,
	}

func from_dict(data: Dictionary) -> void:
	elevation = data.get("elevation", 0.5)
	moisture = data.get("moisture", 0.5)
	temperature = data.get("temperature", 0.5)
	biome_id = data.get("biome_id", "grassland")
	fertility = data.get("fertility", 0.5)
	water_table = data.get("water_table", 0.0)
	path_wear = data.get("path_wear", 0.0)
	road_level = int(data.get("road_level", 0))
