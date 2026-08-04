extends Node

var config: Dictionary = {}
var active_disasters: Array = []
var _check_accum: int = 0

func _ready() -> void:
	apply_config(_load_config_data())

func apply_config(data: Dictionary) -> void:
	config = {
		"check_interval_ticks": 200,
		"base_chance_per_check": 0.04,
		"min_village_members": 2,
		"disasters": [],
	}
	for key in data:
		config[key] = data[key]

func _load_config_data() -> Dictionary:
	var mod_loader := get_node_or_null("/root/ModLoader")
	if mod_loader:
		return mod_loader.load_json("disasters.json")
	var file := FileAccess.open("res://data/disasters.json", FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
		return json.data
	return {}

func trigger_disaster_by_id(disaster_id: String, village_manager: VillageManager, spawn_manager: Node2D, sim_tick: int, village_id: int = -1) -> bool:
	var options: Array = config.get("disasters", [])
	for entry in options:
		if entry.get("id", "") == disaster_id:
			if village_id < 0:
				village_id = _pick_village(village_manager)
			if village_id < 0:
				return false
			_trigger_disaster(entry, village_manager, spawn_manager, sim_tick, village_id)
			return true
	return false

func tick(village_manager: VillageManager, spawn_manager: Node2D, sim_tick: int) -> void:
	_tick_active(village_manager, spawn_manager, sim_tick)
	_check_accum += 1
	var interval: int = int(config.get("check_interval_ticks", 200))
	if interval <= 0 or _check_accum < interval:
		return
	_check_accum = 0
	if village_manager == null or spawn_manager == null:
		return
	if randf() > float(config.get("base_chance_per_check", 0.04)):
		return
	_try_trigger_random(village_manager, spawn_manager, sim_tick)

func get_farm_yield_multiplier(village_id: int = -1) -> float:
	var mult := 1.0
	for disaster in active_disasters:
		if disaster.get("id", "") != "drought":
			continue
		if village_id >= 0 and int(disaster.get("village_id", -1)) != village_id:
			continue
		var effects: Dictionary = disaster.get("effects", {})
		mult = minf(mult, float(effects.get("farm_yield_multiplier", 1.0)))
	return mult

func _tick_active(village_manager: VillageManager, spawn_manager: Node2D, sim_tick: int) -> void:
	var remaining: Array = []
	for disaster in active_disasters:
		var end_tick: int = int(disaster.get("end_tick", 0))
		if end_tick > 0 and sim_tick >= end_tick:
			continue
		if disaster.get("id", "") == "plague":
			var pulse_interval: int = int(disaster.get("effects", {}).get("pulse_interval_ticks", 40))
			var last_pulse: int = int(disaster.get("last_pulse_tick", -pulse_interval))
			if sim_tick - last_pulse >= pulse_interval:
				disaster["last_pulse_tick"] = sim_tick
				_apply_plague_pulse(disaster, village_manager, spawn_manager)
		remaining.append(disaster)
	active_disasters = remaining

func _try_trigger_random(village_manager: VillageManager, spawn_manager: Node2D, sim_tick: int) -> void:
	var options: Array = config.get("disasters", [])
	if options.is_empty():
		return
	var total_weight := 0
	for entry in options:
		total_weight += int(entry.get("weight", 1))
	if total_weight <= 0:
		return
	var roll := randi() % total_weight
	var picked: Dictionary = options[0]
	for entry in options:
		roll -= int(entry.get("weight", 1))
		if roll < 0:
			picked = entry
			break
	_trigger_disaster(picked, village_manager, spawn_manager, sim_tick)

func _trigger_disaster(def: Dictionary, village_manager: VillageManager, spawn_manager: Node2D, sim_tick: int, forced_village_id: int = -1) -> void:
	var disaster_id: String = def.get("id", "")
	var village_id := forced_village_id if forced_village_id >= 0 else _pick_village(village_manager)
	if village_id < 0:
		return
	var village: VillageManager.Village = village_manager.get_village(village_id)
	if village == null:
		return
	var effects: Dictionary = def.get("effects", {})
	var duration: int = int(def.get("duration_ticks", 0))
	var disaster := {
		"id": disaster_id,
		"name": def.get("name", disaster_id),
		"village_id": village_id,
		"center": village.center,
		"effects": effects,
		"end_tick": sim_tick + duration if duration > 0 else 0,
	}
	match disaster_id:
		"drought":
			active_disasters.append(disaster)
		"plague":
			active_disasters.append(disaster)
			disaster["last_pulse_tick"] = sim_tick
			_apply_plague_pulse(disaster, village_manager, spawn_manager)
		"wildfire":
			_destroy_random_building(village, spawn_manager, float(effects.get("building_destroy_chance", 0.35)))
		"blight":
			_destroy_trees_near(village.center, int(effects.get("tree_destroy_count", 4)), spawn_manager, village_manager, village_id)
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		chronicle.log_disaster(def.get("name", disaster_id), village.name)
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.disaster_triggered.emit(disaster_id, village_id)
	var audio := get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_event"):
		audio.play_event("disaster")

func _pick_village(village_manager: VillageManager) -> int:
	var min_members: int = int(config.get("min_village_members", 2))
	var candidates: Array = []
	for vid in village_manager.villages:
		if village_manager.get_live_member_count(vid) >= min_members:
			candidates.append(vid)
	if candidates.is_empty():
		return -1
	return candidates[randi() % candidates.size()]

func _apply_plague_pulse(disaster: Dictionary, village_manager: VillageManager, spawn_manager: Node2D) -> void:
	var village_id: int = disaster.get("village_id", -1)
	if village_id < 0 or not village_manager.villages.has(village_id):
		return
	var radius: float = float(disaster.get("effects", {}).get("village_radius", 28))
	var damage: float = float(disaster.get("effects", {}).get("human_damage", 30))
	var center: Vector2 = disaster.get("center", Vector2.ZERO)
	for id in spawn_manager.get_entities():
		var entity: SimEntity = spawn_manager.get_entities()[id]
		if not entity.is_human() or not entity.alive:
			continue
		if entity.village_id == village_id or entity.position.distance_to(center) <= radius:
			entity.health -= damage
			if entity.health <= 0:
				spawn_manager.kill_entity(entity, "plague")

func _destroy_random_building(village: VillageManager.Village, spawn_manager: Node2D, chance: float) -> void:
	if randf() > chance:
		return
	var candidates: Array = []
	for building_id in village.building_ids:
		if spawn_manager.get_entities().has(building_id):
			var building: SimEntity = spawn_manager.get_entities()[building_id]
			if building.is_building() and building.completed:
				candidates.append(building_id)
	if candidates.is_empty():
		return
	var target_id: int = candidates[randi() % candidates.size()]
	if spawn_manager.has_method("remove_entity"):
		spawn_manager.remove_entity(target_id)

func _destroy_trees_near(center: Vector2, count: int, spawn_manager: Node2D, village_manager: VillageManager = null, village_id: int = -1) -> void:
	var trees: Array = []
	for id in spawn_manager.get_entities():
		var entity: SimEntity = spawn_manager.get_entities()[id]
		if entity.entity_type == SimEntity.EntityType.TREE:
			trees.append({"id": id, "dist": entity.position.distance_to(center)})
	trees.sort_custom(func(a, b): return a.dist < b.dist)
	var removed := 0
	for entry in trees:
		if removed >= count:
			break
		if spawn_manager.has_method("remove_entity"):
			spawn_manager.remove_entity(entry.id)
			removed += 1
	if removed > 0 and village_manager and village_id >= 0:
		village_manager.deposit(village_id, "wood", removed * GameConfig.TREE_WOOD_YIELD)

func serialize() -> Dictionary:
	return {
		"active_disasters": active_disasters.duplicate(true),
		"check_accum": _check_accum,
	}

func deserialize(data: Dictionary) -> void:
	active_disasters = data.get("active_disasters", []).duplicate(true)
	_check_accum = int(data.get("check_accum", 0))
