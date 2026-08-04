extends Node

var prefixes: Array = []
var suffixes: Array = []
var titles: Array = []
var used_names: Dictionary = {}

func _ready() -> void:
	_load_names()

func _load_names() -> void:
	var file := FileAccess.open("res://data/names.json", FileAccess.READ)
	if file == null:
		_set_defaults()
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		_set_defaults()
		return
	var data: Dictionary = json.data
	prefixes = data.get("prefixes", [])
	suffixes = data.get("suffixes", [])
	titles = data.get("titles", [])
	if prefixes.is_empty() or suffixes.is_empty():
		_set_defaults()

func _set_defaults() -> void:
	prefixes = ["Mor", "Kel", "Tha", "Bri", "Sol"]
	suffixes = ["a", "en", "is", "or", "us"]
	titles = ["the Bold", "the Wise"]

func generate_name() -> String:
	if prefixes.is_empty() or suffixes.is_empty():
		_set_defaults()
	var attempts := 0
	while attempts < 50:
		var gen_name: String = prefixes[randi() % prefixes.size()] + suffixes[randi() % suffixes.size()]
		if randf() < 0.15:
			gen_name += " " + titles[randi() % titles.size()]
		if not used_names.has(gen_name):
			used_names[gen_name] = true
			return gen_name
		attempts += 1
	return "Wanderer%d" % randi() % 1000

func reset() -> void:
	used_names.clear()

func serialize() -> Dictionary:
	return {"used_names": used_names.keys()}

func deserialize(data: Dictionary) -> void:
	used_names.clear()
	for name in data.get("used_names", []):
		used_names[name] = true
