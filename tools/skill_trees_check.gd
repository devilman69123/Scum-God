extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var civ = root.get_node_or_null("CivilizationManager")
	if civ == null:
		_fail(["CivilizationManager missing"])
		return

	if civ.get_skills().is_empty():
		errors.append("skill_trees.json not loaded")

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	main.startup_seed = 8808
	root.add_child(main)
	for _j in 30:
		await process_frame

	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	if not village.has_skill("foraging"):
		errors.append("Starter village should know foraging")
	if not civ.knows_crop(village, "wheat"):
		errors.append("Starter village should know wheat")

	village.skills_unlocked.erase("crop_corn")
	village.tech_points = 20
	if civ.knows_crop(village, "corn"):
		errors.append("Corn knowledge should be absent after erase")

	var era = root.get_node_or_null("EraManager")
	if era == null:
		errors.append("EraManager missing for era-gated crop test")
	elif era.has_method("set_village_era"):
		era.set_village_era(village, "bronze_age")

	if not civ.can_research(village, "crop_corn"):
		errors.append("Corn should be researchable once wheat is known and Bronze Age is reached")

	civ.unlock_skill(village, "crop_corn", false)
	if not civ.knows_crop(village, "corn"):
		errors.append("Manual unlock should grant corn knowledge")

	if not civ.prerequisites_met(village, "crop_corn"):
		errors.append("Corn prerequisites should be met after wheat knowledge")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("SKILL_TREES_CHECK: PASS")
		quit(0)
	else:
		for err in errors:
			push_error(err)
		print("SKILL_TREES_CHECK: FAIL (%d)" % errors.size())
		quit(1)

func _fail(errors: Array) -> void:
	for err in errors:
		push_error(err)
	print("SKILL_TREES_CHECK: FAIL (%d)" % errors.size())
	quit(1)
