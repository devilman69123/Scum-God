extends SceneTree

func _initialize() -> void:
	var errors: Array = []
	for _i in 2:
		await process_frame

	var civ = root.get_node_or_null("CivilizationManager")
	if civ == null:
		_fail(["CivilizationManager missing"])
		return

	if not civ.building_requires_unlock("farm"):
		errors.append("farm should require unlock skill")
	if not civ.building_requires_unlock("fishing_dock"):
		errors.append("fishing_dock should require unlock skill")
	if civ.building_requires_unlock("hut"):
		errors.append("hut should not require unlock skill")

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	main.startup_seed = 9911
	root.add_child(main)
	for _j in 30:
		await process_frame

	var vm = main.get_node("VillageManager")
	var sm = main.get_node("SpawnManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	if civ.can_build(village, "fishing_dock"):
		errors.append("fishing_dock should be locked before dock skill")

	civ.unlock_skill(village, "build_fishing_dock", false)
	if not civ.can_build(village, "fishing_dock"):
		errors.append("fishing_dock should unlock after build_fishing_dock")

	if civ.can_build(village, "boatyard"):
		errors.append("boatyard should stay locked without build_boatyard")

	civ.unlock_skill(village, "build_boatyard", false)
	if not civ.can_build(village, "boatyard"):
		errors.append("boatyard should unlock after build_boatyard")

	if civ.can_produce_unit(village, "boat"):
		errors.append("boats should not be producible before boat_craft")

	civ.unlock_skill(village, "boat_craft", false)
	if not civ.can_produce_unit(village, "boat"):
		errors.append("boats should be producible after boat_craft")

	var center := Vector2(GameConfig.WORLD_WIDTH / 2, GameConfig.WORLD_HEIGHT / 2)
	var dock_pos := _find_water_adjacent_site(sm, center, 60)
	if dock_pos == Vector2.INF:
		errors.append("Could not find shore site for fishing dock test")
	else:
		var dock: SimEntity = sm.spawn_building("fishing_dock", dock_pos, village.id)
		if dock == null:
			errors.append("Failed to place fishing_dock on valid shore tile")
		else:
			vm.add_building(village.id, dock.id)
			dock.completed = true
			dock.build_progress = dock.build_time

		var boat: SimEntity = sm.spawn_boat(dock_pos + Vector2(1, 0), village.id)
		if boat == null or not boat.is_boat():
			errors.append("spawn_boat did not create a boat entity")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("BUILDING_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		for err in errors:
			push_error(err)
		print("BUILDING_SYSTEMS_CHECK: FAIL (%d)" % errors.size())
		quit(1)

func _find_water_adjacent_site(sm: Node, origin: Vector2, radius: int) -> Vector2:
	for r in range(1, radius + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var pos := origin + Vector2(dx, dy)
				if sm.can_place_building_type("fishing_dock", pos):
					return pos
	return Vector2.INF

func _fail(errors: Array) -> void:
	for err in errors:
		push_error(err)
	print("BUILDING_SYSTEMS_CHECK: FAIL (%d)" % errors.size())
	quit(1)
