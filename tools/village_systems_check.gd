extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 555
	root.add_child(main)
	for _i in 4:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_id: int = vm.villages.keys()[0]
	var village: VillageManager.Village = vm.get_village(village_id)
	var center: Vector2 = village.center

	# Food storage cap without granary
	var base_cap: int = vm.get_resource_capacity(village_id, "food")
	if base_cap != GameConfig.BASE_FOOD_STORAGE:
		errors.append("Expected base food cap %d, got %d" % [GameConfig.BASE_FOOD_STORAGE, base_cap])

	vm.deposit(village_id, "food", base_cap)
	var overflow: int = vm.deposit(village_id, "food", 5)
	if overflow != 0:
		errors.append("Deposit should reject overflow, added %d" % overflow)
	if village.stockpile["food"] != base_cap:
		errors.append("Stockpile exceeded cap: %d" % village.stockpile["food"])

	# Granary increases cap
	var granary_pos: Vector2 = center + Vector2(20, 0)
	if not sm.can_place_building(granary_pos, 12):
		granary_pos = center + Vector2(25, 10)
	var granary: SimEntity = sm.spawn_building("granary", granary_pos, village_id)
	if granary == null:
		errors.append("Failed to place granary")
	else:
		granary.completed = true
		var granary_cap: int = vm.get_resource_capacity(village_id, "food")
		var expected_cap: int = base_cap + granary.storage_capacity
		if granary_cap != expected_cap:
			errors.append("Granary cap wrong: expected %d, got %d" % [expected_cap, granary_cap])

	# Building overlap prevention
	var hut_pos: Vector2 = center + Vector2(15, 15)
	if not sm.can_place_building(hut_pos, 12):
		hut_pos = center + Vector2(30, 30)
	var hut1: SimEntity = sm.spawn_building("hut", hut_pos, village_id)
	if hut1 == null:
		errors.append("Failed to place first hut")
	var hut2: SimEntity = sm.spawn_building("hut", hut_pos, village_id)
	if hut2 != null:
		errors.append("Overlapping hut placement should fail")

	# Nearest village assignment
	var far_center: Vector2 = Vector2(40, 40)
	var village2: VillageManager.Village = vm.create_village(far_center)
	var assign_pos: Vector2 = center + Vector2(2, 2)
	var nearest: int = vm.get_nearest_village_id(assign_pos)
	if nearest != village_id:
		errors.append("Nearest village should be starter (id %d), got %d" % [village_id, nearest])

	var far_pos: Vector2 = far_center + Vector2(2, 2)
	if vm.get_nearest_village_id(far_pos) != village2.id:
		errors.append("Far placement should map to second village")

	if errors.is_empty():
		print("VILLAGE_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("VILLAGE_SYSTEMS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
