extends Node

enum LaunchMode { MENU, NEW_GAME, LOAD_GAME, MAP_CREATOR }

var launch_mode: LaunchMode = LaunchMode.MENU
var save_slot: String = ""
var map_id: String = ""
var world_seed: int = -1
var save_display_name: String = ""
var skip_starter_content: bool = false

func reset() -> void:
	launch_mode = LaunchMode.MENU
	save_slot = ""
	map_id = ""
	world_seed = -1
	save_display_name = ""
	skip_starter_content = false

func begin_new_game(slot: String, display_name: String, map: String = "", seed: int = -1) -> void:
	reset()
	launch_mode = LaunchMode.NEW_GAME
	save_slot = slot
	save_display_name = display_name
	map_id = map
	world_seed = seed
	skip_starter_content = false

func begin_load_game(slot: String) -> void:
	reset()
	launch_mode = LaunchMode.LOAD_GAME
	save_slot = slot
	skip_starter_content = true

func begin_map_creator() -> void:
	reset()
	launch_mode = LaunchMode.MAP_CREATOR

func create_new_slot_id() -> String:
	return "slot_%d" % Time.get_unix_time_from_system()
