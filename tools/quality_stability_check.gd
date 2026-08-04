extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var editor: Node = root.get_node_or_null("EditorAPI")
	if save_mgr == null:
		_fail(["SaveManager missing"])
		return
	if editor == null:
		_fail(["EditorAPI missing"])
		return

	# Migration injects missing Phase 5/6 keys.
	var legacy: Dictionary = {
		"version": "0.5.0",
		"world": {"seed": 1, "world": {"modified_chunks": {}}},
		"entities": {"next_id": 1, "entities": [], "sim_tick_count": 0},
		"villages": {"next_village_id": 0, "villages": []},
		"chronicle": {},
		"time": {},
		"names": {},
		"social": {},
		"civilization": {},
	}
	var migrated: Dictionary = save_mgr.migrate_save(legacy.duplicate(true))
	var save_version: String = GameConfig.SAVE_VERSION
	if not migrated.has("dynasties"):
		errors.append("Migration missing dynasties")
	if not migrated.has("disasters"):
		errors.append("Migration missing disasters")
	if not migrated["entities"].has("active_raids"):
		errors.append("Migration missing active_raids")
	if migrated.get("version", "") != save_version:
		errors.append("Migration did not bump version to %s" % save_version)

	# Atomic write roundtrip.
	var tmp_path := "user://saves/quality_test.json"
	var payload := {"version": save_version, "marker": 42}
	if not save_mgr.write_json_file(tmp_path, payload):
		errors.append("write_json_file failed")
	var loaded: Dictionary = save_mgr.read_json_file(tmp_path)
	if int(loaded.get("marker", 0)) != 42:
		errors.append("Atomic write readback failed")
	save_mgr.delete_save("quality_test")

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 909
	root.add_child(main)
	for _i in 4:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	var ticks_before: int = sm.sim_tick_count
	if not save_mgr.save_game("stability_test"):
		errors.append("save_game failed")
	if not save_mgr.load_game("stability_test"):
		errors.append("load_game failed")
	if sm.sim_tick_count != ticks_before:
		errors.append("sim_tick_count changed after load roundtrip")
	save_mgr.delete_save("stability_test")

	# Editor village membership sync.
	if vm.villages.is_empty():
		errors.append("No villages for editor sync test")
	else:
		var village_id: int = vm.villages.keys()[0]
		var human_id := -1
		for id in sm.get_entities():
			var entity: SimEntity = sm.get_entities()[id]
			if entity.is_human() and entity.alive:
				human_id = id
				break
		if human_id >= 0:
			var village2: VillageManager.Village = vm.create_village(
				vm.get_village(village_id).center + Vector2(50, 0), "Sync Test"
			)
			if editor.set_entity_field(human_id, "village_id", village2.id):
				var moved: SimEntity = sm.get_entities()[human_id]
				if moved.village_id != village2.id:
					errors.append("Editor village_id not applied")
				if human_id not in village2.member_ids:
					errors.append("Editor add_member not called")
				if human_id in vm.get_village(village_id).member_ids:
					errors.append("Editor remove_member not called")
			else:
				errors.append("set_entity_field village_id failed")

	var code: String = editor.encode_share_code()
	if code == "" or not code.begins_with("SGOD1:"):
		errors.append("encode_share_code failed on small world")

	if errors.is_empty():
		print("QUALITY_STABILITY_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("QUALITY_STABILITY_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
