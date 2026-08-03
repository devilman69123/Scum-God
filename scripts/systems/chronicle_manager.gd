extends Node

var entries: Array = []
const MAX_ENTRIES: int = 200

const CATEGORY_COLORS: Dictionary = {
	"birth": "#9fd89f",
	"death": "#d49a9a",
	"war": "#ff7070",
	"trade": "#e8c048",
	"disaster": "#ff9944",
	"dynasty": "#c9a0ff",
	"village": "#88ccee",
	"building": "#d4b896",
	"relation": "#b0b8d0",
	"custom": "#f5e6c8",
}

func _ready() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.entity_died.connect(_on_entity_died)
		bus.building_completed.connect(_on_building_completed)

func get_year() -> int:
	var time_mgr := get_node_or_null("/root/TimeManager")
	if time_mgr:
		return time_mgr.get_year()
	return 0

func log_birth(name: String, pos: Vector2) -> void:
	_add("Year %d: %s was born near (%d, %d)." % [get_year(), name, int(pos.x), int(pos.y)], "birth")

func log_death(name: String, cause: String) -> void:
	_add("Year %d: %s died of %s." % [get_year(), name, cause], "death")

func log_village_founded(village_name: String, center: Vector2) -> void:
	_add("Year %d: %s was founded at (%d, %d)." % [get_year(), village_name, int(center.x), int(center.y)], "village")

func log_building_completed(building_type: String, pos: Vector2) -> void:
	_add("Year %d: A %s was completed at (%d, %d)." % [get_year(), building_type, int(pos.x), int(pos.y)], "building")

func log_custom(text: String) -> void:
	_add("Year %d: %s" % [get_year(), text], "custom")

func log_leader_elected(village_name: String, leader_name: String) -> void:
	_add("Year %d: %s became leader of %s." % [get_year(), leader_name, village_name], "dynasty")

func log_raid(attacker_name: String, defender_name: String, food_stolen: int) -> void:
	_add("Year %d: %s raided %s and stole %d food." % [get_year(), attacker_name, defender_name, food_stolen], "war")

func log_relation_shift(village_a: int, village_b: int, delta: float, reason: String) -> void:
	if absf(delta) < 0.08:
		return
	var tone := "grew tense" if delta < 0 else "improved"
	_add("Year %d: Relations between villages %d and %d %s (%s)." % [get_year(), village_a, village_b, tone, reason], "relation")

func log_trade(village_a: String, village_b: String) -> void:
	_add("Year %d: %s traded goods with %s." % [get_year(), village_a, village_b], "trade")

func log_tech_unlocked(village_name: String, tech_name: String) -> void:
	_add("Year %d: %s discovered %s." % [get_year(), village_name, tech_name], "village")

func log_dynasty_founded(dynasty_name: String, founder_name: String) -> void:
	_add("Year %d: The %s was founded by %s." % [get_year(), dynasty_name, founder_name], "dynasty")

func log_disaster(disaster_name: String, village_name: String) -> void:
	_add("Year %d: %s struck %s." % [get_year(), disaster_name, village_name], "disaster")

func _add(text: String, category: String = "custom") -> void:
	var entry := {
		"year": get_year(),
		"text": text,
		"category": category,
	}
	entries.append(entry)
	if entries.size() > MAX_ENTRIES:
		entries.pop_front()
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.chronicle_entry_added.emit(entry.year, text)

func _on_entity_died(_entity_id: int) -> void:
	pass

func _on_building_completed(_building_id: String, _wx: int, _wy: int) -> void:
	pass

func get_recent(count: int = 10) -> Array:
	var start := maxi(0, entries.size() - count)
	var slice: Array = entries.slice(start)
	var lines: Array = []
	for entry in slice:
		if entry is Dictionary:
			lines.append(entry.get("text", ""))
		else:
			lines.append(str(entry))
	return lines

func get_recent_formatted(count: int = 20) -> String:
	var start := maxi(0, entries.size() - count)
	var lines: Array = []
	for entry in entries.slice(start):
		if entry is Dictionary:
			var category: String = entry.get("category", "custom")
			var color: String = CATEGORY_COLORS.get(category, CATEGORY_COLORS.custom)
			lines.append("[color=%s]%s[/color]" % [color, entry.get("text", "")])
		else:
			lines.append(str(entry))
	return "\n".join(lines)

func serialize() -> Dictionary:
	return {"entries": entries.duplicate(true)}

func deserialize(data: Dictionary) -> void:
	entries.clear()
	for entry in data.get("entries", []):
		if entry is Dictionary:
			entries.append(entry.duplicate(true))
		elif entry is String:
			entries.append({"year": 0, "text": entry, "category": "custom"})
