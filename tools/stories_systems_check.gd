extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	for autoload_name in ["DynastyManager", "DisasterManager", "AudioManager"]:
		if root.get_node_or_null(autoload_name) == null:
			errors.append("Missing autoload: " + autoload_name)

	var file := FileAccess.open("res://data/disasters.json", FileAccess.READ)
	if file == null:
		errors.append("Missing disasters.json")

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 505
	root.add_child(main)
	for _i in 4:
		await process_frame

	var vm = main.get_node("VillageManager")
	var sm = main.get_node("SpawnManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_id: int = vm.villages.keys()[0]
	for member_id in vm.get_village(village_id).member_ids:
		var entity: SimEntity = sm.get_entities()[member_id]
		if entity.is_human() and entity.dynasty_id < 0:
			errors.append("Humans in starter village should have dynasties")

	var dynasty_mgr = root.get_node("DynastyManager")
	if dynasty_mgr.dynasties.is_empty():
		errors.append("Expected at least one dynasty")

	var disaster_mgr = root.get_node("DisasterManager")
	var drought_def: Dictionary = {}
	for entry in disaster_mgr.config.get("disasters", []):
		if entry.get("id", "") == "drought":
			drought_def = entry
			break
	if drought_def.is_empty():
		errors.append("Drought definition missing")
	else:
		disaster_mgr._trigger_disaster(drought_def, vm, sm, sm.sim_tick_count)
		if disaster_mgr.active_disasters.is_empty():
			errors.append("Drought disaster should become active")

	var chronicle = root.get_node("ChronicleManager")
	if chronicle.entries.is_empty():
		errors.append("Chronicle should have entries")
	var last = chronicle.entries.back()
	if not (last is Dictionary and last.has("category")):
		errors.append("Chronicle entries should be categorized dicts")
	if chronicle.get_recent_formatted(1) == "":
		errors.append("Formatted chronicle should not be empty")

	var audio = root.get_node("AudioManager")
	if audio._streams.is_empty():
		errors.append("Audio streams not built")

	var save_mgr = root.get_node("SaveManager")
	if save_mgr.save_game("stories_test") and save_mgr.load_game("stories_test"):
		if dynasty_mgr.dynasties.is_empty():
			errors.append("Dynasties lost after save/load")
	save_mgr.delete_save("stories_test")

	if errors.is_empty():
		print("STORIES_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("STORIES_SYSTEMS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
