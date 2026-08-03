extends SceneTree

const SIM_SECONDS := 30.0

func _initialize() -> void:
	var errors: Array = []

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 777
	root.add_child(main)
	for _i in 4:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var humans_start: int = sm.get_human_count()
	if humans_start < 1:
		_fail(["No humans at sim start"])
		return

	var start_ticks: int = sm.sim_tick_count
	var target_ticks: int = start_ticks + int(SIM_SECONDS * GameConfig.SIM_TICK_RATE)
	while sm.sim_tick_count < target_ticks:
		await process_frame

	var humans_end: int = sm.get_human_count()
	if humans_end < 0:
		errors.append("Human count invalid after sim")

	if sm.entities.is_empty():
		errors.append("All entities gone after %ss sim" % SIM_SECONDS)

	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		errors.append("Village lost during sim")

	if errors.is_empty():
		print("GAMEPLAY_SIM_CHECK: PASS (%.0fs, humans %d→%d, entities %d)" % [
			SIM_SECONDS, humans_start, humans_end, sm.entities.size()
		])
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("GAMEPLAY_SIM_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
