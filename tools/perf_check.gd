extends SceneTree

const SpatialGridScript = preload("res://scripts/world/spatial_grid.gd")

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var gc: Node = root.get_node_or_null("GameConfig")
	if gc == null:
		errors.append("GameConfig autoload missing")
	elif gc.entity_cap <= 0:
		errors.append("entity_cap invalid")
	elif gc.full_ai_cap <= 0:
		errors.append("full_ai_cap invalid")
	elif gc.sim_tick_rate <= 0.0:
		errors.append("sim_tick_rate invalid")
	elif gc.ai_tick_rate <= 0.0:
		errors.append("ai_tick_rate invalid")
	elif gc.max_sim_ticks_per_frame < 1:
		errors.append("max_sim_ticks_per_frame invalid")

	var grid = SpatialGridScript.new()
	grid.insert(1, Vector2(10, 10))
	grid.insert(2, Vector2(11, 10))
	grid.insert(3, Vector2(50, 50))
	if grid.query_near(Vector2(10, 10), 4.0).size() < 2:
		errors.append("SpatialGrid near query missed neighbors")
	var near_entity := SimEntity.new(2)
	near_entity.position = Vector2(11, 10)
	if grid.query_nearest_id(Vector2(10, 10), {2: near_entity}, 8.0, Callable()) != 2:
		errors.append("SpatialGrid nearest query failed")
	grid.update_position(1, Vector2(12, 10))
	grid.remove(2)
	if grid.query_near(Vector2(10, 10), 4.0).size() != 1:
		errors.append("SpatialGrid update/remove failed")

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	main.startup_seed = 4242
	for _j in 30:
		await process_frame

	var sm: Node2D = main.get_node("SpawnManager")
	if sm == null:
		errors.append("SpawnManager missing")
	elif not sm.get("_spatial_grid"):
		errors.append("SpawnManager missing spatial grid")
	elif sm.get_human_count() < 1:
		errors.append("Expected humans after startup")

	if sm and sm.get_human_count() > 0:
		var before: int = sm.get_human_count()
		for id in sm.get_entities():
			var entity = sm.get_entities()[id]
			if entity.is_human() and entity.alive:
				sm.kill_entity(entity, "perf_test")
				break
		if sm.get_human_count() != before - 1:
			errors.append("Cached human count did not decrement on kill")

	main.queue_free()
	for _k in 5:
		await process_frame

	if errors.is_empty():
		print("PERF_CHECK: PASS")
		quit(0)
	else:
		for err in errors:
			push_error(err)
		print("PERF_CHECK: FAIL (%d)" % errors.size())
		quit(1)
