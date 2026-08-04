extends SceneTree

## Run before a playtest: extended sim, save/load, menu launch, and feature smoke tests.
const SIM_SECONDS := 45.0

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	# Menu scene should build without resource errors.
	var menu_scene: PackedScene = load("res://scenes/main_menu.tscn")
	if menu_scene == null:
		_fail(["Failed to load main_menu.tscn"])
		return
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	for _j in 3:
		await process_frame
	if menu.get_child_count() < 1:
		errors.append("Main menu did not build UI")
	menu.queue_free()
	for _k in 2:
		await process_frame

	# New-game launch (deterministic seed for reproducible trial runs).
	var session = root.get_node_or_null("GameSession")
	if session:
		session.reset()

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 12026
	root.add_child(main)
	for _f in 6:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	var save_mgr = root.get_node("SaveManager")
	var civ = root.get_node_or_null("CivilizationManager")
	var life = root.get_node_or_null("LifeManager")

	if sm == null or vm == null:
		_fail(["Main scene missing core managers"])
		return
	if vm.villages.is_empty():
		errors.append("Starter village missing after launch")

	var humans_start: int = sm.get_human_count()
	if humans_start < 1:
		errors.append("No humans at sim start")

	# Extended sim at higher speed — catches runtime logic errors.
	sm.sim_speed = 8.0
	var start_ticks: int = sm.sim_tick_count
	var target_ticks: int = start_ticks + int(SIM_SECONDS * GameConfig.SIM_TICK_RATE)
	while sm.sim_tick_count < target_ticks:
		await process_frame

	if sm.get_human_count() < 1:
		errors.append("All humans died during extended sim")
	if vm.villages.is_empty():
		errors.append("Village lost during extended sim")

	# Save / load roundtrip with new entity fields.
	if not save_mgr.save_game("trial_readiness"):
		errors.append("save_game failed during trial check")
	else:
		var ticks_before: int = sm.sim_tick_count
		if not save_mgr.load_game("trial_readiness"):
			errors.append("load_game failed during trial check")
		elif sm.sim_tick_count != ticks_before:
			errors.append("sim_tick_count changed unexpectedly after load")
		save_mgr.delete_save("trial_readiness")

	# Smoke-test recent gameplay systems still wired.
	if civ:
		var village: VillageManager.Village = vm.get_village(vm.villages.keys()[0]) if not vm.villages.is_empty() else null
		if village and not civ.has_method("can_enter_territory"):
			errors.append("Border politics API missing")
		if village and not civ.has_method("allows_slavery"):
			errors.append("Slavery policy API missing")
	if life and not life.has_method("is_child"):
		errors.append("LifeManager child API missing")

	# Ensure no entity has invalid village references after sim.
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_human() and entity.alive and entity.village_id >= 0:
			if not vm.villages.has(entity.village_id):
				errors.append("Human %d references missing village %d" % [entity.id, entity.village_id])
				break
			var home: VillageManager.Village = vm.get_village(entity.village_id)
			if home == null or entity.id not in home.member_ids:
				errors.append("Human %d not listed in village %d members" % [entity.id, entity.village_id])
				break

	var humans_end: int = sm.get_human_count()
	var entity_count: int = sm.get_entities().size()
	if session:
		session.reset()
	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print(
			"TRIAL_READINESS_CHECK: PASS (%.0fs sim, humans %d, entities %d)" % [
				SIM_SECONDS, humans_end, entity_count
			]
		)
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("TRIAL_READINESS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
