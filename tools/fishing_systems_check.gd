extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	main.startup_seed = 8820
	root.add_child(main)
	for _j in 40:
		await process_frame

	var vm = main.get_node("VillageManager")
	var sm = main.get_node("SpawnManager")
	var jobs = root.get_node_or_null("JobManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	if not village.has_skill("fishing"):
		errors.append("Starter village should know fishing")

	if jobs and not jobs.is_job_available(village, "fisher"):
		errors.append("Fisher job should be available with fishing skill")

	var fisher: SimEntity = null
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_human() and entity.alive and entity.village_id == village.id and entity.id != village.leader_id:
			fisher = entity
			break
	if fisher == null:
		_fail(["No villager available for fishing test"])
		return

	fisher.job = "fisher"
	var spot: Vector2 = sm._find_nearest_fishing_spot(fisher)
	if spot == Vector2.INF:
		errors.append("Starter area should have a fishing spot near water")

	var food_before: int = int(village.stockpile.get("food", 0))
	fisher.position = spot
	sm.sim_speed = 10.0
	for _tick in 120:
		await process_frame

	var food_after: int = int(vm.get_village(village.id).stockpile.get("food", 0))
	if food_after <= food_before:
		errors.append("Fisher should deposit food from fishing (before %d, after %d)" % [food_before, food_after])

	if jobs.get_job_xp(fisher, "fisher") <= 0:
		errors.append("Fishing should award job XP")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("FISHING_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	for err in errors:
		push_error(err)
	print("FISHING_SYSTEMS_CHECK: FAIL (%d)" % errors.size())
	quit(1)
