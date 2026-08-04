extends Node

const MAPS_PATH := "user://maps/"
const MAP_VERSION := "1.0"
const PROCEDURAL_MAP_ID := ""

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(MAPS_PATH)

func list_maps() -> Array:
	var entries: Array = []
	var dir := DirAccess.open(MAPS_PATH)
	if dir == null:
		return entries
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			var map_id := file_name.trim_suffix(".json")
			var meta := get_map_meta(map_id)
			if not meta.is_empty():
				entries.append(meta)
		file_name = dir.get_next()
	dir.list_dir_end()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("created", 0)) > int(b.get("created", 0))
	)
	return entries

func get_map_meta(map_id: String) -> Dictionary:
	var path := _map_path(map_id)
	if not FileAccess.file_exists(path):
		return {}
	var data := _read_json(path)
	if data.is_empty():
		return {}
	return {
		"id": map_id,
		"name": str(data.get("name", map_id)),
		"created": int(data.get("created", 0)),
		"seed": int(data.get("world", {}).get("seed", 0)),
	}

func get_map_data(map_id: String) -> Dictionary:
	if map_id == "" or map_id == PROCEDURAL_MAP_ID:
		return {}
	var path := _map_path(map_id)
	if not FileAccess.file_exists(path):
		return {}
	return _read_json(path)

func save_map(map_id: String, display_name: String, world_manager: Node2D) -> bool:
	if world_manager == null or not world_manager.has_method("serialize"):
		return false
	var data := {
		"version": MAP_VERSION,
		"id": map_id,
		"name": display_name,
		"created": Time.get_unix_time_from_system(),
		"world": world_manager.serialize(),
	}
	return _write_json(_map_path(map_id), data)

func delete_map(map_id: String) -> bool:
	var path := _map_path(map_id)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		return true
	return false

func create_map_id() -> String:
	return "map_%d" % Time.get_unix_time_from_system()

func apply_map_to_world(world_manager: Node2D, map_id: String) -> bool:
	var data := get_map_data(map_id)
	if data.is_empty():
		return false
	if world_manager.has_method("load_map_snapshot"):
		world_manager.load_map_snapshot(data.get("world", {}))
		return true
	return false

func _map_path(map_id: String) -> String:
	return MAPS_PATH + map_id + ".json"

func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	return json.data

func _write_json(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true
