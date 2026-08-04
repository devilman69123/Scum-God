extends Node

var config: Dictionary = {}
var relations: Dictionary = {}
var _trespass_cooldowns: Dictionary = {}

func _ready() -> void:
	apply_config(ModLoader.load_json("social.json"))

func apply_config(data: Dictionary) -> void:
	var defaults := {
		"territory_radius_base": 24,
		"trespass_grudge": 0.08,
		"trespass_cooldown_ticks": 50,
		"raid_grudge": 0.45,
		"raid_cooldown_ticks": 300,
		"raid_min_members": 2,
		"raid_party_size": 3,
		"raid_food_steal_max": 5,
		"raid_food_need_threshold": 8,
		"raid_relation_threshold": -0.15,
		"raid_casualty_chance": 0.12,
		"founding_min_humans": 5,
		"founding_cluster_radius": 14,
		"founding_min_distance": 40,
		"founding_duration_ticks": 160,
		"founding_check_interval_ticks": 80,
		"village_ai_interval_ticks": 40,
	}
	config = defaults.duplicate()
	for key in data:
		config[key] = data[key]

func set_relation_value(village_a: int, village_b: int, value: float) -> void:
	if village_a == village_b:
		return
	var key := _pair_key(village_a, village_b)
	relations[key] = clampf(value, -1.0, 1.0)
	EventBus.relation_changed.emit(village_a, village_b, float(relations[key]))

func _pair_key(a: int, b: int) -> String:
	if a > b:
		var tmp := a
		a = b
		b = tmp
	return "%d:%d" % [a, b]

func get_relation(village_a: int, village_b: int) -> float:
	if village_a == village_b:
		return 1.0
	return float(relations.get(_pair_key(village_a, village_b), 0.0))

func modify_relation(village_a: int, village_b: int, delta: float, reason: String = "") -> void:
	if village_a == village_b:
		return
	var key := _pair_key(village_a, village_b)
	var value: float = clampf(float(relations.get(key, 0.0)) + delta, -1.0, 1.0)
	relations[key] = value
	EventBus.relation_changed.emit(village_a, village_b, value)
	if reason != "":
		var chronicle := get_node_or_null("/root/ChronicleManager")
		if chronicle and absf(delta) >= 0.05:
			chronicle.log_relation_shift(village_a, village_b, delta, reason)

func on_border_trespass(trespasser_village: int, owner_village: int, tick: int) -> void:
	var key := "%d>%d" % [trespasser_village, owner_village]
	var cooldown: int = int(config.get("trespass_cooldown_ticks", 50))
	if _trespass_cooldowns.has(key):
		if tick - int(_trespass_cooldowns[key]) < cooldown:
			return
	_trespass_cooldowns[key] = tick
	modify_relation(trespasser_village, owner_village, -float(config.get("trespass_grudge", 0.08)), "border trespass")

func on_border_violation(trespasser_village: int, owner_village: int, tick: int) -> void:
	var key := "%d>%d" % [trespasser_village, owner_village]
	var cooldown: int = int(config.get("trespass_cooldown_ticks", 50))
	if _trespass_cooldowns.has(key):
		if tick - int(_trespass_cooldowns[key]) < cooldown:
			return
	_trespass_cooldowns[key] = tick
	modify_relation(
		trespasser_village,
		owner_village,
		-float(config.get("border_violation_grudge", 0.18)),
		"border violation"
	)

func on_enslavement(origin_village: int, owner_village: int, tick: int) -> void:
	if origin_village < 0 or owner_village < 0 or origin_village == owner_village:
		return
	var key := "%d>%d" % [origin_village, owner_village]
	var cooldown: int = int(config.get("enslavement_cooldown_ticks", 80))
	if _trespass_cooldowns.has(key):
		if tick - int(_trespass_cooldowns[key]) < cooldown:
			return
	_trespass_cooldowns[key] = tick
	modify_relation(
		origin_village,
		owner_village,
		-float(config.get("enslavement_grudge", 0.35)),
		"enslavement"
	)

func on_raid(attacker_village: int, defender_village: int, food_stolen: int) -> void:
	var grudge: float = float(config.get("raid_grudge", 0.45))
	modify_relation(defender_village, attacker_village, -grudge, "raid")
	modify_relation(attacker_village, defender_village, -grudge * 0.25, "raid aftermath")
	EventBus.raid_resolved.emit(attacker_village, defender_village, food_stolen)

func find_raid_target(attacker_id: int, village_manager: VillageManager) -> int:
	var best_id := -1
	var best_score := INF
	var threshold: float = float(config.get("raid_relation_threshold", -0.15))
	for vid in village_manager.villages:
		if vid == attacker_id:
			continue
		var relation: float = get_relation(attacker_id, vid)
		if relation > threshold:
			continue
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null:
			continue
		if int(village.stockpile.get("food", 0)) <= 0:
			continue
		var attacker: VillageManager.Village = village_manager.get_village(attacker_id)
		if attacker == null:
			continue
		var dist: float = attacker.center.distance_to(village.center)
		var score: float = dist - relation * 20.0
		if score < best_score:
			best_score = score
			best_id = vid
	return best_id

func serialize() -> Dictionary:
	return {
		"relations": relations.duplicate(),
		"trespass_cooldowns": _trespass_cooldowns.duplicate(),
	}

func deserialize(data: Dictionary) -> void:
	relations = data.get("relations", {}).duplicate()
	_trespass_cooldowns = data.get("trespass_cooldowns", {}).duplicate()
