extends Node

var config: Dictionary = {}
var _eras_by_id: Dictionary = {}
var _eras_by_level: Dictionary = {}

func _ready() -> void:
	reload_config()

func reload_config() -> void:
	var mod_loader := get_node_or_null("/root/ModLoader")
	var raw: Dictionary = mod_loader.load_json("eras.json") if mod_loader else {}
	if raw.is_empty():
		var file := FileAccess.open("res://data/eras.json", FileAccess.READ)
		if file:
			var json := JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				raw = json.data
	config = raw
	_eras_by_id.clear()
	_eras_by_level.clear()
	for entry in config.get("eras", []):
		var era_id: String = entry.get("id", "")
		if era_id == "":
			continue
		_eras_by_id[era_id] = entry
		_eras_by_level[int(entry.get("level", 0))] = entry

func get_eras() -> Array:
	return config.get("eras", [])

func get_era_def(era_id: String) -> Dictionary:
	return _eras_by_id.get(era_id, {})

func get_era_by_level(level: int) -> Dictionary:
	return _eras_by_level.get(level, {})

func get_default_era_id() -> String:
	return str(config.get("default_era", "stone_age"))

func get_era_name(era_id: String) -> String:
	var def: Dictionary = get_era_def(era_id)
	if def.is_empty():
		return era_id.capitalize()
	return def.get("name", era_id)

func get_village_era_level(village: VillageManager.Village) -> int:
	if village == null:
		return 0
	return int(get_era_def(village.era_id).get("level", 0))

func init_village(village: VillageManager.Village) -> void:
	if village.era_id == "":
		village.era_id = get_default_era_id()
	_apply_era_unlocks(village, get_village_era_level(village))

func set_village_era(village: VillageManager.Village, era_id: String) -> void:
	if get_era_def(era_id).is_empty():
		return
	var old_level: int = get_village_era_level(village)
	village.era_id = era_id
	var new_level: int = get_village_era_level(village)
	if new_level > old_level:
		_apply_era_unlocks(village, new_level)
		var next: Dictionary = get_next_era(village)
		if not next.is_empty():
			village.era_xp = maxi(village.era_xp, int(next.get("xp_required", 0)))

func add_xp(village: VillageManager.Village, amount: int) -> void:
	if village == null or amount <= 0:
		return
	village.era_xp += amount
	_try_advance_era(village)

func award_tech_xp(village: VillageManager.Village, tech_points_gained: int) -> void:
	var mult: int = int(config.get("xp_per_tech_point", 1))
	if mult > 0 and tech_points_gained > 0:
		add_xp(village, tech_points_gained * mult)

func award_skill_xp(village: VillageManager.Village) -> void:
	add_xp(village, int(config.get("xp_per_skill_unlock", 6)))

func award_building_xp(village: VillageManager.Village) -> void:
	add_xp(village, int(config.get("xp_per_building", 10)))

func award_member_xp(village: VillageManager.Village) -> void:
	add_xp(village, int(config.get("xp_per_member", 4)))

func get_next_era(village: VillageManager.Village) -> Dictionary:
	var current_level: int = get_village_era_level(village)
	return get_era_by_level(current_level + 1)

func get_era_progress(village: VillageManager.Village) -> float:
	var next: Dictionary = get_next_era(village)
	if next.is_empty():
		return 1.0
	var current_req: int = int(get_era_def(village.era_id).get("xp_required", 0))
	var next_req: int = int(next.get("xp_required", 1))
	var span: int = maxi(1, next_req - current_req)
	return clampf(float(village.era_xp - current_req) / float(span), 0.0, 1.0)

func skill_available_in_era(skill_entry: Dictionary, village: VillageManager.Village) -> bool:
	var min_level: int = int(skill_entry.get("era_level", 0))
	return get_village_era_level(village) >= min_level

func _try_advance_era(village: VillageManager.Village) -> void:
	while true:
		var next: Dictionary = get_next_era(village)
		if next.is_empty():
			return
		if village.era_xp < int(next.get("xp_required", 0)):
			return
		_advance_to_era(village, str(next.get("id", "")))

func _advance_to_era(village: VillageManager.Village, era_id: String) -> void:
	var def: Dictionary = get_era_def(era_id)
	if def.is_empty():
		return
	var old_name: String = get_era_name(village.era_id)
	village.era_id = era_id
	_apply_era_unlocks(village, int(def.get("level", 0)))
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("era_advanced"):
		bus.era_advanced.emit(village.id, era_id)
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle and chronicle.has_method("log_custom"):
		chronicle.log_custom("%s enters the %s!" % [village.name, get_era_name(era_id)])
	if bus and bus.has_signal("chronicle_entry_added"):
		pass

func _apply_era_unlocks(village: VillageManager.Village, up_to_level: int) -> void:
	for level in range(up_to_level + 1):
		var era: Dictionary = get_era_by_level(level)
		if era.is_empty():
			continue
		for skill_id in era.get("unlock_skills", []):
			var sid: String = str(skill_id)
			if sid != "" and sid not in village.skills_researchable:
				village.skills_researchable.append(sid)

func sync_era_progress(village: VillageManager.Village) -> void:
	_try_advance_era(village)

func summarize_era(village: VillageManager.Village) -> String:
	if village == null:
		return ""
	var name: String = get_era_name(village.era_id)
	var next: Dictionary = get_next_era(village)
	if next.is_empty():
		return "%s (max era)" % name
	var pct: int = int(round(get_era_progress(village) * 100.0))
	return "%s — %d%% to %s" % [name, pct, next.get("name", "next era")]
