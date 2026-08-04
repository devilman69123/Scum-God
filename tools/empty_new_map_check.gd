extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	var session = root.get_node_or_null("GameSession")
	if session == null:
		_fail(["GameSession autoload missing"])
		return

	session.begin_new_game("empty_map_check", "Empty Map Check", "", 77777)

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 77777
	root.add_child(main)
	for _i in 6:
		await process_frame

	var sm = main.get_node_or_null("SpawnManager")
	var vm = main.get_node_or_null("VillageManager")
	if sm == null or vm == null:
		_fail(["Main scene missing SpawnManager or VillageManager"])
		return

	if sm.get_human_count() != 0:
		errors.append("New game should start with no humans, got %d" % sm.get_human_count())

	var animal_count := 0
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.entity_type == SimEntity.EntityType.ANIMAL and entity.alive:
			animal_count += 1
	if animal_count != 0:
		errors.append("New game should start with no animals, got %d" % animal_count)

	if not vm.villages.is_empty():
		errors.append("New game should start with no villages, got %d" % vm.villages.size())

	var chronicle = root.get_node_or_null("ChronicleManager")
	if chronicle:
		var recent: Array = chronicle.get_recent(3)
		var found_empty_msg := false
		for entry in recent:
			if str(entry).contains("empty land"):
				found_empty_msg = true
				break
		if not found_empty_msg:
			errors.append("Chronicle should note empty world start for new games")

	# Direct scene launch (tests/tools) should still seed starter content.
	main.queue_free()
	for _j in 2:
		await process_frame

	session.reset()
	var direct_main := scene.instantiate()
	direct_main.startup_seed = 88888
	root.add_child(direct_main)
	for _k in 6:
		await process_frame

	var direct_sm = direct_main.get_node("SpawnManager")
	var direct_vm = direct_main.get_node("VillageManager")
	if direct_sm.get_human_count() < 1:
		errors.append("Direct main launch should still seed starter humans")
	if direct_vm.villages.is_empty():
		errors.append("Direct main launch should still seed starter village")

	direct_main.queue_free()
	session.reset()

	_print_and_quit(errors)

func _fail(errors: Array) -> void:
	_print_and_quit(errors)

func _print_and_quit(errors: Array) -> void:
	if errors.is_empty():
		print("EMPTY_NEW_MAP_CHECK: PASS")
		quit(0)
	else:
		print("EMPTY_NEW_MAP_CHECK: FAIL")
		for e in errors:
			print("  ERROR: ", e)
		quit(1)
