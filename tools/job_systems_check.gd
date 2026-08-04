extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var jobs = root.get_node_or_null("JobManager")
	if jobs == null:
		_fail(["JobManager autoload missing"])
		return
	if jobs.get_jobs().is_empty():
		errors.append("jobs.json not loaded")

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	main.startup_seed = 8812
	root.add_child(main)
	for _j in 40:
		await process_frame

	var vm = main.get_node("VillageManager")
	var sm = main.get_node("SpawnManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	if not jobs.is_job_available(village, "gatherer"):
		errors.append("Gatherer should be available with foraging skill")
	if jobs.is_job_available(village, "hunter"):
		errors.append("Hunter should require hunting skill")
	if not jobs.is_job_available(village, "soldier"):
		errors.append("Soldier should be available with raid_warfare")

	village.skills_unlocked.append("hunting")
	if not jobs.is_job_available(village, "hunter"):
		errors.append("Hunter should unlock after hunting skill")

	if village.leader_id < 0:
		errors.append("Village should have a leader")
	else:
		var leader: SimEntity = sm.get_entities()[village.leader_id]
		if leader.job != "leader":
			errors.append("Leader should have leader job, got %s" % leader.job)

	var worker: SimEntity = null
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_human() and entity.alive and entity.village_id == village.id and entity.id != village.leader_id:
			worker = entity
			break
	if worker:
		worker.job = "gatherer"
		jobs.award_job_xp(worker, "gatherer", 25)
		if jobs.get_job_level(worker, "gatherer") < 2:
			errors.append("Job XP should produce level 2+ gatherer")
		var stay_low: float = jobs.get_stay_chance(worker)
		jobs.award_job_xp(worker, "gatherer", 80)
		var stay_high: float = jobs.get_stay_chance(worker)
		if stay_high <= stay_low:
			errors.append("Higher job level should increase stay chance")

	jobs.balance_village_jobs(vm, sm.get_entities())
	var assigned_jobs := 0
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.village_id == village.id and entity.is_human() and entity.alive and entity.job != "":
			assigned_jobs += 1
	if assigned_jobs < 3:
		errors.append("Job balance should assign roles to most villagers (got %d)" % assigned_jobs)

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("JOB_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	for err in errors:
		push_error(err)
	print("JOB_SYSTEMS_CHECK: FAIL (%d)" % errors.size())
	quit(1)
