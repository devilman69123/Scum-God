extends SceneTree

const SEED_COUNT := 20

func _initialize() -> void:
	var errors: Array = []
	for i in SEED_COUNT:
		var result := await _test_seed(i * 7919 + 42)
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
	# Reload fresh scene each iteration
	for child in root.get_children():
		child.queue_free()
	await process_frame

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	root.add_child(main)
	# Re-generate with fixed seed to test variety
	var wm = main.get_node("WorldManager")
	var sm = main.get_node("SpawnManager")
	# Clear entities from auto-seed, regenerate
	sm.entities.clear()
	sm.next_id = 0
	wm.generate_world(seed_val)
	for _i in 3:
		await process_frame

	if sm.get_human_count() < 1:
		return "Seed %d: no humans (entities=%d)" % [seed_val, sm.entities.size()]
	if wm.get_child_count() < 64:
		return "Seed %d: only %d chunks" % [seed_val, wm.get_child_count()]
	return ""
