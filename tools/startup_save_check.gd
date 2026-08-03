extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 4242
	root.add_child(main)
	for _i in 4:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var humans_before: int = sm.get_human_count()
	if humans_before < 1:
		_fail(["No humans before save"])
		return

	var save_mgr = root.get_node("SaveManager")
	if not save_mgr.save_game("startup_test"):
		_fail(["save_game returned false"])
		return

	var first_entity_id: int = -1
	for id in sm.get_entities():
		first_entity_id = id
		break

	if not save_mgr.load_game("startup_test"):
		_fail(["load_game returned false"])
		return

	for _i in 2:
		await process_frame

	if sm.get_human_count() < 1:
		errors.append("No humans after load (had %d)" % humans_before)

	var wm = main.get_node("WorldManager")
	if wm.get_child_count() < 64:
		errors.append("Only %d chunks after load" % wm.get_child_count())

	if first_entity_id >= 0 and not sm.get_entities().has(first_entity_id):
		errors.append("Entity %d missing after load" % first_entity_id)

	save_mgr.delete_save("startup_test")

	if errors.is_empty():
		print("STARTUP_SAVE_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("STARTUP_SAVE_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
