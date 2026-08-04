extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var life = root.get_node_or_null("LifeManager")
	var jobs = root.get_node_or_null("JobManager")
	if life == null:
		_fail(["LifeManager autoload missing"])
		return
	if jobs == null:
		_fail(["JobManager autoload missing"])
		return

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	main.startup_seed = 16016
	root.add_child(main)
	for _j in 20:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	var parent_a: SimEntity = null
	var parent_b: SimEntity = null
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_human() and entity.alive and entity.village_id == village.id:
			if parent_a == null:
				parent_a = entity
			elif parent_b == null:
				parent_b = entity
				break
	if parent_a == null or parent_b == null:
		_fail(["Need two villagers for child test"])
		return

	parent_a.job = "farmer"
	parent_b.job = "gatherer"

	var child: SimEntity = sm.spawn_child(village.center + Vector2(2, 0), parent_a, parent_b)
	if child == null:
		errors.append("spawn_child failed")
	elif child.parent_ids.size() < 2:
		errors.append("Child should record both parents")
	elif not life.is_child(child):
		errors.append("Newborn should be a child")
	elif child.apprentice_job == "":
		errors.append("Child should apprentice a parent job")
	elif child.apprentice_job not in ["farmer", "gatherer"]:
		errors.append("Child apprentice job should match a parent (%s)" % child.apprentice_job)

	var work_job: String = life.get_child_work_job(child, sm.get_entities())
	if work_job not in ["farmer", "gatherer"]:
		errors.append("Child work job should follow a parent")

	if life.is_reproductive_adult(child):
		errors.append("Child should not be reproductive")

	# Coming of age at 16
	child.birth_year = root.get_node("TimeManager").get_year() - life.get_adult_age()
	child.adult_transitioned = false
	child.apprentice_job = "farmer"
	life.process_coming_of_age(sm, vm)
	if life.is_child(child):
		errors.append("Child should become adult after coming-of-age processing")
	if child.apprentice_job != "":
		errors.append("Apprentice job should clear after coming of age")
	if child.job == "":
		errors.append("Adult should receive a job after coming of age")

	# Job balancing should not override child apprentices
	var child_two: SimEntity = sm.spawn_child(village.center + Vector2(-2, 0), parent_a, parent_b)
	if child_two:
		var before_job: String = child_two.apprentice_job
		jobs.balance_village_jobs(vm, sm.get_entities())
		if child_two.apprentice_job != before_job and life.is_child(child_two):
			errors.append("Job balancing should not reassign child apprentice jobs")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("CHILD_APPRENTICESHIP_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("CHILD_APPRENTICESHIP_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
