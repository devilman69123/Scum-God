extends Node

const SETTINGS_PATH := "user://settings.json"

var master_volume: float = 0.75
var sfx_enabled: bool = true
var default_sim_speed_index: int = 1
var draw_need_bars: bool = false
var world_automatic_default: bool = false

func _ready() -> void:
	load_settings()
	apply_settings()

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return
	var data: Dictionary = json.data
	master_volume = clampf(float(data.get("master_volume", master_volume)), 0.0, 1.0)
	sfx_enabled = bool(data.get("sfx_enabled", sfx_enabled))
	default_sim_speed_index = clampi(int(data.get("default_sim_speed_index", default_sim_speed_index)), 0, 3)
	draw_need_bars = bool(data.get("draw_need_bars", draw_need_bars))
	world_automatic_default = bool(data.get("world_automatic_default", world_automatic_default))

func save_settings() -> bool:
	var data := {
		"master_volume": master_volume,
		"sfx_enabled": sfx_enabled,
		"default_sim_speed_index": default_sim_speed_index,
		"draw_need_bars": draw_need_bars,
		"world_automatic_default": world_automatic_default,
	}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true

func apply_settings() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.enabled = sfx_enabled
		audio.volume_db = lerpf(-40.0, -4.0, master_volume)
	GameConfig.draw_need_bars = draw_need_bars
	GameConfig.world_automatic = world_automatic_default

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply_settings()
	save_settings()

func set_sfx_enabled(value: bool) -> void:
	sfx_enabled = value
	apply_settings()
	save_settings()

func set_default_sim_speed_index(value: int) -> void:
	default_sim_speed_index = clampi(value, 0, 3)
	save_settings()

func set_draw_need_bars(value: bool) -> void:
	draw_need_bars = value
	apply_settings()
	save_settings()

func set_world_automatic_default(value: bool) -> void:
	world_automatic_default = value
	apply_settings()
	save_settings()
