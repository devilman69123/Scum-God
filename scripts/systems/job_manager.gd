extends Node

var config: Dictionary = {}
var _jobs_by_id: Dictionary = {}
var _legacy_aliases: Dictionary = {}

func _ready() -> void:
	reload_config()

func reload_config() -> void:
	var mod_loader := get_node_or_null("/root/ModLoader")
	var raw: Dictionary = mod_loader.load_json("jobs.json") if mod_loader else {}
	if raw.is_empty():
		var file := FileAccess.open("res://data/jobs.json", FileAccess.READ)
		if file:
			var json := JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				raw = json.data
	config = raw
	_jobs_by_id.clear()
	_legacy_aliases.clear()
	for entry in config.get("jobs", []):
		var job_id: String = entry.get("id", "")
		if job_id != "":
			_jobs_by_id[job_id] = entry
	for alias in config.get("legacy_job_aliases", {}):
		_legacy_aliases[str(alias)] = str(config.legacy_job_aliases[alias])

func get_jobs() -> Array:
	return config.get("jobs", [])

func get_job_def(job_id: String) -> Dictionary:
	return _jobs_by_id.get(normalize_job_id(job_id), {})

func get_job_name(job_id: String) -> String:
	var def: Dictionary = get_job_def(job_id)
	if def.is_empty():
		return job_id.capitalize()
	return def.get("name", job_id)

func normalize_job_id(job_id: String) -> String:
	if job_id == "":
		return ""
	if _legacy_aliases.has(job_id):
		return _legacy_aliases[job_id]
	return job_id

func get_work_type(job_id: String) -> String:
	return str(get_job_def(job_id).get("work", ""))

func get_job_order() -> Array:
	return config.get("job_order", [])

func get_xp_per_level() -> int:
	return int(config.get("xp_per_level", 10))

func get_max_level() -> int:
	return int(config.get("max_level", 10))

func get_job_level(entity: SimEntity, job_id: String = "") -> int:
	if entity == null:
		return 0
	var jid := normalize_job_id(job_id if job_id != "" else entity.job)
	if jid == "":
		return 0
	var xp: int = int(entity.job_xp.get(jid, 0))
	return mini(get_max_level(), xp / maxi(1, get_xp_per_level()))

func get_job_xp(entity: SimEntity, job_id: String = "") -> int:
	if entity == null:
		return 0
	var jid := normalize_job_id(job_id if job_id != "" else entity.job)
	return int(entity.job_xp.get(jid, 0))

func award_job_xp(entity: SimEntity, job_id: String, amount: int = -1) -> void:
	if entity == null or job_id == "":
		return
	var jid := normalize_job_id(job_id)
	var gain: int = amount if amount >= 0 else int(config.get("xp_per_action", 1))
	var old_level: int = get_job_level(entity, jid)
	entity.job_xp[jid] = int(entity.job_xp.get(jid, 0)) + gain
	var new_level: int = get_job_level(entity, jid)
	if new_level > old_level:
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("job_level_up"):
			bus.job_level_up.emit(entity.id, jid, new_level)

func get_level_multiplier(entity: SimEntity, job_id: String = "") -> float:
	return 1.0 + float(get_job_level(entity, job_id)) * 0.1

func get_stay_chance(entity: SimEntity) -> float:
	if entity == null or entity.job == "":
		return 0.0
	var level: int = get_job_level(entity)
	var base: float = float(config.get("base_stay_chance", 0.2))
	var per_level: float = float(config.get("stay_chance_per_level", 0.08))
	return clampf(base + float(level) * per_level, 0.0, 1.0)

func is_job_available(village: VillageManager.Village, job_id: String) -> bool:
	var def: Dictionary = get_job_def(job_id)
	if def.is_empty():
		return false
	if def.get("leader_only", false):
		return false
	if def.get("requires_village", true) and village == null:
		return false
	if village != null:
		for skill_id in def.get("required_skills", []):
			if not village.has_skill(str(skill_id)):
				return false
		var min_wood: int = int(def.get("min_wood", 0))
		if min_wood > 0 and int(village.stockpile.get("wood", 0)) < min_wood:
			return false
		var min_food: int = int(def.get("min_food", 0))
		if min_food > 0 and int(village.stockpile.get("food", 0)) < min_food:
			return false
	return true

func is_crime_job_available(village: VillageManager.Village) -> bool:
	if village == null:
		return false
	var def: Dictionary = get_job_def("criminal")
	var threshold: int = int(def.get("crime_food_threshold", 4))
	return int(village.stockpile.get("food", 0)) < threshold

func get_job_targets(village: VillageManager.Village, member_count: int) -> Dictionary:
	var society := get_node_or_null("/root/SocietyManager")
	var pri: Dictionary = society.get_priorities(village) if society else {}
	var scale: float = float(member_count)
	var targets: Dictionary = {}
	for job_id in config.get("priority_scale", {}):
		if not is_job_available(village, job_id):
			targets[job_id] = 0
			continue
		var mapping: Dictionary = config.priority_scale[job_id]
		var key: String = str(mapping.get("key", ""))
		var weight: float = float(mapping.get("weight", 0.1))
		targets[job_id] = int(round(scale * float(pri.get(key, 0.0)) * weight))
	# Always want at least one gatherer/worker when food is low
	var food: int = int(village.stockpile.get("food", 0))
	if food < 6 and is_job_available(village, "gatherer"):
		targets["gatherer"] = maxi(int(targets.get("gatherer", 0)), 1)
	if is_job_available(village, "fisher"):
		targets["fisher"] = maxi(int(targets.get("fisher", 0)), 1)
	if food < 4 and is_job_available(village, "farmer"):
		targets["farmer"] = maxi(int(targets.get("farmer", 0)), 1)
	if is_job_available(village, "farmer"):
		targets["farmer"] = maxi(int(targets.get("farmer", 0)), 1)
	var wood: int = int(village.stockpile.get("wood", 0))
	if wood < 6 and is_job_available(village, "gatherer"):
		targets["gatherer"] = maxi(int(targets.get("gatherer", 0)), 1)
	if is_crime_job_available(village):
		targets["criminal"] = maxi(1, int(targets.get("criminal", 0)))
	targets["leader"] = 1
	return targets

func sync_leader_job(village: VillageManager.Village, entities: Dictionary) -> void:
	if village == null:
		return
	for member_id in village.member_ids:
		if not entities.has(member_id):
			continue
		var entity: SimEntity = entities[member_id]
		if not entity.is_human() or not entity.alive:
			continue
		if entity.job in ["raider", "kidnapper"]:
			continue
		if member_id == village.leader_id:
			var life := get_node_or_null("/root/LifeManager")
			if life == null or not life.is_child(entity):
				entity.job = "leader"
		elif entity.job == "leader":
			entity.job = ""

func balance_village_jobs(village_manager: VillageManager, entities: Dictionary) -> void:
	if village_manager == null:
		return
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null:
			continue
		sync_leader_job(village, entities)
		_balance_one_village(village, village_manager, entities)
	_balance_homeless(entities, village_manager)

func _balance_one_village(village: VillageManager.Village, village_manager: VillageManager, entities: Dictionary) -> void:
	var member_count: int = village_manager.get_live_member_count(village.id)
	var targets: Dictionary = get_job_targets(village, member_count)
	var counts: Dictionary = {}
	var members: Array = []
	for member_id in village.member_ids:
		if not entities.has(member_id):
			continue
		var entity: SimEntity = entities[member_id]
		if not entity.is_human() or not entity.alive:
			continue
		if entity.job in ["raider", "kidnapper"]:
			continue
		if entity.is_slave:
			continue
		var life := get_node_or_null("/root/LifeManager")
		if life and life.is_child(entity):
			continue
		members.append(entity)
		var norm_job := normalize_job_id(entity.job)
		if norm_job != entity.job:
			entity.job = norm_job
		if entity.job == "":
			continue
		if member_id == village.leader_id:
			entity.job = "leader"
			counts["leader"] = 1
			continue
		if not is_job_available(village, entity.job) and entity.job != "criminal":
			entity.job = ""
			continue
		counts[entity.job] = int(counts.get(entity.job, 0)) + 1

	var understaffed: Array = []
	for job_id in get_job_order():
		if job_id == "leader":
			continue
		var want: int = int(targets.get(job_id, 0))
		var have: int = int(counts.get(job_id, 0))
		for _i in range(maxi(0, want - have)):
			understaffed.append(job_id)

	var rebalance_roll: bool = sim_tick_parity()
	for entity in members:
		if entity.job in ["raider", "kidnapper", "leader"]:
			continue
		if entity.is_slave:
			continue
		var life := get_node_or_null("/root/LifeManager")
		if life and life.is_child(entity):
			continue
		if entity.id == village.leader_id:
			continue
		if entity.job == "":
			continue
		if not rebalance_roll:
			continue
		if understaffed.is_empty():
			break
		if randf() < get_stay_chance(entity):
			continue
		var next_job: String = understaffed.pop_front()
		if next_job == "" or not is_job_available(village, next_job):
			continue
		var old_job: String = entity.job
		entity.job = next_job
		counts[next_job] = int(counts.get(next_job, 0)) + 1
		if old_job != "" and counts.has(old_job):
			counts[old_job] = maxi(0, int(counts.get(old_job, 0)) - 1)

	for entity in members:
		if entity.job in ["raider", "kidnapper", "leader"]:
			continue
		if entity.is_slave:
			continue
		var life := get_node_or_null("/root/LifeManager")
		if life and life.is_child(entity):
			continue
		if entity.job != "":
			continue
		if entity.id == village.leader_id:
			entity.job = "leader"
			continue
		if understaffed.is_empty():
			if is_job_available(village, "worker"):
				entity.job = "worker"
			continue
		var job_id: String = understaffed.pop_front()
		if is_job_available(village, job_id):
			entity.job = job_id
		elif is_job_available(village, "worker"):
			entity.job = "worker"

func _balance_homeless(entities: Dictionary, village_manager: VillageManager) -> void:
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.is_human() or not entity.alive:
			continue
		if entity.village_id >= 0:
			continue
		if entity.job in ["raider", "kidnapper"]:
			continue
		entity.job = "beggar"

var _tick_parity: bool = false

func sim_tick_parity() -> bool:
	_tick_parity = not _tick_parity
	return _tick_parity

func pick_coming_of_age_job(entity: SimEntity, village: VillageManager.Village, entities: Dictionary) -> String:
	if village == null:
		return "worker"
	var member_count := 0
	for member_id in village.member_ids:
		if entities.has(member_id) and entities[member_id].is_human() and entities[member_id].alive:
			member_count += 1
	var targets: Dictionary = get_job_targets(village, member_count)
	var counts: Dictionary = {}
	for member_id in village.member_ids:
		if not entities.has(member_id):
			continue
		var member: SimEntity = entities[member_id]
		if member.id == entity.id or not member.is_human() or not member.alive:
			continue
		if member.job == "" or member.job == "leader":
			continue
		counts[member.job] = int(counts.get(member.job, 0)) + 1
	var candidates: Array = []
	for job_id in get_job_order():
		if job_id == "leader":
			continue
		var want: int = int(targets.get(job_id, 0))
		var have: int = int(counts.get(job_id, 0))
		if have < want and is_job_available(village, job_id):
			candidates.append(job_id)
	if candidates.is_empty():
		return "worker" if is_job_available(village, "worker") else ""
	return candidates[randi() % candidates.size()]

func summarize_job(entity: SimEntity) -> String:
	if entity == null or entity.job == "":
		return ""
	var jid := normalize_job_id(entity.job)
	var level: int = get_job_level(entity, jid)
	var name: String = get_job_name(jid)
	if level > 0:
		return "%s Lv.%d" % [name, level]
	return name
