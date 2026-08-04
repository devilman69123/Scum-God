extends Node

var config: Dictionary = {}
var skill_trees: Dictionary = {}
var _trade_cooldowns: Dictionary = {}
var _tech_accum: int = 0
var _trade_accum: int = 0
var _faith_accum: int = 0

func _ready() -> void:
	_load_all_config()

func _load_all_config() -> void:
	apply_config(_load_config_data())
	_load_skill_trees()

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

func _load_skill_trees() -> void:
	var mod_loader := get_node_or_null("/root/ModLoader")
	var raw: Dictionary = mod_loader.load_json("skill_trees.json") if mod_loader else {}
	if raw.is_empty():
		var file := FileAccess.open("res://data/skill_trees.json", FileAccess.READ)
		if file:
			var json := JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				raw = json.data
	skill_trees = {
		"trees": raw.get("trees", []),
		"skills": raw.get("skills", []),
		"starting_skills": raw.get("starting_skills", []),
		"default_researchable": raw.get("default_researchable", []),
	}
	_merge_legacy_techs()

func _merge_legacy_techs() -> void:
	var skills: Array = skill_trees.get("skills", [])
	var known_ids: Dictionary = {}
	for entry in skills:
		known_ids[entry.get("id", "")] = true
	for entry in config.get("techs", []):
		var tech_id: String = entry.get("id", "")
		if tech_id == "" or known_ids.has(tech_id):
			continue
		skills.append({
			"id": tech_id,
			"name": entry.get("name", tech_id),
			"tree": "tech",
			"cost": entry.get("cost", 5),
			"prerequisites": [],
			"effects": entry.get("effects", {}),
			"description": entry.get("description", ""),
		})
	skill_trees["skills"] = skills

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
	if village.skills_unlocked.is_empty():
		for skill_id in skill_trees.get("starting_skills", []):
			if skill_id not in village.skills_unlocked:
				village.skills_unlocked.append(skill_id)
	if village.skills_researchable.is_empty():
		village.skills_researchable = (skill_trees.get("default_researchable", []) as Array).duplicate()
	var era := get_node_or_null("/root/EraManager")
	if era and era.has_method("init_village"):
		era.init_village(village)

func get_era_manager() -> Node:
	return get_node_or_null("/root/EraManager")

func get_trees() -> Array:
	return skill_trees.get("trees", [])

func get_skills() -> Array:
	return skill_trees.get("skills", [])

func get_skill_def(skill_id: String) -> Dictionary:
	for entry in get_skills():
		if entry.get("id", "") == skill_id:
			return entry
	return {}

func get_skills_by_tree(tree_id: String) -> Array:
	var result: Array = []
	for entry in get_skills():
		if entry.get("tree", "") == tree_id:
			result.append(entry)
	return result

func get_tree_name(tree_id: String) -> String:
	for entry in get_trees():
		if entry.get("id", "") == tree_id:
			return entry.get("name", tree_id)
	return tree_id.capitalize()

func get_skill_name(skill_id: String) -> String:
	var def := get_skill_def(skill_id)
	if def.is_empty():
		return skill_id.capitalize()
	return def.get("name", skill_id)

func get_tech_name(tech_id: String) -> String:
	return get_skill_name(tech_id)

func prerequisites_met(village: VillageManager.Village, skill_id: String) -> bool:
	var def := get_skill_def(skill_id)
	if def.is_empty():
		return true
	for prereq in def.get("prerequisites", []):
		if not village.has_skill(str(prereq)):
			return false
	return true

func can_research(village: VillageManager.Village, skill_id: String) -> bool:
	if village == null or village.has_skill(skill_id):
		return false
	if not village.can_research_skill(skill_id):
		return false
	if not prerequisites_met(village, skill_id):
		return false
	var era := get_era_manager()
	if era and era.has_method("skill_available_in_era"):
		if not era.skill_available_in_era(get_skill_def(skill_id), village):
			return false
	var cost: int = int(get_skill_def(skill_id).get("cost", 0))
	return village.tech_points >= cost

func knows_crop(village: VillageManager.Village, crop_subtype: String) -> bool:
	if village == null or crop_subtype == "":
		return false
	for skill_id in village.skills_unlocked:
		var effects: Dictionary = get_skill_def(skill_id).get("effects", {})
		if str(effects.get("unlock_crop", "")) == crop_subtype:
			return true
	return false

func can_build(village: VillageManager.Village, building_id: String) -> bool:
	if village == null:
		return true
	if building_id in ["hut", "village_hq"]:
		return true
	if not building_requires_unlock(building_id):
		return true
	for skill_id in village.skills_unlocked:
		var effects: Dictionary = get_skill_def(skill_id).get("effects", {})
		if str(effects.get("can_build", "")) == building_id:
			return true
	return false

func building_requires_unlock(building_id: String) -> bool:
	for entry in get_skills():
		if str(entry.get("effects", {}).get("can_build", "")) == building_id:
			return true
	return false

func get_building_unlock_skill(building_id: String) -> String:
	for entry in get_skills():
		if str(entry.get("effects", {}).get("can_build", "")) == building_id:
			return str(entry.get("id", ""))
	return ""

func get_placeable_buildings() -> Array:
	var spawn_manager := get_node_or_null("/root/Main/SpawnManager")
	var building_defs: Dictionary = {}
	if spawn_manager and spawn_manager.has_method("get_building_defs"):
		building_defs = spawn_manager.get_building_defs()
	else:
		var file := FileAccess.open("res://data/buildings.json", FileAccess.READ)
		if file:
			var json := JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				for entry in json.data.get("buildings", []):
					building_defs[entry.get("id", "")] = entry
	var result: Array = []
	for building_id in building_defs:
		var def: Dictionary = building_defs[building_id]
		if bool(def.get("is_village_hq", false)):
			continue
		if def.get("god_placeable", true) == false:
			continue
		result.append({
			"id": building_id,
			"name": def.get("name", building_id),
			"requires_unlock": building_requires_unlock(building_id),
			"unlock_skill": get_building_unlock_skill(building_id),
		})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	return result

func can_produce_unit(village: VillageManager.Village, unit_id: String) -> bool:
	if village == null:
		return false
	match unit_id:
		"boat":
			return has_ability(village, "enables_boat")
		"horse":
			return can_build(village, "horse_ranch")
		"cart":
			return has_ability(village, "enables_cart")
	return false

func find_trade_partner(village_id: int, village_manager: VillageManager) -> int:
	var social := get_node_or_null("/root/SocialManager")
	if social == null:
		return -1
	var min_relation: float = float(config.get("trade_min_relation", 0.25))
	return _find_trade_partner(village_id, village_manager, social, min_relation)

func try_trade_between(village_id: int, partner_id: int, village_manager: VillageManager, sim_tick: int) -> bool:
	if village_manager == null or partner_id < 0:
		return false
	var food_amt: int = int(config.get("trade_food_amount", 3))
	var wood_amt: int = int(config.get("trade_wood_amount", 2))
	var key := "%d:%d" % [mini(village_id, partner_id), maxi(village_id, partner_id)]
	if _trade_cooldowns.has(key) and sim_tick - int(_trade_cooldowns[key]) < int(config.get("trade_interval_ticks", 60)):
		return false
	if not _execute_trade(village_id, partner_id, village_manager, food_amt, wood_amt):
		return false
	_trade_cooldowns[key] = sim_tick
	var social := get_node_or_null("/root/SocialManager")
	if social:
		var village: VillageManager.Village = village_manager.get_village(village_id)
		var partner: VillageManager.Village = village_manager.get_village(partner_id)
		var bonus: float = float(config.get("trade_relation_bonus", 0.05))
		if village:
			bonus += get_relation_bonus(village)
		if partner:
			bonus += get_relation_bonus(partner)
		social.modify_relation(village_id, partner_id, bonus, "trade")
	return true

func has_ability(village: VillageManager.Village, ability_key: String) -> bool:
	if village == null:
		return false
	for skill_id in village.skills_unlocked:
		var effects: Dictionary = get_skill_def(skill_id).get("effects", {})
		if effects.get(ability_key, false):
			return true
	return false

func unlock_skill(village: VillageManager.Village, skill_id: String, spend_points: bool = false) -> bool:
	if village == null or village.has_skill(skill_id):
		return false
	var def := get_skill_def(skill_id)
	if def.is_empty():
		return false
	var cost: int = int(def.get("cost", 0))
	if spend_points and village.tech_points < cost:
		return false
	if spend_points:
		village.tech_points -= cost
	village.skills_unlocked.append(skill_id)
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.tech_unlocked.emit(village.id, skill_id)
		if bus.has_signal("skill_unlocked"):
			bus.skill_unlocked.emit(village.id, skill_id)
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		chronicle.log_tech_unlocked(village.name, def.get("name", skill_id))
	var era := get_era_manager()
	if era and era.has_method("award_skill_xp"):
		era.award_skill_xp(village)
	_apply_skill_effects(village, def)
	return true

func _apply_skill_effects(village: VillageManager.Village, skill_def: Dictionary) -> void:
	var effects: Dictionary = skill_def.get("effects", {})
	var territory_bonus: int = int(effects.get("territory_bonus", 0))
	if territory_bonus > 0:
		var social := get_node_or_null("/root/SocialManager")
		var base_radius: float = 24.0
		if social:
			base_radius = float(social.config.get("territory_radius_base", 24))
		village.territory_radius = maxf(village.territory_radius, base_radius + float(territory_bonus))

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
		var gained: int = members * per_member + surplus * per_food
		var society := get_node_or_null("/root/SocietyManager")
		if society:
			var researchers := 0
			for member_id in village.member_ids:
				if not village_manager.spawn_manager:
					break
				var entity_map: Dictionary = village_manager.spawn_manager.get_entities()
				if entity_map.has(member_id):
					var entity: SimEntity = entity_map[member_id]
					if entity.job == "researcher":
						researchers += 1
			if researchers > 0:
				gained += int(round(
					researchers * society.get_research_multiplier(village) * 2.0
				))
		gained += get_research_bonus(village)
		village.tech_points += gained
		var era := get_era_manager()
		if era and era.has_method("award_tech_xp") and gained > 0:
			era.award_tech_xp(village, gained)
		_try_research(village, village_manager)

func _is_village_automatic(village: VillageManager.Village, village_manager: VillageManager) -> bool:
	if village_manager and village_manager.has_method("is_village_automatic"):
		return village_manager.is_village_automatic(village)
	if GameConfig.world_automatic:
		return true
	return village.automatic if village else false

func _try_research(village: VillageManager.Village, village_manager: VillageManager = null) -> void:
	if not _is_village_automatic(village, village_manager):
		return
	while true:
		var pick: Dictionary = _pick_research_skill(village)
		if pick.is_empty():
			return
		if not unlock_skill(village, pick.get("id", ""), true):
			return

func _pick_research_skill(village: VillageManager.Village) -> Dictionary:
	var candidates: Array = []
	for entry in get_skills():
		var skill_id: String = entry.get("id", "")
		if skill_id == "" or not can_research(village, skill_id):
			continue
		candidates.append(entry)
	if candidates.is_empty():
		return {}
	var society := get_node_or_null("/root/SocietyManager")
	if society:
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return _research_score(village, a, society) > _research_score(village, b, society)
		)
	else:
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("cost", 0)) < int(b.get("cost", 0))
		)
	return candidates[0]

func _research_score(village: VillageManager.Village, skill_entry: Dictionary, society: Node) -> float:
	var score := 0.0
	var tree_id: String = skill_entry.get("tree", "")
	var skill_id: String = skill_entry.get("id", "")
	var effects: Dictionary = skill_entry.get("effects", {})
	match tree_id:
		"knowledge":
			score += society.get_priority(village, "farming") * 2.0
			score += society.get_priority(village, "collecting")
		"skill":
			if effects.get("hunt_enabled", false) or skill_id == "hunting" or skill_id == "herding":
				score += society.get_priority(village, "hunting") * 2.0
			elif effects.get("farm_skill", 0):
				score += society.get_priority(village, "farming") * 2.0
			else:
				score += society.get_priority(village, "collecting")
		"tech":
			score += society.get_priority(village, "building") * 1.5
			score += society.get_priority(village, "researching")
			if effects.get("food_storage_bonus", 0):
				score += society.get_priority(village, "farming")
		"ability":
			if effects.get("trade_enabled", false) or skill_id.begins_with("trade"):
				score += society.get_priority(village, "trading") * 2.0
			elif effects.get("raid_enabled", false) or skill_id.begins_with("raid"):
				score += society.get_priority(village, "raiding") * 2.0
				score += society.get_priority(village, "soldiering")
			elif skill_id.begins_with("diplomacy"):
				score += society.get_priority(village, "trading")
			elif skill_id.begins_with("build"):
				score += society.get_priority(village, "building") * 2.0
	if str(effects.get("unlock_crop", "")) != "":
		score += society.get_priority(village, "farming") * 2.5
	score -= float(skill_entry.get("cost", 0)) * 0.02
	return score

func _tick_trade(village_manager: VillageManager, sim_tick: int) -> void:
	var social := get_node_or_null("/root/SocialManager")
	if social == null:
		return
	var min_relation: float = float(config.get("trade_min_relation", 0.25))
	var food_amt: int = int(config.get("trade_food_amount", 3))
	var wood_amt: int = int(config.get("trade_wood_amount", 2))
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null or not village.has_skill("trade_1"):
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
		if other == null or not other.has_skill("trade_1"):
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
		if not can_enter_territory(village_id, other, social):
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

func get_diplomacy_stance(relation: float) -> String:
	if relation >= 0.6:
		return "allied"
	if relation >= 0.25:
		return "trading"
	if relation >= -0.15:
		return "neutral"
	return "hostile"

func get_farm_yield_bonus(village: VillageManager.Village) -> int:
	return _sum_effect_int(village, "farm_yield_bonus")

func get_research_bonus(village: VillageManager.Village) -> int:
	return _sum_effect_int(village, "research_bonus")

func get_food_storage_bonus(village: VillageManager.Village) -> int:
	return _sum_effect_int(village, "food_storage_bonus")

func get_relation_bonus(village: VillageManager.Village) -> float:
	return _sum_effect_float(village, "relation_bonus")

func can_launch_raid(village: VillageManager.Village) -> bool:
	if village == null:
		return true
	if village.has_law("war_ban"):
		return false
	return has_ability(village, "raid_enabled") or village.has_skill("raid_warfare")

func ignores_trespass(village: VillageManager.Village) -> bool:
	if village == null:
		return false
	return village.has_law("open_borders")

func allows_slavery(village: VillageManager.Village) -> bool:
	if village == null:
		return false
	return village.has_law("slavery")

func get_slave_job_options(village: VillageManager.Village) -> Array:
	var options: Array = ["gatherer", "worker"]
	if village and village.has_skill("farming"):
		options.append("farmer")
	return options

func pick_slave_job(village: VillageManager.Village) -> String:
	if village == null:
		return "worker"
	var jobs := get_node_or_null("/root/JobManager")
	var options: Array = get_slave_job_options(village)
	var food: int = int(village.stockpile.get("food", 0))
	var wood: int = int(village.stockpile.get("wood", 0))
	if food < 6 and "farmer" in options:
		return "farmer"
	if wood < 6 and "gatherer" in options:
		return "gatherer"
	if jobs:
		for job_id in options:
			if jobs.is_job_available(village, str(job_id)):
				return str(job_id)
	return str(options[0])

func has_closed_borders(village: VillageManager.Village) -> bool:
	if village == null:
		return false
	return village.has_law("closed_borders")

func get_border_policy(village: VillageManager.Village) -> String:
	if village == null:
		return "default"
	if village.has_law("open_borders"):
		return "open"
	if village.has_law("closed_borders"):
		return "closed"
	return "default"

func get_border_policy_label(village: VillageManager.Village) -> String:
	match get_border_policy(village):
		"open":
			return "Open"
		"closed":
			return "Closed"
		_:
			return "Standard"

func is_at_war_with(social: Node, visitor_village_id: int, owner_village_id: int) -> bool:
	if social == null or visitor_village_id < 0 or owner_village_id < 0:
		return false
	if visitor_village_id == owner_village_id:
		return false
	return get_diplomacy_stance(social.get_relation(visitor_village_id, owner_village_id)) == "hostile"

func can_enter_territory(
	visitor_village_id: int,
	owner: VillageManager.Village,
	social: Node = null,
	entity: SimEntity = null,
	active_raids: Dictionary = {}
) -> bool:
	if owner == null:
		return true
	if visitor_village_id == owner.id:
		return true
	if ignores_trespass(owner):
		return true
	if not has_closed_borders(owner):
		return true
	if entity:
		if entity.job in ["raider", "kidnapper"] and entity.raid_target_village_id == owner.id:
			return true
	if active_raids.get(visitor_village_id, -1) == owner.id:
		return true
	if is_at_war_with(social, visitor_village_id, owner.id):
		return true
	return false

func get_farm_deposit_amount(village: VillageManager.Village) -> int:
	var amount := GameConfig.FARM_STOCKPILE_YIELD
	if village and village.has_law("communal_stores"):
		amount += 1
	amount += get_farm_yield_bonus(village)
	amount += _sum_effect_int(village, "farm_skill")
	return amount

func _sum_effect_int(village: VillageManager.Village, key: String) -> int:
	if village == null:
		return 0
	var total := 0
	for skill_id in village.skills_unlocked:
		var effects: Dictionary = get_skill_def(skill_id).get("effects", {})
		if effects.has(key):
			total += int(effects.get(key, 0))
	return total

func _sum_effect_float(village: VillageManager.Village, key: String) -> float:
	if village == null:
		return 0.0
	var total := 0.0
	for skill_id in village.skills_unlocked:
		var effects: Dictionary = get_skill_def(skill_id).get("effects", {})
		if effects.has(key):
			total += float(effects.get(key, 0.0))
	return total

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

func reload_skill_trees() -> void:
	_load_skill_trees()
