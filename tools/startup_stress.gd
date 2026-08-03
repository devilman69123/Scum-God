extends SceneTree

const RUNS := 10

func _initialize() -> void:
	var errors: Array = []
	for run in RUNS:
		var existing := root.get_node_or_null("Main")
		if existing:
			existing.queue_free()
			await process_frame
			await process_frame

		var scene: PackedScene = load("res://scenes/main.tscn")
		var main := scene.instantiate()
		root.add_child(main)
		for _i in 4:
			await process_frame

		var sm = main.get_node("SpawnManager")
		var humans: int = sm.get_human_count()
		if humans < 1:
			errors.append("Run %d: zero humans" % run)
		var wm = main.get_node("WorldManager")
		if wm.get_child_count() < 64:
			errors.append("Run %d: %d chunks (expected 64)" % [run, wm.get_child_count()])

	if errors.is_empty():
		print("STARTUP_STRESS: PASS (%d runs)" % RUNS)
		quit(0)
	else:
		print("STARTUP_STRESS: FAIL")
		for e in errors:
			print("  ERROR: ", e)
		quit(1)
