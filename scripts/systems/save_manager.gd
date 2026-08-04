extends Node

var main_node: Node = null

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(GameConfig.SAVE_PATH)

func write_json_file(path: String, data: Dictionary) -> bool:
	return _write_json_file(path, data)

func read_json_file(path: String) -> Dictionary:
	return _read_json_file(path)

func capture_state(name: String = "") -> Dictionary:
	if main_node == null:
		return {}
	var data := {
		"version": GameConfig.SAVE_VERSION,
		"timestamp": Time.get_unix_time_from_system(),
		"world": main_node.world_manager.serialize(),
		"entities": main_node.spawn_manager.serialize(),
		"villages": main_node.village_manager.serialize(),
		"chronicle": ChronicleManager.serialize(),
		"time": TimeManager.serialize(),
		"names": NameGenerator.serialize(),
		"social": _social().serialize() if _social() else {},
		"civilization": _civ().serialize() if _civ() else {},
		"dynasties": _dynasty().serialize() if _dynasty() else {},
		"disasters": _disasters().serialize() if _disasters() else {},
	}
	if name != "":
		data["name"] = name
	return data

func save_game(slot: String = "", display_name: String = "") -> bool:
	if main_node == null:
		push_error("SaveManager: main_node not set")
		return false
	if slot == "":
		slot = _active_slot()
	if display_name == "":
		var session := get_node_or_null("/root/GameSession")
		if session and session.save_display_name != "":
			display_name = session.save_display_name
	var data := capture_state(display_name)
	data["map_id"] = _active_map_id()
	return _write_json_file(GameConfig.SAVE_PATH + slot + ".json", data)

func list_saves() -> Array:
	var entries: Array = []
	var dir := DirAccess.open(GameConfig.SAVE_PATH)
	if dir == null:
		return entries
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			var slot := file_name.trim_suffix(".json")
			var meta := get_save_meta(slot)
			if not meta.is_empty():
				entries.append(meta)
		file_name = dir.get_next()
	dir.list_dir_end()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("timestamp", 0)) > int(b.get("timestamp", 0))
	)
	return entries

func get_save_meta(slot: String) -> Dictionary:
	var path := GameConfig.SAVE_PATH + slot + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var data := _read_json_file(path)
	if data.is_empty():
		return {}
	return {
		"id": slot,
		"name": str(data.get("name", slot.replace("slot_", "Save "))),
		"timestamp": int(data.get("timestamp", 0)),
		"map_id": str(data.get("map_id", "")),
		"version": str(data.get("version", "")),
	}

func load_game(slot: String = GameConfig.SAVE_SLOT_DEFAULT) -> bool:
	if main_node == null:
		push_error("SaveManager: main_node not set")
		return false
	var path := GameConfig.SAVE_PATH + slot + ".json"
	if not FileAccess.file_exists(path):
		push_error("Save file not found: " + path)
		return false
	var data := _read_json_file(path)
	if data.is_empty():
		return false
	return _apply_save_data(data, slot)

func load_from_data(data: Dictionary) -> bool:
	if main_node == null:
		push_error("SaveManager: main_node not set")
		return false
	return _apply_save_data(data, "scenario")

func has_save(slot: String = GameConfig.SAVE_SLOT_DEFAULT) -> bool:
	return FileAccess.file_exists(GameConfig.SAVE_PATH + slot + ".json")

func delete_save(slot: String = GameConfig.SAVE_SLOT_DEFAULT) -> bool:
	var path := GameConfig.SAVE_PATH + slot + ".json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		return true
	return false

func set_main(node: Node) -> void:
	main_node = node

func _active_slot() -> String:
	var session := get_node_or_null("/root/GameSession")
	if session and session.save_slot != "":
		return session.save_slot
	return GameConfig.SAVE_SLOT_DEFAULT

func _active_map_id() -> String:
	var session := get_node_or_null("/root/GameSession")
	if session:
		return session.map_id
	return ""

func get_active_slot() -> String:
	return _active_slot()

func migrate_save(data: Dictionary) -> Dictionary:
	var version: String = data.get("version", "0.0.0")
	if version == GameConfig.SAVE_VERSION:
		return data
	data["_original_version"] = version
	if version.begins_with("0.5") or version.begins_with("0.4") or version.begins_with("0.3"):
		if not data.has("dynasties"):
			data["dynasties"] = {"next_dynasty_id": 0, "dynasties": {}}
		if not data.has("disasters"):
			data["disasters"] = {"active_disasters": []}
		var entities: Dictionary = data.get("entities", {})
		if not entities.has("active_raids"):
			entities["active_raids"] = {}
		data["entities"] = entities
	data["version"] = GameConfig.SAVE_VERSION
	return data

func _apply_save_data(data: Dictionary, slot_label: String) -> bool:
	var original_version: String = data.get("version", "0.0.0")
	data = migrate_save(data)
	if original_version != GameConfig.SAVE_VERSION:
		push_warning("Save migrated from %s to %s" % [original_version, GameConfig.SAVE_VERSION])

	var was_paused: bool = bool(main_node.spawn_manager.paused)
	main_node.spawn_manager.set_paused(true)

	main_node.world_manager.deserialize(data.get("world", {}))
	main_node.spawn_manager.deserialize(data.get("entities", {}))
	main_node.village_manager.deserialize(data.get("villages", {}))
	ChronicleManager.deserialize(data.get("chronicle", {}))
	TimeManager.deserialize(data.get("time", {}))
	NameGenerator.deserialize(data.get("names", {}))
	var social := _social()
	if social:
		social.deserialize(data.get("social", {}))
	var civ := _civ()
	if civ:
		civ.deserialize(data.get("civilization", {}))
	var dynasty := _dynasty()
	if dynasty:
		dynasty.deserialize(data.get("dynasties", {}))
	var disasters := _disasters()
	if disasters:
		disasters.deserialize(data.get("disasters", {}))

	_validate_after_load()
	main_node.spawn_manager.set_paused(was_paused)

	EventBus.game_loaded.emit(slot_label)
	if slot_label != "scenario":
		ChronicleManager.log_custom("The world was loaded from a save.")
	return true

func _validate_after_load() -> void:
	if main_node == null:
		return
	var sm = main_node.spawn_manager
	var vm = main_node.village_manager
	var entity_map: Dictionary = sm.get_entities()

	for vid in vm.villages:
		var village: VillageManager.Village = vm.get_village(vid)
		if village == null:
			continue
		var live_members: Array = []
		for member_id in village.member_ids:
			if entity_map.has(member_id):
				var member: SimEntity = entity_map[member_id]
				if member.is_human() and member.alive:
					live_members.append(member_id)
					if member.village_id != vid:
						member.village_id = vid
		village.member_ids = live_members
		var live_buildings: Array = []
		for building_id in village.building_ids:
			if entity_map.has(building_id):
				var building: SimEntity = entity_map[building_id]
				if building.is_building():
					live_buildings.append(building_id)
		village.building_ids = live_buildings
		if village.leader_id >= 0:
			if not entity_map.has(village.leader_id):
				vm.pick_leader(vid)
			else:
				var leader: SimEntity = entity_map[village.leader_id]
				if not leader.is_human() or not leader.alive:
					vm.pick_leader(vid)
		elif live_members.size() > 0:
			vm.pick_leader(vid)

	for id in entity_map:
		var entity: SimEntity = entity_map[id]
		if entity.is_human() and entity.alive and entity.village_id >= 0:
			var home: VillageManager.Village = vm.get_village(entity.village_id)
			if home and entity.id not in home.member_ids:
				vm.add_member(entity.village_id, entity.id)
		if entity.home_building_id >= 0 and not entity_map.has(entity.home_building_id):
			entity.home_building_id = -1
		if entity.is_building():
			for i in range(entity.occupants.size() - 1, -1, -1):
				var occupant_id: int = entity.occupants[i]
				if not entity_map.has(occupant_id):
					entity.occupants.remove_at(i)

func _write_json_file(path: String, data: Dictionary) -> bool:
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("Failed to open temp save file: " + tmp_path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var err := DirAccess.rename_absolute(tmp_path, path)
	if err != OK:
		push_error("Failed to finalize save file: " + path)
		return false
	if path.begins_with(GameConfig.SAVE_PATH):
		EventBus.game_saved.emit(path.trim_prefix(GameConfig.SAVE_PATH).trim_suffix(".json"))
		ChronicleManager.log_custom("The world was saved.")
	return true

func _read_json_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Failed to open file: " + path)
		return {}
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	file.close()
	if err != OK or not json.data is Dictionary:
		push_error("Failed to parse JSON: " + path)
		return {}
	return json.data

func _social() -> Node:
	return get_node_or_null("/root/SocialManager")

func _civ() -> Node:
	return get_node_or_null("/root/CivilizationManager")

func _dynasty() -> Node:
	return get_node_or_null("/root/DynastyManager")

func _disasters() -> Node:
	return get_node_or_null("/root/DisasterManager")
