extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var society = root.get_node_or_null("SocietyManager")
	if society == null:
		_fail(["SocietyManager autoload missing"])
		return

	if society.get_society_types().is_empty():
		errors.append("society.json not loaded")

	var expected_types := [
		"balanced", "peaceful", "aggressive", "traders", "hunters", "builders",
		"soldiers", "researchers", "farmers", "collectors", "pirates", "kidnappers"
	]
	for type_id in expected_types:
		if society.get_type_def(type_id).is_empty():
			errors.append("Missing society type: %s" % type_id)

	var expected_keys := [
		"farming", "hunting", "building", "soldiering", "trading",
		"researching", "collecting", "raiding", "kidnapping"
	]
	for key in expected_keys:
		if key not in society.get_priority_keys():
			errors.append("Missing priority key: %s" % key)

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	main.startup_seed = 9912
	root.add_child(main)
	for _j in 30:
		await process_frame

	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	if village.society_type == "":
		errors.append("Starter village should have society_type")
	if village.priorities.is_empty():
		errors.append("Starter village should have priorities")

	society.set_society_type(village, "peaceful")
	if not society.is_peaceful(village):
		errors.append("Peaceful society should be peaceful")
	if society.get_raid_chance(village) > 0.0:
		errors.append("Peaceful society should not raid")

	society.set_society_type(village, "aggressive")
	if not society.is_aggressive(village):
		errors.append("Aggressive society should be aggressive")
	if society.get_raid_chance(village) < 0.5:
		errors.append("Aggressive society should have high raid chance")

	society.set_society_type(village, "kidnappers")
	if society.get_kidnap_chance(village) < 0.9:
		errors.append("Kidnappers should have high kidnapping priority")

	society.set_priority(village, "farming", 0.9)
	if society.get_priority(village, "farming") < 0.89:
		errors.append("Priority override should apply")

	var targets: Dictionary = society.get_job_targets(village, 10)
	if targets.get("farmer", 0) < 1:
		errors.append("High farming priority should produce farmers")

	var village2: VillageManager.Village = vm.create_village(Vector2(80, 80))
	society.set_society_type(village2, "traders")
	if village2.society_type != "traders":
		errors.append("set_society_type should update village")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("SOCIETY_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		for err in errors:
			push_error(err)
		print("SOCIETY_SYSTEMS_CHECK: FAIL (%d)" % errors.size())
		quit(1)

func _fail(errors: Array) -> void:
	for err in errors:
		push_error(err)
	print("SOCIETY_SYSTEMS_CHECK: FAIL (%d)" % errors.size())
	quit(1)
