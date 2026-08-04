extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var era = root.get_node_or_null("EraManager")
	if era == null:
		_fail(["EraManager autoload missing"])
		return
	if era.get_eras().is_empty():
		errors.append("eras.json not loaded")

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	main.startup_seed = 8844
	root.add_child(main)
	for _j in 30:
		await process_frame

	var vm = main.get_node("VillageManager")
	var civ = root.get_node("CivilizationManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	if village.era_id == "":
		errors.append("Starter village should have era_id")

	var iron: Dictionary = civ.get_skill_def("iron_weapons")
	if int(iron.get("era_level", 0)) < 3:
		errors.append("iron_weapons should require era 3")

	if era.skill_available_in_era(iron, village):
		errors.append("Stone age village should not access iron_weapons")

	var village2: VillageManager.Village = vm.create_village(Vector2(40, 40), "EraTest")
	var starter_level: int = era.get_village_era_level(village)
	era.set_village_era(village2, "bronze_age")
	if era.get_village_era_level(village2) != 2:
		errors.append("Manual set_village_era should set bronze age on one village")
	if era.get_village_era_level(village) != starter_level:
		errors.append("Setting another village's era should not change unrelated villages")
	if "crop_corn" not in village2.skills_researchable:
		errors.append("Bronze age village should unlock crop_corn research")

	village.era_xp = 100
	era.sync_era_progress(village)
	if era.get_village_era_level(village) < 3:
		errors.append("100 XP should advance to at least Iron Age (level 3), got %d" % era.get_village_era_level(village))

	var saved: Dictionary = vm.serialize()
	vm.deserialize(saved)
	var restored: VillageManager.Village = vm.get_village(village.id)
	if restored.era_id != village.era_id:
		errors.append("era_id should persist through village serialize")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("ERA_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("ERA_SYSTEMS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
