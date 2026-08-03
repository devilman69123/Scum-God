class_name BiomeRegistry
extends RefCounted

var biomes: Dictionary = {}

func load_from_json(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Failed to load biomes: " + path)
		return
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	if err != OK:
		push_error("Failed to parse biomes JSON")
		return
	var data: Dictionary = json.data
	for biome in data.get("biomes", []):
		biomes[biome["id"]] = biome

func resolve_biome(elevation: float, moisture: float, temperature: float) -> String:
	var best_id := "grassland"
	var best_score := -1.0
	for id in biomes:
		var b: Dictionary = biomes[id]
		if elevation < b.get("elevation_min", 0.0) or elevation > b.get("elevation_max", 1.0):
			continue
		if moisture < b.get("moisture_min", 0.0) or moisture > b.get("moisture_max", 1.0):
			continue
		if temperature < b.get("temperature_min", 0.0) or temperature > b.get("temperature_max", 1.0):
			continue
		var score := 1.0
		if id == best_id:
			best_score = score
		else:
			if score > best_score:
				best_score = score
				best_id = id
	# Priority order for overlapping ranges
	if elevation < GameConfig.SEA_LEVEL:
		if elevation < 0.25:
			return "deep_ocean"
		return "shallow_water"
	if elevation > 0.7:
		return "mountain"
	if temperature < 0.2:
		return "snow"
	if temperature < 0.35:
		return "tundra"
	if moisture < 0.25 and temperature > 0.55:
		return "desert"
	if moisture > 0.5 and temperature < 0.7:
		return "forest"
	if elevation < 0.48 and moisture < 0.5:
		return "beach"
	return "grassland"

func get_color(biome_id: String) -> Color:
	if not biomes.has(biome_id):
		return Color.GRAY
	var c: Array = biomes[biome_id].get("color", [0.5, 0.5, 0.5])
	return Color(c[0], c[1], c[2])

func is_walkable(biome_id: String) -> bool:
	if not biomes.has(biome_id):
		return false
	return biomes[biome_id].get("walkable", false)

func get_name(biome_id: String) -> String:
	if not biomes.has(biome_id):
		return biome_id
	return biomes[biome_id].get("name", biome_id)

func get_spawn_weight(biome_id: String) -> float:
	if not biomes.has(biome_id):
		return 0.0
	return biomes[biome_id].get("spawn_weight", 0.0)
