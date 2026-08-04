extends SceneTree

func _initialize() -> void:
	var errors: Array = []
	for _i in 2:
		await process_frame

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	main.startup_seed = 7711
	root.add_child(main)
	for _j in 35:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	var civ = root.get_node_or_null("CivilizationManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	civ.unlock_skill(village, "build_horse_ranch", false)
	civ.unlock_skill(village, "horse_breaking", false)
	civ.unlock_skill(village, "build_stables", false)
	civ.unlock_skill(village, "build_carts", false)
	civ.unlock_skill(village, "trade_1", false)
	civ.unlock_skill(village, "road_networks", false)

	var human: SimEntity = null
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_human() and entity.alive:
			human = entity
			break
	if human == null:
		errors.append("No human for path wear test")

	if human:
		var start_wear := 0.0
		var tile: WorldTile = sm.world_manager.get_world_data().get_tile(int(human.position.x), int(human.position.y))
		if tile:
			start_wear = tile.path_wear
		human.job = "trader"
		human.uses_cart = true
		for _step in 40:
			sm._move_toward(human, human.position + Vector2(12, 0), 0.2)
			await process_frame
		tile = sm.world_manager.get_world_data().get_tile(int(human.position.x), int(human.position.y))
		if tile == null or tile.path_wear <= start_wear:
			errors.append("Frequent travel should increase path wear")

	var horse: SimEntity = sm.spawn_horse(village.center + Vector2(3, 0), village.id, false)
	if horse == null or not horse.is_horse():
		errors.append("spawn_horse failed")

	var cart: SimEntity = sm.spawn_cart(village.center + Vector2(5, 0), village.id)
	if cart == null or not cart.is_cart():
		errors.append("spawn_cart failed")

	if vm.get_defense_rating(village.id) < 0:
		errors.append("Defense rating invalid")

	var wall: SimEntity = sm.spawn_building("village_wall", village.center + Vector2(8, 0), village.id)
	if wall:
		wall.completed = true
		vm.add_building(village.id, wall.id)
		if vm.get_defense_rating(village.id) < 3:
			errors.append("Wall should contribute defense rating")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("TRAVEL_PATHS_CHECK: PASS")
		quit(0)
	else:
		for err in errors:
			push_error(err)
		print("TRAVEL_PATHS_CHECK: FAIL (%d)" % errors.size())
		quit(1)

func _fail(errors: Array) -> void:
	for err in errors:
		push_error(err)
	print("TRAVEL_PATHS_CHECK: FAIL (%d)" % errors.size())
	quit(1)
