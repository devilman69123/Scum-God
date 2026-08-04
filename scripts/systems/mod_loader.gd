extends Node

const MOD_DATA_DIR := "user://mods/data/"
const BUILTIN_DATA_DIR := "res://data/"

const DATA_FILES: Array = [
	"social.json",
	"civilization.json",
	"disasters.json",
	"buildings.json",
	"spawn_tables.json",
	"biomes.json",
	"skill_trees.json",
	"society.json",
	"eras.json",
	"jobs.json",
]

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(MOD_DATA_DIR)

func get_data_path(filename: String) -> String:
	var mod_path := MOD_DATA_DIR + filename
	if FileAccess.file_exists(mod_path):
		return mod_path
	return BUILTIN_DATA_DIR + filename

func load_json(filename: String) -> Dictionary:
	var merged := _load_json_file(BUILTIN_DATA_DIR + filename)
	var mod_path := MOD_DATA_DIR + filename
	if FileAccess.file_exists(mod_path):
		var overlay := _load_json_file(mod_path)
		merged = _deep_merge(merged, overlay)
	return merged

func save_mod_json(filename: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(MOD_DATA_DIR)
	var path := MOD_DATA_DIR + filename
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true

func export_mod_template(filename: String) -> bool:
	if filename not in DATA_FILES:
		return false
	return save_mod_json(filename, load_json(filename))

func list_mod_overrides() -> Array:
	var overrides: Array = []
	for filename in DATA_FILES:
		if FileAccess.file_exists(MOD_DATA_DIR + filename):
			overrides.append(filename)
	return overrides

func reload_game_data() -> void:
	var social := get_node_or_null("/root/SocialManager")
	if social and social.has_method("apply_config"):
		social.apply_config(load_json("social.json"))
	var civ := get_node_or_null("/root/CivilizationManager")
	if civ and civ.has_method("apply_config"):
		civ.apply_config(load_json("civilization.json"))
	if civ and civ.has_method("reload_skill_trees"):
		civ.reload_skill_trees()
	var disasters := get_node_or_null("/root/DisasterManager")
	if disasters and disasters.has_method("apply_config"):
		disasters.apply_config(load_json("disasters.json"))
	var society := get_node_or_null("/root/SocietyManager")
	if society and society.has_method("reload_config"):
		society.reload_config()
	var era := get_node_or_null("/root/EraManager")
	if era and era.has_method("reload_config"):
		era.reload_config()
	var main := _main()
	if main:
		if main.spawn_manager and main.spawn_manager.has_method("reload_data_tables"):
			main.spawn_manager.reload_data_tables()
		if main.world_manager and main.world_manager.has_method("reload_biomes"):
			main.world_manager.reload_biomes()

func _main() -> Node:
	var save := get_node_or_null("/root/SaveManager")
	if save and save.main_node:
		return save.main_node
	return get_tree().root.get_node_or_null("Main")

func _load_json_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return {}
	return json.data if json.data is Dictionary else {}

func _deep_merge(base: Dictionary, overlay: Dictionary) -> Dictionary:
	var result := base.duplicate(true)
	for key in overlay:
		var overlay_val = overlay[key]
		if result.has(key) and result[key] is Dictionary and overlay_val is Dictionary:
			result[key] = _deep_merge(result[key], overlay_val)
		else:
			result[key] = overlay_val
	return result
