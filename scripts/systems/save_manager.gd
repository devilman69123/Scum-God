extends Node

var main_node: Node = null

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(GameConfig.SAVE_PATH)

func save_game(slot: String = GameConfig.SAVE_SLOT_DEFAULT) -> bool:
	if main_node == null:
		push_error("SaveManager: main_node not set")
		return false

	var save_data := {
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

	var path := GameConfig.SAVE_PATH + slot + ".json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Failed to open save file: " + path)
		return false
	file.store_string(JSON.stringify(save_data, "\t"))
	file.close()
	EventBus.game_saved.emit(slot)
	ChronicleManager.log_custom("The world was saved.")
	return true

func load_game(slot: String = GameConfig.SAVE_SLOT_DEFAULT) -> bool:
	if main_node == null:
		push_error("SaveManager: main_node not set")
		return false

	var path := GameConfig.SAVE_PATH + slot + ".json"
	if not FileAccess.file_exists(path):
		push_error("Save file not found: " + path)
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	file.close()
	if err != OK:
		push_error("Failed to parse save file")
		return false

	var data: Dictionary = json.data
	var version: String = data.get("version", "0.0.0")
	if version != GameConfig.SAVE_VERSION:
		push_warning("Save version %s differs from current %s — loading best-effort" % [version, GameConfig.SAVE_VERSION])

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

	EventBus.game_loaded.emit(slot)
	ChronicleManager.log_custom("The world was loaded from a save.")
	return true

func load_from_data(data: Dictionary) -> bool:
	if main_node == null:
		push_error("SaveManager: main_node not set")
		return false
	var version: String = data.get("version", "0.0.0")
	if version != GameConfig.SAVE_VERSION:
		push_warning("Save version %s differs from current %s — loading best-effort" % [version, GameConfig.SAVE_VERSION])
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
	EventBus.game_loaded.emit("scenario")
	return true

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

func _social() -> Node:
	return get_node_or_null("/root/SocialManager")

func _civ() -> Node:
	return get_node_or_null("/root/CivilizationManager")

func _dynasty() -> Node:
	return get_node_or_null("/root/DynastyManager")

func _disasters() -> Node:
	return get_node_or_null("/root/DisasterManager")
