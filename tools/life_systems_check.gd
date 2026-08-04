extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	main.startup_seed = 31415
	for _j in 40:
		await process_frame

	var sm: Node2D = main.get_node("SpawnManager")
	if sm == null:
		_fail(["SpawnManager missing"])
		return

	var center := Vector2(128, 128)
	var deer: SimEntity = sm.spawn_entity("DEER", center + Vector2(2, 2))
	var wheat: SimEntity = sm.spawn_entity("WHEAT_SEED", center + Vector2(-2, -2))
	if deer == null or deer.entity_type != SimEntity.EntityType.ANIMAL or deer.subtype != "deer":
		errors.append("DEER spawn failed")
	if wheat == null or wheat.entity_type != SimEntity.EntityType.CROP or wheat.subtype != "wheat":
		errors.append("WHEAT_SEED spawn failed")

	var start_ticks: int = sm.sim_tick_count
	var gc: Node = root.get_node_or_null("GameConfig")
	var tick_rate: float = gc.sim_tick_rate if gc else 10.0
	var target: int = start_ticks + int(25.0 * tick_rate)
	while sm.sim_tick_count < target:
		await process_frame

	if wheat and wheat.growth_progress < 0.5:
		errors.append("Wheat did not grow (%.2f)" % wheat.growth_progress)

	main.queue_free()
	for _k in 5:
		await process_frame

	if errors.is_empty():
		print("LIFE_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		for err in errors:
			push_error(err)
		print("LIFE_SYSTEMS_CHECK: FAIL (%d)" % errors.size())
		quit(1)

func _fail(errors: Array) -> void:
	for err in errors:
		push_error(err)
	print("LIFE_SYSTEMS_CHECK: FAIL (%d)" % errors.size())
	quit(1)
