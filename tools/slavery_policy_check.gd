extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var civ = root.get_node_or_null("CivilizationManager")
	var social = root.get_node_or_null("SocialManager")
	if civ == null or social == null:
		_fail(["Required autoloads missing"])
		return

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	main.startup_seed = 8801
	root.add_child(main)
	for _j in 20:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_a: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	var village_b: VillageManager.Village = vm.create_village(village_a.center + Vector2(70, 0), "Slave Hold")

	if not civ.has_method("allows_slavery"):
		errors.append("CivilizationManager missing allows_slavery")

	_set_law(village_b, "closed_borders", true)
	_set_law(village_b, "slavery", true)
	if not civ.allows_slavery(village_b):
		errors.append("Slavery law should be active")

	var intruder: SimEntity = null
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_human() and entity.alive and entity.village_id == village_a.id:
			intruder = entity
			break
	if intruder == null:
		_fail(["No intruder for slavery test"])
		return

	intruder.position = village_b.center + Vector2(4, 0)
	var relation_before: float = social.get_relation(village_a.id, village_b.id)
	if not sm._enslave_entity(intruder, village_b.id, village_a.id):
		errors.append("_enslave_entity should succeed with slavery policy")
	elif not intruder.is_slave:
		errors.append("Captured villager should be marked slave")
	elif intruder.village_id != village_b.id:
		errors.append("Slave should belong to capturing village")
	elif intruder.slave_origin_village_id != village_a.id:
		errors.append("Slave should remember origin village")
	elif intruder.job == "":
		errors.append("Slave should be assigned a basic job")
	elif intruder.job not in civ.get_slave_job_options(village_b):
		errors.append("Slave job should be a basic labor role")

	if social.get_relation(village_a.id, village_b.id) >= relation_before:
		errors.append("Enslavement should worsen relations")

	var jobs = root.get_node_or_null("JobManager")
	var slave_job_before: String = intruder.job
	if jobs:
		jobs.balance_village_jobs(vm, sm.get_entities())
	if intruder.job != slave_job_before:
		errors.append("Job balancing should not reassign slaves")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("SLAVERY_POLICY_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("SLAVERY_POLICY_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)

func _set_law(village: VillageManager.Village, law_id: String, enabled: bool) -> void:
	if enabled and law_id not in village.laws:
		village.laws.append(law_id)
	elif not enabled:
		village.laws.erase(law_id)
	if enabled and law_id == "closed_borders":
		village.laws.erase("open_borders")
	elif enabled and law_id == "open_borders":
		village.laws.erase("closed_borders")
