extends Node

const SCENARIO_DIR := "user://scenarios/"
const SHARE_PREFIX := "SGOD1:"
const MAX_SHARE_BYTES := 2_000_000

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SCENARIO_DIR)

func export_scenario(name: String) -> Dictionary:
	return SaveManager.capture_state(name)

func save_scenario(name: String) -> bool:
	var data := export_scenario(name)
	if data.is_empty():
		return false
	var safe := name.strip_edges().replace(" ", "_").to_lower()
	if safe == "":
		safe = "scenario"
	var path := SCENARIO_DIR + safe + ".json"
	return SaveManager.write_json_file(path, data)

func load_scenario(name_or_path: String) -> bool:
	var path := name_or_path
	if not path.ends_with(".json"):
		path = SCENARIO_DIR + name_or_path.strip_edges().replace(" ", "_").to_lower() + ".json"
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		file.close()
		return false
	file.close()
	return import_scenario_data(json.data)

func import_scenario_data(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	return SaveManager.load_from_data(data)

func encode_share_code() -> String:
	var payload := export_scenario("share")
	if payload.is_empty():
		return ""
	var raw := JSON.stringify(payload).to_utf8_buffer()
	if raw.size() > MAX_SHARE_BYTES:
		push_warning("Share code too large (%d bytes)" % raw.size())
		return ""
	return SHARE_PREFIX + Marshalls.raw_to_base64(raw)

func decode_share_code(code: String) -> bool:
	var trimmed := code.strip_edges()
	if not trimmed.begins_with(SHARE_PREFIX):
		return false
	var b64 := trimmed.substr(SHARE_PREFIX.length())
	var raw := Marshalls.base64_to_raw(b64)
	if raw.is_empty():
		return false
	var json := JSON.new()
	if json.parse(raw.get_string_from_utf8()) != OK:
		return false
	return import_scenario_data(json.data)

func list_scenarios() -> Array:
	var names: Array = []
	var dir := DirAccess.open(SCENARIO_DIR)
	if dir == null:
		return names
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			names.append(file_name.trim_suffix(".json"))
		file_name = dir.get_next()
	dir.list_dir_end()
	names.sort()
	return names

# --- Entity ---

func get_entity(entity_id: int) -> SimEntity:
	var sm := _spawn()
	if sm == null:
		return null
	var entities: Dictionary = sm.get_entities()
	if entities.has(entity_id):
		return entities[entity_id]
	return null

func set_entity_field(entity_id: int, field: String, value: Variant) -> bool:
	var entity := get_entity(entity_id)
	if entity == null:
		return false
	match field:
		"display_name": entity.display_name = str(value)
		"health": entity.health = clampf(float(value), 0.0, entity.max_health)
		"max_health": entity.max_health = maxf(1.0, float(value))
		"hunger": entity.hunger = clampf(float(value), 0.0, 1.0)
		"thirst": entity.thirst = clampf(float(value), 0.0, 1.0)
		"warmth": entity.warmth = clampf(float(value), 0.0, 1.0)
		"alive": entity.alive = bool(value)
		"job": entity.job = str(value)
		"village_id":
			var new_vid := int(value)
			var vm := _villages()
			var old_vid := entity.village_id
			if vm:
				if old_vid >= 0:
					vm.remove_member(old_vid, entity_id)
				entity.village_id = new_vid
				if new_vid >= 0:
					vm.add_member(new_vid, entity_id)
			else:
				entity.village_id = new_vid
		"dynasty_id": entity.dynasty_id = int(value)
		"speed": entity.speed = maxf(0.0, float(value))
		"pos_x": entity.position.x = float(value)
		"pos_y": entity.position.y = float(value)
		"building_type": entity.building_type = str(value)
		"completed": entity.completed = bool(value)
		"build_progress": entity.build_progress = maxf(0.0, float(value))
		"raid_target_village_id": entity.raid_target_village_id = int(value)
		_: return false
	EventBus.entity_selected.emit(entity_id)
	return true

func kill_entity(entity_id: int, cause: String = "editor") -> void:
	var sm := _spawn()
	if sm and sm.has_method("kill_entity"):
		var entity := get_entity(entity_id)
		if entity:
			sm.kill_entity(entity, cause)

func delete_entity(entity_id: int) -> void:
	var sm := _spawn()
	if sm and sm.has_method("remove_entity"):
		sm.remove_entity(entity_id)

func spawn_entity_at(type_name: String, pos: Vector2) -> int:
	var sm := _spawn()
	if sm == null:
		return -1
	var entity: SimEntity = sm.spawn_entity(type_name, pos)
	if entity:
		return entity.id
	return -1

# --- Village ---

func get_village(village_id: int) -> VillageManager.Village:
	var vm := _villages()
	if vm:
		return vm.get_village(village_id)
	return null

func set_village_field(village_id: int, field: String, value: Variant) -> bool:
	var village := get_village(village_id)
	if village == null:
		return false
	match field:
		"name": village.name = str(value)
		"mood": village.mood = str(value)
		"faith": village.faith = clampf(float(value), 0.0, 1.0)
		"tech_points": village.tech_points = maxi(0, int(value))
		"religion_id": village.religion_id = str(value)
		"territory_radius": village.territory_radius = maxf(8.0, float(value))
		"food": village.stockpile["food"] = maxi(0, int(value))
		"wood": village.stockpile["wood"] = maxi(0, int(value))
		"leader_id":
			var lid := int(value)
			if lid >= 0 and get_entity(lid) == null:
				return false
			village.leader_id = lid
		"society_type":
			set_village_society_type(village_id, str(value))
		_: return false
	return true

func set_village_law(village_id: int, law_id: String, enabled: bool) -> void:
	var village := get_village(village_id)
	if village == null:
		return
	if enabled and law_id not in village.laws:
		village.laws.append(law_id)
	elif not enabled:
		village.laws.erase(law_id)
	if enabled:
		if law_id == "closed_borders":
			village.laws.erase("open_borders")
		elif law_id == "open_borders":
			village.laws.erase("closed_borders")

func set_village_tech(village_id: int, tech_id: String, enabled: bool) -> void:
	set_village_skill(village_id, tech_id, enabled)

func set_village_skill(village_id: int, skill_id: String, enabled: bool) -> void:
	var village := get_village(village_id)
	if village == null:
		return
	if enabled:
		if skill_id not in village.skills_unlocked:
			village.skills_unlocked.append(skill_id)
	else:
		village.skills_unlocked.erase(skill_id)

func set_village_skill_researchable(village_id: int, skill_id: String, enabled: bool) -> void:
	var village := get_village(village_id)
	if village == null:
		return
	if village.skills_researchable.is_empty():
		var civ := get_node_or_null("/root/CivilizationManager")
		if civ:
			village.skills_researchable = (civ.skill_trees.get("default_researchable", []) as Array).duplicate()
	if enabled:
		if skill_id not in village.skills_researchable:
			village.skills_researchable.append(skill_id)
	else:
		village.skills_researchable.erase(skill_id)

func set_village_society_type(village_id: int, type_id: String) -> void:
	var village := get_village(village_id)
	if village == null:
		return
	var society := get_node_or_null("/root/SocietyManager")
	if society:
		society.set_society_type(village, type_id)
	else:
		village.society_type = type_id

func set_village_priority(village_id: int, priority_key: String, value: float) -> void:
	var village := get_village(village_id)
	if village == null:
		return
	var society := get_node_or_null("/root/SocietyManager")
	if society:
		society.set_priority(village, priority_key, value)
	else:
		village.priorities[priority_key] = clampf(value, 0.0, 1.0)

func set_village_automatic(village_id: int, enabled: bool) -> void:
	var vm := _villages()
	if vm and vm.has_method("set_village_automatic"):
		vm.set_village_automatic(village_id, enabled)

func set_world_automatic(enabled: bool) -> void:
	var vm := _villages()
	if vm and vm.has_method("set_world_automatic"):
		vm.set_world_automatic(enabled)
	else:
		GameConfig.world_automatic = enabled

func set_village_era(village_id: int, era_id: String) -> void:
	var village := get_village(village_id)
	if village == null:
		return
	var era := get_node_or_null("/root/EraManager")
	if era:
		era.set_village_era(village, era_id)

func set_village_era_xp(village_id: int, xp: int) -> void:
	var village := get_village(village_id)
	if village == null:
		return
	village.era_xp = maxi(0, xp)
	var era := get_node_or_null("/root/EraManager")
	if era and era.has_method("sync_era_progress"):
		era.sync_era_progress(village)

func create_village_at(center: Vector2, name: String = "") -> int:
	var vm := _villages()
	if vm == null:
		return -1
	var village: VillageManager.Village = vm.create_village(center, name)
	return village.id

# --- Tile ---

func set_tile_field(world_x: int, world_y: int, field: String, value: Variant) -> bool:
	var wm := _world()
	if wm == null:
		return false
	var props := {field: value}
	return wm.set_tile_properties(world_x, world_y, props)

# --- Relations ---

func set_relation(village_a: int, village_b: int, value: float) -> void:
	var social := _social()
	if social and social.has_method("set_relation_value"):
		social.set_relation_value(village_a, village_b, value)

# --- Time ---

func set_time_state(year: int, season: int, day_in_season: int) -> void:
	var total_days := maxi(0,
		(maxi(1, year) - 1) * GameConfig.DAYS_PER_SEASON * 4
		+ clampi(season, 0, 3) * GameConfig.DAYS_PER_SEASON
		+ clampi(day_in_season, 0, GameConfig.DAYS_PER_SEASON - 1))
	TimeManager.day = float(total_days)
	TimeManager.season = clampi(season, 0, 3)
	TimeManager.year = maxi(1, year)
	TimeManager.time_of_day = 0.5

func set_sim_tick(tick: int) -> void:
	var sm := _spawn()
	if sm:
		sm.sim_tick_count = maxi(0, tick)

# --- Disasters ---

func trigger_disaster(disaster_id: String, village_id: int = -1) -> bool:
	var disasters := _disasters()
	var vm := _villages()
	var sm := _spawn()
	if disasters == null or vm == null or sm == null:
		return false
	return disasters.trigger_disaster_by_id(disaster_id, vm, sm, sm.sim_tick_count, village_id)

# --- Dynasty ---

func rename_dynasty(dynasty_id: int, new_name: String) -> void:
	var dynasty_mgr := _dynasty()
	if dynasty_mgr and dynasty_mgr.dynasties.has(dynasty_id):
		dynasty_mgr.dynasties[dynasty_id]["name"] = new_name

func create_dynasty_for_village(village_id: int, founder_name: String) -> int:
	var dynasty_mgr := _dynasty()
	if dynasty_mgr:
		return dynasty_mgr.create_dynasty(village_id, founder_name)
	return -1

# --- Chronicle ---

func log_chronicle(text: String) -> void:
	ChronicleManager.log_custom(text)

func _main() -> Node:
	var save := get_node_or_null("/root/SaveManager")
	if save and save.main_node:
		return save.main_node
	return get_tree().root.get_node_or_null("Main")

func _spawn() -> Node2D:
	var main := _main()
	return main.spawn_manager if main else null

func _villages() -> VillageManager:
	var main := _main()
	return main.village_manager if main else null

func _world() -> Node2D:
	var main := _main()
	return main.world_manager if main else null

func _social() -> Node:
	return get_node_or_null("/root/SocialManager")

func _civ() -> Node:
	return get_node_or_null("/root/CivilizationManager")

func _dynasty() -> Node:
	return get_node_or_null("/root/DynastyManager")

func _disasters() -> Node:
	return get_node_or_null("/root/DisasterManager")
