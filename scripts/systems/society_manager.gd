extends Node

var config: Dictionary = {}
var _types_by_id: Dictionary = {}

func _ready() -> void:
	reload_config()

func reload_config() -> void:
	var mod_loader := get_node_or_null("/root/ModLoader")
	var raw: Dictionary = mod_loader.load_json("society.json") if mod_loader else {}
	if raw.is_empty():
		var file := FileAccess.open("res://data/society.json", FileAccess.READ)
		if file:
			var json := JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				raw = json.data
	config = raw
	_types_by_id.clear()
	for entry in config.get("society_types", []):
		var type_id: String = entry.get("id", "")
		if type_id != "":
			_types_by_id[type_id] = entry

func init_village(village: VillageManager.Village) -> void:
	if village.society_type == "":
		village.society_type = str(config.get("default_society_type", "balanced"))
	if village.priorities.is_empty():
		village.priorities = get_type_default_priorities(village.society_type).duplicate()

func get_society_types() -> Array:
	return config.get("society_types", [])

func get_priority_keys() -> Array:
	return config.get("priority_keys", [])

func get_type_def(type_id: String) -> Dictionary:
	return _types_by_id.get(type_id, {})

func get_type_name(type_id: String) -> String:
	var def: Dictionary = get_type_def(type_id)
	if def.is_empty():
		return type_id.capitalize()
	return def.get("name", type_id)

func get_type_default_priorities(type_id: String) -> Dictionary:
	var def: Dictionary = get_type_def(type_id)
	return (def.get("priorities", {}) as Dictionary).duplicate()

func get_priorities(village: VillageManager.Village) -> Dictionary:
	var merged := get_type_default_priorities(village.society_type)
	for key in village.priorities:
		merged[key] = clampf(float(village.priorities[key]), 0.0, 1.0)
	return merged

func get_priority(village: VillageManager.Village, key: String) -> float:
	return float(get_priorities(village).get(key, 0.0))

func set_society_type(village: VillageManager.Village, type_id: String) -> void:
	if get_type_def(type_id).is_empty():
		return
	village.society_type = type_id
	village.priorities = get_type_default_priorities(type_id).duplicate()

func set_priority(village: VillageManager.Village, key: String, value: float) -> void:
	village.priorities[key] = clampf(value, 0.0, 1.0)

func has_trait(village: VillageManager.Village, trait_name: String) -> bool:
	var def: Dictionary = get_type_def(village.society_type)
	var traits: Dictionary = def.get("traits", {})
	if traits.get(trait_name, false):
		return true
	return float(village.priorities.get(trait_name, 0.0)) > 0.5

func is_peaceful(village: VillageManager.Village) -> bool:
	if village == null:
		return false
	if has_trait(village, "peaceful"):
		return true
	return get_priority(village, "raiding") < 0.08 and get_priority(village, "kidnapping") < 0.08

func is_aggressive(village: VillageManager.Village) -> bool:
	if village == null:
		return false
	if has_trait(village, "aggressive"):
		return true
	return get_priority(village, "raiding") >= 0.7

func wants_raiding(village: VillageManager.Village) -> bool:
	if village == null:
		return false
	if is_peaceful(village):
		return false
	return get_priority(village, "raiding") >= 0.15

func get_raid_chance(village: VillageManager.Village) -> float:
	var base := get_priority(village, "raiding")
	if is_aggressive(village):
		base = maxf(base, 0.55)
	if is_peaceful(village):
		return 0.0
	return clampf(base, 0.0, 1.0)

func get_raid_food_threshold_mult(village: VillageManager.Village) -> float:
	if is_aggressive(village):
		return 2.5
	if get_priority(village, "raiding") > 0.6:
		return 1.8
	return 1.0

func get_kidnap_chance(village: VillageManager.Village) -> float:
	return clampf(get_priority(village, "kidnapping"), 0.0, 1.0)

func get_research_multiplier(village: VillageManager.Village) -> float:
	return 1.0 + get_priority(village, "researching") * 0.75

func get_trade_multiplier(village: VillageManager.Village) -> float:
	return 1.0 + get_priority(village, "trading") * 0.6

func get_job_targets(village: VillageManager.Village, member_count: int) -> Dictionary:
	var jobs := get_node_or_null("/root/JobManager")
	if jobs and jobs.has_method("get_job_targets"):
		return jobs.get_job_targets(village, member_count)
	var pri := get_priorities(village)
	var scale := float(member_count)
	return {
		"farmer": int(round(scale * float(pri.get("farming", 0.0)) * 0.4)),
		"hunter": int(round(scale * float(pri.get("hunting", 0.0)) * 0.3)),
		"gatherer": int(round(scale * float(pri.get("collecting", 0.0)) * 0.45)),
		"builder": int(round(scale * float(pri.get("building", 0.0)) * 0.2)),
		"researcher": int(round(scale * float(pri.get("researching", 0.0)) * 0.15)),
		"trader": int(round(scale * float(pri.get("trading", 0.0)) * 0.1)),
		"soldier": int(round(scale * float(pri.get("soldiering", 0.0)) * 0.2)),
	}

func summarize_priorities(village: VillageManager.Village) -> String:
	var parts: Array = []
	var pri := get_priorities(village)
	for key in get_priority_keys():
		var val: float = float(pri.get(key, 0.0))
		if val >= 0.2:
			parts.append("%s %.0f%%" % [key.capitalize(), val * 100.0])
	return ", ".join(parts)
