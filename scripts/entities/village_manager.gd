class_name VillageManager
extends Node

const VILLAGE_COLORS: Array = [
	Color("#c44a4a"), Color("#4a8fd4"), Color("#5cb848"), Color("#e8c048"), Color("#9b59b6"),
	Color("#e67e22"), Color("#1abc9c"),
]

var villages: Dictionary = {}
var next_village_id: int = 0
var spawn_manager: Node2D
var _founding_timers: Dictionary = {}

class Village:
	var id: int = -1
	var name: String = ""
	var center: Vector2 = Vector2.ZERO
	var member_ids: Array = []
	var stockpile: Dictionary = {"food": 0, "wood": 0}
	var building_ids: Array = []
	var leader_id: int = -1
	var territory_radius: float = 24.0
	var color: Color = Color.WHITE
	var mood: String = "peaceful"
	var society_type: String = ""
	var priorities: Dictionary = {}
	var raid_cooldown_until_tick: int = 0
	var religion_id: String = ""
	var faith: float = 0.35
	var laws: Array = []
	var skills_unlocked: Array = []
	var skills_researchable: Array = []
	var tech_points: int = 0
	var automatic: bool = true
	var era_id: String = ""
	var era_xp: int = 0
	var founded_at_tick: int = 0

	func has_skill(skill_id: String) -> bool:
		return skill_id in skills_unlocked

	func has_tech(tech_id: String) -> bool:
		return has_skill(tech_id)

	func can_research_skill(skill_id: String, allow_all_when_empty: bool = true) -> bool:
		if skills_researchable.is_empty():
			return allow_all_when_empty
		return skill_id in skills_researchable

	func has_law(law_id: String) -> bool:
		return law_id in laws

	func to_dict() -> Dictionary:
		return {
			"id": id,
			"name": name,
			"center": {"x": center.x, "y": center.y},
			"member_ids": member_ids,
			"stockpile": stockpile,
			"building_ids": building_ids,
			"leader_id": leader_id,
			"territory_radius": territory_radius,
			"color": [color.r, color.g, color.b],
			"mood": mood,
			"society_type": society_type,
			"priorities": priorities,
			"raid_cooldown_until_tick": raid_cooldown_until_tick,
			"religion_id": religion_id,
			"faith": faith,
			"laws": laws,
			"skills_unlocked": skills_unlocked,
			"skills_researchable": skills_researchable,
			"tech_unlocked": skills_unlocked,
			"tech_points": tech_points,
			"automatic": automatic,
			"era_id": era_id,
			"era_xp": era_xp,
			"founded_at_tick": founded_at_tick,
		}

	func from_dict(data: Dictionary) -> void:
		id = data.get("id", -1)
		name = data.get("name", "")
		var c: Dictionary = data.get("center", {})
		center = Vector2(c.get("x", 0), c.get("y", 0))
		member_ids = data.get("member_ids", [])
		stockpile = data.get("stockpile", {"food": 0, "wood": 0})
		building_ids = data.get("building_ids", [])
		leader_id = data.get("leader_id", -1)
		territory_radius = data.get("territory_radius", 24.0)
		var col: Array = data.get("color", [1, 1, 1])
		color = Color(col[0], col[1], col[2])
		mood = data.get("mood", "peaceful")
		society_type = data.get("society_type", "")
		priorities = data.get("priorities", {})
		raid_cooldown_until_tick = data.get("raid_cooldown_until_tick", 0)
		religion_id = data.get("religion_id", "")
		faith = data.get("faith", 0.35)
		laws = data.get("laws", [])
		skills_unlocked = data.get("skills_unlocked", data.get("tech_unlocked", []))
		skills_researchable = data.get("skills_researchable", [])
		tech_points = data.get("tech_points", 0)
		automatic = data.get("automatic", true)
		era_id = data.get("era_id", "")
		era_xp = data.get("era_xp", 0)
		founded_at_tick = data.get("founded_at_tick", 0)

	func contains_point(pos: Vector2) -> bool:
		return pos.distance_to(center) <= territory_radius

func set_spawn_manager(sm: Node2D) -> void:
	spawn_manager = sm

func _social() -> Node:
	return get_node_or_null("/root/SocialManager")

func _civ() -> Node:
	return get_node_or_null("/root/CivilizationManager")

func _config() -> Node:
	return get_node_or_null("/root/GameConfig")

func create_village(center: Vector2, founder_name: String = "") -> Village:
	var village := Village.new()
	village.id = next_village_id
	next_village_id += 1
	village.name = founder_name + "'s Village" if founder_name != "" else "Village %d" % village.id
	village.center = center
	village.color = VILLAGE_COLORS[village.id % VILLAGE_COLORS.size()]
	var config := _config()
	village.stockpile["wood"] = config.STARTER_WOOD if config else 4
	village.stockpile["food"] = config.STARTER_FOOD if config else 12
	var social := _social()
	if social:
		village.territory_radius = float(social.config.get("territory_radius_base", 24))
	villages[village.id] = village
	var civ := _civ()
	if civ:
		civ.init_village(village, self)
	var society := get_node_or_null("/root/SocietyManager")
	if society and society.has_method("init_village"):
		society.init_village(village)
	var era := get_node_or_null("/root/EraManager")
	if era and era.has_method("init_village"):
		era.init_village(village)
	if spawn_manager:
		village.founded_at_tick = spawn_manager.sim_tick_count
	if spawn_manager and spawn_manager.has_method("spawn_village_hq"):
		var hq_pos := _find_hq_site(center)
		if hq_pos != Vector2.INF:
			var hq: SimEntity = spawn_manager.spawn_village_hq(hq_pos, village.id)
			if hq:
				add_building(village.id, hq.id)
	pick_leader(village.id)
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		chronicle.log_village_founded(village.name, center)
	return village

func _dynasty() -> Node:
	return get_node_or_null("/root/DynastyManager")

func _find_hq_site(center: Vector2) -> Vector2:
	if spawn_manager == null:
		return center
	if spawn_manager.can_place_building(center, 16.0):
		return center
	for r in range(1, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var pos := center + Vector2(dx, dy)
				if spawn_manager.can_place_building(pos, 16.0):
					return pos
	return Vector2.INF

func pick_leader(village_id: int) -> int:
	if not villages.has(village_id) or spawn_manager == null:
		return -1
	var village: Village = villages[village_id]
	var ruling_dynasty := -1
	if village.leader_id >= 0 and spawn_manager.get_entities().has(village.leader_id):
		var current: SimEntity = spawn_manager.get_entities()[village.leader_id]
		ruling_dynasty = current.dynasty_id
	var dynasty_mgr := _dynasty()
	var best_id := -1
	var best_score := -1.0
	for member_id in village.member_ids:
		if not spawn_manager.get_entities().has(member_id):
			continue
		var entity: SimEntity = spawn_manager.get_entities()[member_id]
		if not entity.is_human() or not entity.alive:
			continue
		if entity.is_slave:
			continue
		var life := get_node_or_null("/root/LifeManager")
		if life and life.is_child(entity):
			continue
		var score: float = dynasty_mgr.leader_score(entity, ruling_dynasty) if dynasty_mgr else entity.health
		if score > best_score:
			best_score = score
			best_id = member_id
	if best_id < 0:
		village.leader_id = -1
		return -1
	var old_leader: int = village.leader_id
	village.leader_id = best_id
	if old_leader != best_id:
		var bus := get_node_or_null("/root/EventBus")
		if bus:
			bus.village_leader_changed.emit(village_id, best_id)
		var chronicle := get_node_or_null("/root/ChronicleManager")
		if chronicle:
			var leader_name: String = spawn_manager.get_entities()[best_id].display_name
			chronicle.log_leader_elected(village.name, leader_name)
	var jobs := get_node_or_null("/root/JobManager")
	if jobs and jobs.has_method("sync_leader_job"):
		jobs.sync_leader_job(village, spawn_manager.get_entities())
	return best_id

func get_live_member_count(village_id: int) -> int:
	if not villages.has(village_id) or spawn_manager == null:
		return 0
	var count := 0
	for member_id in villages[village_id].member_ids:
		if spawn_manager.get_entities().has(member_id):
			var entity: SimEntity = spawn_manager.get_entities()[member_id]
			if entity.is_human() and entity.alive:
				count += 1
	return count

func get_leader_name(village_id: int) -> String:
	if not villages.has(village_id) or spawn_manager == null:
		return ""
	var village: Village = villages[village_id]
	if village.leader_id < 0 or not spawn_manager.get_entities().has(village.leader_id):
		return ""
	return spawn_manager.get_entities()[village.leader_id].display_name

func check_emergent_founding() -> void:
	if spawn_manager == null:
		return
	var social := _social()
	if social == null:
		return
	var min_humans: int = int(social.config.get("founding_min_humans", 5))
	var cluster_r: float = float(social.config.get("founding_cluster_radius", 14))
	var min_dist: float = float(social.config.get("founding_min_distance", 40))
	var duration: int = int(social.config.get("founding_duration_ticks", 160))
	var check_interval: int = int(social.config.get("founding_check_interval_ticks", 80))
	var unaffiliated: Array = []
	for id in spawn_manager.get_entities():
		var entity: SimEntity = spawn_manager.get_entities()[id]
		if entity.is_human() and entity.alive and entity.village_id < 0:
			unaffiliated.append(entity)
	if unaffiliated.size() < min_humans:
		_founding_timers.clear()
		return

	var active_keys: Dictionary = {}
	for seed_entity in unaffiliated:
		var cluster: Array = _gather_founding_cluster(seed_entity, unaffiliated, cluster_r, min_humans)
		if cluster.is_empty():
			continue
		var centroid := _cluster_centroid(cluster)
		if _too_close_to_village(centroid, min_dist):
			continue
		var key: String = _founding_cluster_key(cluster)
		active_keys[key] = {"cluster": cluster, "centroid": centroid}

	for key in active_keys:
		var entry: Dictionary = active_keys[key]
		_founding_timers[key] = int(_founding_timers.get(key, 0)) + check_interval
		if _founding_timers[key] >= duration:
			_found_village_from_cluster(entry.cluster, entry.centroid)
			_founding_timers.erase(key)
			return

	for key in _founding_timers.keys():
		if not active_keys.has(key):
			_founding_timers.erase(key)

func _gather_founding_cluster(seed_entity: SimEntity, unaffiliated: Array, cluster_r: float, min_humans: int) -> Array:
	var cluster: Array = []
	for other in unaffiliated:
		if seed_entity.position.distance_to(other.position) <= cluster_r:
			cluster.append(other)
	if cluster.size() < min_humans:
		return []
	return cluster

func _cluster_centroid(cluster: Array) -> Vector2:
	var centroid := Vector2.ZERO
	for e in cluster:
		centroid += e.position
	return centroid / float(cluster.size())

func _too_close_to_village(centroid: Vector2, min_dist: float) -> bool:
	for vid in villages:
		if centroid.distance_to(villages[vid].center) < min_dist:
			return true
	return false

func _founding_cluster_key(cluster: Array) -> String:
	var ids: Array = []
	for e in cluster:
		ids.append(e.id)
	ids.sort()
	return ",".join(ids)

func _found_village_from_cluster(cluster: Array, centroid: Vector2) -> Village:
	var founder: SimEntity = cluster[0]
	var village := create_village(centroid, founder.display_name)
	for e in cluster:
		e.village_id = village.id
		add_member(village.id, e.id)
	assign_founding_jobs(village.id)
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle and chronicle.has_method("log_custom"):
		chronicle.log_custom("%s founded a new settlement with %d settlers." % [founder.display_name, cluster.size()])
	return village

func assign_founding_jobs(village_id: int) -> void:
	if spawn_manager == null or not villages.has(village_id):
		return
	pick_leader(village_id)
	var village: Village = villages[village_id]
	var founding_jobs: Array = ["soldier", "gatherer", "farmer", "worker"]
	var candidates: Array = []
	for member_id in village.member_ids:
		if member_id == village.leader_id:
			continue
		if not spawn_manager.get_entities().has(member_id):
			continue
		var entity: SimEntity = spawn_manager.get_entities()[member_id]
		if entity.is_human() and entity.alive:
			candidates.append(entity)
	candidates.sort_custom(func(a: SimEntity, b: SimEntity) -> bool: return a.id < b.id)
	for job_name in founding_jobs:
		if candidates.is_empty():
			break
		var worker: SimEntity = candidates.pop_front()
		worker.job = str(job_name)
		worker.village_id = village_id
	var jobs := get_node_or_null("/root/JobManager")
	if jobs and jobs.has_method("sync_leader_job"):
		jobs.sync_leader_job(village, spawn_manager.get_entities())

func get_nearest_village_id(pos: Vector2, max_distance: float = INF) -> int:
	var best_id := -1
	var best_dist := INF
	for id in villages:
		var village: Village = villages[id]
		var dist := pos.distance_to(village.center)
		if dist < best_dist:
			best_dist = dist
			best_id = id
	if best_dist > max_distance:
		return -1
	return best_id

func add_member(village_id: int, entity_id: int) -> void:
	if not villages.has(village_id):
		return
	if entity_id not in villages[village_id].member_ids:
		villages[village_id].member_ids.append(entity_id)
		var era := get_node_or_null("/root/EraManager")
		if era and era.has_method("award_member_xp"):
			era.award_member_xp(villages[village_id])
	if spawn_manager and spawn_manager.get_entities().has(entity_id):
		var entity: SimEntity = spawn_manager.get_entities()[entity_id]
		entity.village_id = village_id
		var dynasty_mgr := _dynasty()
		if dynasty_mgr and entity.is_human():
			dynasty_mgr.assign_human(entity, self)

func add_building(village_id: int, building_id: int) -> void:
	if not villages.has(village_id):
		return
	if building_id not in villages[village_id].building_ids:
		villages[village_id].building_ids.append(building_id)

func get_resource_capacity(village_id: int, resource: String) -> int:
	if not villages.has(village_id):
		return 0
	if resource != "food":
		return 99999
	var config := _config()
	var cap: int = config.BASE_FOOD_STORAGE if config else 10
	var civ := _civ()
	if civ:
		var village: Village = get_village(village_id)
		if village:
			cap += civ.get_food_storage_bonus(village)
	if spawn_manager == null:
		return cap
	var entity_map: Dictionary = spawn_manager.get_entities()
	for id in entity_map:
		var entity: SimEntity = entity_map[id]
		if entity.is_building() and entity.building_type == "granary" and entity.completed:
			if entity.village_id == village_id:
				cap += entity.storage_capacity
	return cap

func deposit(village_id: int, resource: String, amount: int) -> int:
	if not villages.has(village_id) or amount <= 0:
		return 0
	if not villages[village_id].stockpile.has(resource):
		villages[village_id].stockpile[resource] = 0
	var current: int = maxi(0, int(villages[village_id].stockpile[resource]))
	var cap: int = get_resource_capacity(village_id, resource)
	var space: int = maxi(0, cap - current)
	var added: int = mini(amount, space)
	villages[village_id].stockpile[resource] = current + added
	return added

func withdraw(village_id: int, resource: String, amount: int) -> int:
	if not villages.has(village_id):
		return 0
	var available: int = maxi(0, int(villages[village_id].stockpile.get(resource, 0)))
	var taken := mini(available, amount)
	villages[village_id].stockpile[resource] = available - taken
	return taken

func remove_member(village_id: int, entity_id: int) -> void:
	if villages.has(village_id):
		villages[village_id].member_ids.erase(entity_id)

func remove_building(village_id: int, building_id: int) -> void:
	if villages.has(village_id):
		villages[village_id].building_ids.erase(building_id)

func get_village(village_id: int) -> Village:
	if villages.has(village_id):
		return villages[village_id]
	return null

func get_defense_rating(village_id: int) -> int:
	var village := get_village(village_id)
	if village == null or spawn_manager == null:
		return 0
	var rating := 0
	var entity_map: Dictionary = spawn_manager.get_entities()
	var defs: Dictionary = spawn_manager.get_building_defs() if spawn_manager.has_method("get_building_defs") else {}
	for building_id in village.building_ids:
		if not entity_map.has(building_id):
			continue
		var building: SimEntity = entity_map[building_id]
		if not building.is_building() or not building.completed:
			continue
		var def: Dictionary = defs.get(building.building_type, {})
		rating += int(def.get("defense_value", 0))
	return rating

func assign_job(village_id: int, entity_id: int, job: String, sm: Node) -> void:
	if not villages.has(village_id):
		return
	var entity_map: Dictionary = sm.get_entities()
	if not entity_map.has(entity_id):
		return
	var entity: SimEntity = entity_map[entity_id]
	entity.job = job
	entity.village_id = village_id
	add_member(village_id, entity_id)

func on_leader_died(village_id: int, entity_id: int) -> void:
	if not villages.has(village_id):
		return
	if villages[village_id].leader_id == entity_id:
		pick_leader(village_id)

func clear_raiders(village_id: int) -> void:
	if spawn_manager == null or not villages.has(village_id):
		return
	for member_id in villages[village_id].member_ids:
		if spawn_manager.get_entities().has(member_id):
			var entity: SimEntity = spawn_manager.get_entities()[member_id]
			if entity.job in ["raider", "kidnapper"]:
				entity.job = ""
				entity.raid_target_village_id = -1
	villages[village_id].mood = "peaceful"

func is_village_automatic(village: Village) -> bool:
	if village == null:
		return false
	var config := _config()
	if config and config.world_automatic:
		return true
	return village.automatic

func set_world_automatic(enabled: bool) -> void:
	var config := _config()
	if config:
		config.world_automatic = enabled
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("world_automatic_changed"):
		bus.world_automatic_changed.emit(enabled)

func set_village_automatic(village_id: int, enabled: bool) -> void:
	if not villages.has(village_id):
		return
	villages[village_id].automatic = enabled
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("village_automatic_changed"):
		bus.village_automatic_changed.emit(village_id, enabled)

func serialize() -> Dictionary:
	var village_list: Array = []
	for id in villages:
		village_list.append(villages[id].to_dict())
	return {
		"next_village_id": next_village_id,
		"villages": village_list,
		"world_automatic": _config().world_automatic if _config() else false,
	}

func deserialize(data: Dictionary) -> void:
	villages.clear()
	next_village_id = data.get("next_village_id", 0)
	var config := _config()
	if config:
		config.world_automatic = data.get("world_automatic", false)
	for entry in data.get("villages", []):
		var village := Village.new()
		village.from_dict(entry)
		if village.territory_radius <= 0:
			var social := _social()
			if social:
				village.territory_radius = float(social.config.get("territory_radius_base", 24))
		if village.color == Color.WHITE and village.id >= 0:
			village.color = VILLAGE_COLORS[village.id % VILLAGE_COLORS.size()]
		if village.religion_id == "":
			var civ := _civ()
			if civ:
				civ.init_village(village, self)
		var society := get_node_or_null("/root/SocietyManager")
		if society and society.has_method("init_village") and village.society_type == "":
			society.init_village(village)
		var era := get_node_or_null("/root/EraManager")
		if era and era.has_method("init_village") and village.era_id == "":
			era.init_village(village)
		villages[village.id] = village
