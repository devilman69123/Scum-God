extends SceneTree

const SEED_COUNT := 20

func _initialize() -> void:
	var errors: Array = []
	for i in SEED_COUNT:
		var seed_val: int = i * 7919 + 42
		var result := await _test_seed(seed_val)
		if result != "":
			errors.append(result)

	if errors.is_empty():
		print("MULTI_SEED_CHECK: PASS (%d seeds)" % SEED_COUNT)
		quit(0)
	else:
		print("MULTI_SEED_CHECK: FAIL")
		for e in errors:
			print("  ERROR: ", e)
		quit(1)

func _test_seed(seed_val: int) -> String:
	# Only free the game scene — never autoloads on root.
	var existing := root.get_node_or_null("Main")
	if existing:
		existing.queue_free()
		await process_frame
		await process_frame

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		return "Seed %d: failed to load main.tscn" % seed_val

	var main := scene.instantiate()
	main.startup_seed = seed_val
	root.add_child(main)
	for _i in 4:
		await process_frame

	if root.get_node_or_null("SaveManager") == null:
		return "Seed %d: SaveManager autoload missing after scene load" % seed_val
	if root.get_node_or_null("EventBus") == null:
		return "Seed %d: EventBus autoload missing after scene load" % seed_val

	var sm = main.get_node("SpawnManager")
	var wm = main.get_node("WorldManager")
	var vm = main.get_node("VillageManager")

	if sm.get_human_count() < 1:
		return "Seed %d: no humans (entities=%d)" % [seed_val, sm.entities.size()]
	if wm.get_child_count() < 64:
		return "Seed %d: only %d chunks" % [seed_val, wm.get_child_count()]
	if vm.villages.is_empty():
		return "Seed %d: no village created" % seed_val

	var buildings := 0
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_building():
			buildings += 1
	if buildings < 1:
		return "Seed %d: no starter buildings" % seed_val

	return ""
