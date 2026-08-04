extends Node

var config: Dictionary = {}
var _trade_cooldowns: Dictionary = {}
var _tech_accum: int = 0
var _trade_accum: int = 0
var _faith_accum: int = 0

func _ready() -> void:
	apply_config(_load_config_data())

func apply_config(data: Dictionary) -> void:
	var defaults := {
		"trade_min_relation": 0.25,
		"trade_interval_ticks": 60,
		"trade_food_amount": 3,
		"trade_wood_amount": 2,
		"trade_relation_bonus": 0.05,
		"tech_tick_interval": 100,
		"tech_points_per_member": 1,
		"tech_points_per_surplus_food": 1,
		"faith_growth_per_tick": 0.002,
		"tithe_faith_multiplier": 2.0,
		"same_religion_relation_bonus": 0.08,
		"default_laws": ["communal_stores"],
		"religions": [],
		"laws": [],
		"techs": [],
	}
	config = defaults.duplicate()
	for key in data:
		config[key] = data[key]

func _load_config_data() -> Dictionary:
	var defaults := {
		"trade_min_relation": 0.25,
		"trade_interval_ticks": 60,
		"trade_food_amount": 3,
		"trade_wood_amount": 2,
		"trade_relation_bonus": 0.05,
		"tech_tick_interval": 100,
		"tech_points_per_member": 1,
		"tech_points_per_surplus_food": 1,
		"faith_growth_per_tick": 0.002,
		"tithe_faith_multiplier": 2.0,
		"same_religion_relation_bonus": 0.08,
		"default_laws": ["communal_stores"],
		"religions": [],
		"laws": [],
		"techs": [],
	}
	var result := defaults.duplicate()
	var mod_loader := get_node_or_null("/root/ModLoader")
	var raw: Dictionary = mod_loader.load_json("civilization.json") if mod_loader else {}
	if raw.is_empty():
		var file := FileAccess.open("res://data/civilization.json", FileAccess.READ)
		if file:
			var json := JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				raw = json.data
	for key in raw:
		result[key] = raw[key]
	return result

func init_village(village: VillageManager.Village, village_manager: VillageManager) -> void:
	if village.religion_id == "":
		var religions: Array = config.get("religions", [])
		if religions.is_empty():
			village.religion_id = "unknown"
		else:
			var pick: Dictionary = religions[village.id % religions.size()]
			village.religion_id = pick.get("id", "unknown")
		_apply_religion_to_neighbors(village, village_manager)
	if village.laws.is_empty():
		village.laws = (config.get("default_laws", []) as Array).duplicate()

func _apply_religion_to_neighbors(village: VillageManager.Village, village_manager: VillageManager) -> void:
	var social := get_node_or_null("/root/SocialManager")
	if social == null:
		return
	var bonus: float = float(config.get("same_religion_relation_bonus", 0.08))
	for other_id in village_manager.villages:
		if other_id == village.id:
			continue
		var other: VillageManager.Village = village_manager.get_village(other_id)
		if other and other.religion_id == village.religion_id and other.religion_id != "":
			social.modify_relation(village.id, other_id, bonus, "shared faith")

func tick(village_manager: VillageManager, sim_tick: int) -> void:
	if village_manager == null:
		return
	_tech_accum += 1
	var tech_interval: int = int(config.get("tech_tick_interval", 100))
	if tech_interval > 0 and _tech_accum >= tech_interval:
		_tech_accum = 0
		_tick_tech(village_manager)
	_faith_accum += 1
	if _faith_accum >= 20:
		_faith_accum = 0
		_tick_faith(village_manager)
	_trade_accum += 1
	var trade_interval: int = int(config.get("trade_interval_ticks", 60))
	if trade_interval > 0 and _trade_accum >= trade_interval:
		_trade_accum = 0
		_tick_trade(village_manager, sim_tick)

func _tick_faith(village_manager: VillageManager) -> void:
	var growth: float = float(config.get("faith_growth_per_tick", 0.002))
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null:
			continue
		var rate: float = growth
		if village.has_law("tithe"):
			rate *= float(config.get("tithe_faith_multiplier", 2.0))
		village.faith = clampf(village.faith + rate, 0.0, 1.0)

func _tick_tech(village_manager: VillageManager) -> void:
	var per_member: int = int(config.get("tech_points_per_member", 1))
	var per_food: int = int(config.get("tech_points_per_surplus_food", 1))
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null:
			continue
		var members: int = village_manager.get_live_member_count(vid)
		var food: int = int(village.stockpile.get("food", 0))
		var food_need: int = 8
		var surplus: int = maxi(0, food - food_need)
		village.tech_points += members * per_member + surplus * per_food
		_try_research(village)

func _try_research(village: VillageManager.Village) -> void:
	for entry in config.get("techs", []):
		var tech_id: String = entry.get("id", "")
		if tech_id == "" or tech_id in village.tech_unlocked:
			continue
		var cost: int = int(entry.get("cost", 99))
		if village.tech_points < cost:
			continue
		village.tech_points -= cost
		village.tech_unlocked.append(tech_id)
		var bus := get_node_or_null("/root/EventBus")
		if bus:
			bus.tech_unlocked.emit(village.id, tech_id)
		var chronicle := get_node_or_null("/root/ChronicleManager")
		if chronicle:
			chronicle.log_tech_unlocked(village.name, entry.get("name", tech_id))
		return

func _tick_trade(village_manager: VillageManager, sim_tick: int) -> void:
	var social := get_node_or_null("/root/SocialManager")
	if social == null:
		return
	var min_relation: float = float(config.get("trade_min_relation", 0.25))
	var food_amt: int = int(config.get("trade_food_amount", 3))
	var wood_amt: int = int(config.get("trade_wood_amount", 2))
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null or not village.has_tech("trade_1"):
			continue
		var partner_id := _find_trade_partner(vid, village_manager, social, min_relation)
		if partner_id < 0:
			continue
		var key := "%d:%d" % [mini(vid, partner_id), maxi(vid, partner_id)]
		if _trade_cooldowns.has(key) and sim_tick - int(_trade_cooldowns[key]) < int(config.get("trade_interval_ticks", 60)):
			continue
		if _execute_trade(vid, partner_id, village_manager, food_amt, wood_amt):
			_trade_cooldowns[key] = sim_tick
			var bonus: float = float(config.get("trade_relation_bonus", 0.05))
			bonus += get_relation_bonus(village)
			bonus += get_relation_bonus(village_manager.get_village(partner_id))
			social.modify_relation(vid, partner_id, bonus, "trade")

func _find_trade_partner(village_id: int, village_manager: VillageManager, social: Node, min_relation: float) -> int:
	var village: VillageManager.Village = village_manager.get_village(village_id)
	if village == null:
		return -1
	var food: int = int(village.stockpile.get("food", 0))
	var wood: int = int(village.stockpile.get("wood", 0))
	var wants_food := food < 6
	var wants_wood := wood < 4
	if not wants_food and not wants_wood:
		return -1
	var best_id := -1
	var best_dist := INF
	for other_id in village_manager.villages:
		if other_id == village_id:
			continue
		if social.get_relation(village_id, other_id) < min_relation:
			continue
		var other: VillageManager.Village = village_manager.get_village(other_id)
		if other == null or not other.has_tech("trade_1"):
			continue
		var other_food: int = int(other.stockpile.get("food", 0))
		var other_wood: int = int(other.stockpile.get("wood", 0))
		var compatible := false
		if wants_food and other_food >= int(config.get("trade_food_amount", 3)) + 2:
			compatible = true
		if wants_wood and other_wood >= int(config.get("trade_wood_amount", 2)) + 1:
			compatible = true
		if not compatible:
			continue
		var dist: float = village.center.distance_to(other.center)
		if dist < best_dist:
			best_dist = dist
			best_id = other_id
	return best_id

func _execute_trade(a_id: int, b_id: int, village_manager: VillageManager, food_amt: int, wood_amt: int) -> bool:
	var a: VillageManager.Village = village_manager.get_village(a_id)
	var b: VillageManager.Village = village_manager.get_village(b_id)
	if a == null or b == null:
		return false
	var a_food: int = int(a.stockpile.get("food", 0))
	var a_wood: int = int(a.stockpile.get("wood", 0))
	var b_food: int = int(b.stockpile.get("food", 0))
	var b_wood: int = int(b.stockpile.get("wood", 0))

	# A buys food by paying wood.
	if a_food < 6 and b_food >= food_amt + 2 and a_wood >= wood_amt:
		var wood_paid: int = village_manager.withdraw(a_id, "wood", wood_amt)
		if wood_paid < wood_amt:
			return false
		var food_taken: int = village_manager.withdraw(b_id, "food", food_amt)
		if food_taken <= 0:
			village_manager.deposit(a_id, "wood", wood_paid)
			return false
		village_manager.deposit(a_id, "food", food_taken)
		village_manager.deposit(b_id, "wood", wood_paid)
		_emit_trade(a, b, a_id, b_id)
		return true

	# A buys wood by paying food.
	if a_wood < 4 and b_wood >= wood_amt + 1 and a_food >= food_amt:
		var food_paid: int = village_manager.withdraw(a_id, "food", food_amt)
		if food_paid < food_amt:
			return false
		var wood_taken: int = village_manager.withdraw(b_id, "wood", wood_amt)
		if wood_taken <= 0:
			village_manager.deposit(a_id, "food", food_paid)
			return false
		village_manager.deposit(a_id, "wood", wood_taken)
		village_manager.deposit(b_id, "food", food_paid)
		_emit_trade(a, b, a_id, b_id)
		return true

	return false

func _emit_trade(a: VillageManager.Village, b: VillageManager.Village, a_id: int, b_id: int) -> void:
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		chronicle.log_trade(a.name, b.name)
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.trade_completed.emit(a_id, b_id)
	var audio := get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_event"):
		audio.play_event("trade")

func get_religion_name(religion_id: String) -> String:
	for entry in config.get("religions", []):
		if entry.get("id", "") == religion_id:
			return entry.get("name", religion_id)
	return religion_id.capitalize()

func get_law_name(law_id: String) -> String:
	for entry in config.get("laws", []):
		if entry.get("id", "") == law_id:
			return entry.get("name", law_id)
	return law_id.capitalize()

func get_tech_name(tech_id: String) -> String:
	for entry in config.get("techs", []):
		if entry.get("id", "") == tech_id:
			return entry.get("name", tech_id)
	return tech_id.capitalize()

func get_diplomacy_stance(relation: float) -> String:
	if relation >= 0.6:
		return "allied"
	if relation >= 0.25:
		return "trading"
	if relation >= -0.15:
		return "neutral"
	return "hostile"

func get_farm_yield_bonus(village: VillageManager.Village) -> int:
	if village == null:
		return 0
	var bonus := 0
	if village.has_tech("agriculture_1"):
		bonus += _tech_effect_int("agriculture_1", "farm_yield_bonus", 1)
	return bonus

func get_food_storage_bonus(village: VillageManager.Village) -> int:
	if village == null:
		return 0
	if village.has_tech("storage_1"):
		return _tech_effect_int("storage_1", "food_storage_bonus", 5)
	return 0

func get_relation_bonus(village: VillageManager.Village) -> float:
	if village == null:
		return 0.0
	if village.has_tech("diplomacy_1"):
		return _tech_effect_float("diplomacy_1", "relation_bonus", 0.1)
	return 0.0

func can_launch_raid(village: VillageManager.Village) -> bool:
	if village == null:
		return true
	return not village.has_law("war_ban")

func ignores_trespass(village: VillageManager.Village) -> bool:
	if village == null:
		return false
	return village.has_law("open_borders")

func get_farm_deposit_amount(village: VillageManager.Village) -> int:
	var amount := GameConfig.FARM_STOCKPILE_YIELD
	if village and village.has_law("communal_stores"):
		amount += 1
	amount += get_farm_yield_bonus(village)
	return amount

func _tech_effect_int(tech_id: String, key: String, fallback: int) -> int:
	for entry in config.get("techs", []):
		if entry.get("id", "") == tech_id:
			var effects: Dictionary = entry.get("effects", {})
			return int(effects.get(key, fallback))
	return fallback

func _tech_effect_float(tech_id: String, key: String, fallback: float) -> float:
	for entry in config.get("techs", []):
		if entry.get("id", "") == tech_id:
			var effects: Dictionary = entry.get("effects", {})
			return float(effects.get(key, fallback))
	return fallback

func serialize() -> Dictionary:
	return {
		"trade_cooldowns": _trade_cooldowns.duplicate(),
		"tech_accum": _tech_accum,
		"trade_accum": _trade_accum,
		"faith_accum": _faith_accum,
	}

func deserialize(data: Dictionary) -> void:
	_trade_cooldowns = data.get("trade_cooldowns", {}).duplicate()
	_tech_accum = int(data.get("tech_accum", 0))
	_trade_accum = int(data.get("trade_accum", 0))
	_faith_accum = int(data.get("faith_accum", 0))
