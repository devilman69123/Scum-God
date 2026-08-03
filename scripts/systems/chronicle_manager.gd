extends Node

var entries: Array = []
const MAX_ENTRIES: int = 200

func _ready() -> void:
	EventBus.entity_died.connect(_on_entity_died)
	EventBus.building_completed.connect(_on_building_completed)

func get_year() -> int:
	return TimeManager.get_year()

func log_birth(name: String, pos: Vector2) -> void:
	_add("Year %d: %s was born near (%d, %d)." % [get_year(), name, int(pos.x), int(pos.y)])

func log_death(name: String, cause: String) -> void:
	_add("Year %d: %s died of %s." % [get_year(), name, cause])

func log_village_founded(village_name: String, center: Vector2) -> void:
	_add("Year %d: %s was founded at (%d, %d)." % [get_year(), village_name, int(center.x), int(center.y)])

func log_building_completed(building_type: String, pos: Vector2) -> void:
	_add("Year %d: A %s was completed at (%d, %d)." % [get_year(), building_type, int(pos.x), int(pos.y)])

func log_custom(text: String) -> void:
	_add("Year %d: %s" % [get_year(), text])

func log_leader_elected(village_name: String, leader_name: String) -> void:
	_add("Year %d: %s became leader of %s." % [get_year(), leader_name, village_name])

func log_raid(attacker_name: String, defender_name: String, food_stolen: int) -> void:
	_add("Year %d: %s raided %s and stole %d food." % [get_year(), attacker_name, defender_name, food_stolen])

func log_relation_shift(village_a: int, village_b: int, delta: float, reason: String) -> void:
	if absf(delta) < 0.08:
		return
	var tone := "grew tense" if delta < 0 else "improved"
	_add("Year %d: Relations between villages %d and %d %s (%s)." % [get_year(), village_a, village_b, tone, reason])

func log_trade(village_a: String, village_b: String) -> void:
	_add("Year %d: %s traded goods with %s." % [get_year(), village_a, village_b])

func log_tech_unlocked(village_name: String, tech_name: String) -> void:
	_add("Year %d: %s discovered %s." % [get_year(), village_name, tech_name])

func _add(text: String) -> void:
	entries.append(text)
	if entries.size() > MAX_ENTRIES:
		entries.pop_front()
	EventBus.chronicle_entry_added.emit(get_year(), text)

func _on_entity_died(_entity_id: int) -> void:
	pass

func _on_building_completed(_building_id: String, _wx: int, _wy: int) -> void:
	pass

func get_recent(count: int = 10) -> Array:
	var start := maxi(0, entries.size() - count)
	return entries.slice(start)

func serialize() -> Dictionary:
	return {"entries": entries}

func deserialize(data: Dictionary) -> void:
	entries = data.get("entries", [])
