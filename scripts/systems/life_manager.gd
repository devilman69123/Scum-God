extends Node

var config: Dictionary = {}

func _ready() -> void:
	reload_config()
	var time := get_node_or_null("/root/TimeManager")
	if time and not time.year_changed.is_connected(_on_year_changed):
		time.year_changed.connect(_on_year_changed)

func reload_config() -> void:
	var mod_loader := get_node_or_null("/root/ModLoader")
	var raw: Dictionary = mod_loader.load_json("life.json") if mod_loader else {}
	if raw.is_empty():
		var file := FileAccess.open("res://data/life.json", FileAccess.READ)
		if file:
			var json := JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				raw = json.data
	config = raw

func get_adult_age() -> int:
	return int(config.get("adult_age", 16))

func get_age(entity: SimEntity) -> int:
	if entity == null or not entity.is_human():
		return get_adult_age()
	if entity.birth_year < 0:
		return get_adult_age()
	return maxi(0, TimeManager.get_year() - entity.birth_year)

func is_child(entity: SimEntity) -> bool:
	return entity != null and entity.is_human() and entity.alive and get_age(entity) < get_adult_age()

func init_default_adult(entity: SimEntity) -> void:
	if entity == null or not entity.is_human():
		return
	if entity.birth_year < 0:
		entity.birth_year = TimeManager.get_year() - get_adult_age()
	entity.adult_transitioned = true

func on_human_spawned(entity: SimEntity) -> void:
	if entity == null or not entity.is_human():
		return
	if entity.parent_ids.is_empty():
		init_default_adult(entity)

func configure_child(child: SimEntity, parent_a: SimEntity, parent_b: SimEntity, entities: Dictionary) -> void:
	if child == null or parent_a == null or parent_b == null:
		return
	child.birth_year = TimeManager.get_year()
	child.parent_ids = [parent_a.id, parent_b.id]
	child.adult_transitioned = false
	child.village_id = parent_a.village_id
	for parent in [parent_a, parent_b]:
		if parent.id not in parent.children_ids:
			parent.children_ids.append(child.id)
	var mentor: SimEntity = parent_a if randf() < 0.5 else parent_b
	child.apprentice_parent_id = mentor.id
	child.apprentice_job = _pick_parent_job(mentor)
	child.job = child.apprentice_job

func _pick_parent_job(parent: SimEntity) -> String:
	var jobs := get_node_or_null("/root/JobManager")
	var job_id: String = parent.job
	if jobs and jobs.has_method("normalize_job_id"):
		job_id = jobs.normalize_job_id(job_id)
	if job_id in ["leader", "raider", "kidnapper", ""]:
		return "gatherer"
	return job_id

func get_child_work_job(entity: SimEntity, entities: Dictionary) -> String:
	if entity == null:
		return "gatherer"
	if entity.apprentice_job != "":
		return entity.apprentice_job
	for parent_id in entity.parent_ids:
		if not entities.has(parent_id):
			continue
		var parent: SimEntity = entities[parent_id]
		if parent.alive and parent.is_human():
			var job_id := _pick_parent_job(parent)
			if job_id != "":
				return job_id
	return "gatherer"

func get_work_multiplier(entity: SimEntity) -> float:
	if is_child(entity):
		return float(config.get("child_work_multiplier", 0.45))
	return 1.0

func get_xp_amount(base_amount: int, entity: SimEntity) -> int:
	if is_child(entity):
		return maxi(1, int(round(float(base_amount) * float(config.get("child_xp_multiplier", 0.5)))))
	return base_amount

func is_reproductive_adult(entity: SimEntity) -> bool:
	if entity == null or not entity.is_human() or not entity.alive:
		return false
	if entity.village_id < 0:
		return false
	var age := get_age(entity)
	return (
		age >= int(config.get("reproduction_min_age", 18))
		and age <= int(config.get("reproduction_max_age", 45))
	)

func are_close_kin(a: SimEntity, b: SimEntity) -> bool:
	if a == null or b == null:
		return true
	if a.id == b.id:
		return true
	if b.id in a.parent_ids or a.id in b.parent_ids:
		return true
	for parent_id in a.parent_ids:
		if parent_id in b.parent_ids:
			return true
	return false

func count_village_children(village_id: int, entities: Dictionary) -> int:
	var count := 0
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.is_human() and entity.alive and entity.village_id == village_id and is_child(entity):
			count += 1
	return count

func tick_reproduction(spawn_manager: Node, village_manager: VillageManager) -> void:
	if spawn_manager == null or village_manager == null:
		return
	var chance: float = float(config.get("reproduction_base_chance", 0.035))
	if randf() > chance:
		return
	var entities: Dictionary = spawn_manager.get_entities() if spawn_manager.has_method("get_entities") else {}
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null:
			continue
		if int(village.stockpile.get("food", 0)) < int(config.get("reproduction_min_food", 10)):
			continue
		if count_village_children(vid, entities) >= int(config.get("max_children_per_village", 8)):
			continue
		var adults: Array = []
		for member_id in village.member_ids:
			if not entities.has(member_id):
				continue
			var member: SimEntity = entities[member_id]
			if is_reproductive_adult(member):
				adults.append(member)
		if adults.size() < 2:
			continue
		var parent_a: SimEntity = adults[randi() % adults.size()]
		var parent_b: SimEntity = adults[randi() % adults.size()]
		if are_close_kin(parent_a, parent_b):
			continue
		var offset := Vector2(randf_range(-6, 6), randf_range(-6, 6))
		if not spawn_manager.has_method("spawn_child"):
			continue
		var child: SimEntity = spawn_manager.spawn_child(village.center + offset, parent_a, parent_b)
		if child:
			var food_cost: int = int(config.get("reproduction_food_cost", 2))
			village_manager.withdraw(vid, "food", food_cost)

func _on_year_changed(_new_year: int) -> void:
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr == null or save_mgr.main_node == null:
		return
	var sm = save_mgr.main_node.get_node_or_null("SpawnManager")
	var vm = save_mgr.main_node.get_node_or_null("VillageManager")
	if sm and vm:
		process_coming_of_age(sm, vm)

func process_coming_of_age(spawn_manager: Node, village_manager: VillageManager) -> void:
	if spawn_manager == null or village_manager == null:
		return
	var entities: Dictionary = spawn_manager.get_entities()
	var jobs := get_node_or_null("/root/JobManager")
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.is_human() or not entity.alive:
			continue
		if entity.adult_transitioned:
			continue
		if get_age(entity) < get_adult_age():
			continue
		entity.adult_transitioned = true
		var village: VillageManager.Village = village_manager.get_village(entity.village_id)
		if village == null:
			continue
		_apply_coming_of_age(entity, village, entities, jobs)

func _apply_coming_of_age(entity: SimEntity, village: VillageManager.Village, entities: Dictionary, jobs: Node) -> void:
	var parent_job: String = get_child_work_job(entity, entities)
	var keep_parent_job: bool = randf() < float(config.get("parent_job_keep_chance", 0.45))
	var change_job: bool = randf() < float(config.get("coming_of_age_change_chance", 0.65))

	entity.apprentice_job = ""
	entity.apprentice_parent_id = -1

	if keep_parent_job and jobs and jobs.is_job_available(village, parent_job):
		entity.job = parent_job
	elif change_job and jobs and jobs.has_method("pick_coming_of_age_job"):
		entity.job = jobs.pick_coming_of_age_job(entity, village, entities)
	elif jobs and jobs.is_job_available(village, parent_job):
		entity.job = parent_job
	elif jobs and jobs.is_job_available(village, "worker"):
		entity.job = "worker"
	else:
		entity.job = parent_job

	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		var job_name: String = parent_job.capitalize()
		if jobs and jobs.has_method("get_job_name"):
			job_name = jobs.get_job_name(entity.job)
		chronicle.log_custom("%s came of age and became a %s." % [entity.display_name, job_name])

func summarize_family(entity: SimEntity, entities: Dictionary) -> String:
	if entity == null or not entity.is_human():
		return ""
	var lines: Array = []
	lines.append("Age: %d" % get_age(entity))
	if is_child(entity):
		var mentor_job: String = get_child_work_job(entity, entities)
		lines.append("Apprentice: %s" % mentor_job.capitalize())
	if not entity.parent_ids.is_empty():
		var parent_names: Array = []
		for parent_id in entity.parent_ids:
			if entities.has(parent_id):
				parent_names.append(entities[parent_id].display_name)
		if not parent_names.is_empty():
			lines.append("Parents: %s" % ", ".join(parent_names))
	return "\n".join(lines)
