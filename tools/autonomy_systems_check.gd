extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	main.startup_seed = 7731
	root.add_child(main)
	for _j in 30:
		await process_frame

	var vm = main.get_node("VillageManager")
	var civ = root.get_node("CivilizationManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_id: int = vm.villages.keys()[0]
	var village: VillageManager.Village = vm.get_village(village_id)
	if not village.automatic:
		errors.append("Starter village should default to automatic")

	village.automatic = false
	village.tech_points = 30
	var before: int = village.skills_unlocked.size()
	civ._tick_tech(vm)
	if village.skills_unlocked.size() != before:
		errors.append("Manual village should not auto-research")

	village.automatic = true
	village.tech_points = 30
	civ._tick_tech(vm)
	if village.skills_unlocked.size() <= before:
		errors.append("Automatic village should auto-research skills")

	vm.set_world_automatic(true)
	village.automatic = false
	var village2: VillageManager.Village = vm.create_village(village.center + Vector2(60, 0))
	village2.automatic = false
	village2.tech_points = 25
	var before2: int = village2.skills_unlocked.size()
	civ._tick_tech(vm)
	if village2.skills_unlocked.size() <= before2:
		errors.append("World automatic should force all villages to auto-research")

	if not vm.is_village_automatic(village2):
		errors.append("World automatic should mark villages as automatic")

	vm.set_world_automatic(true)
	var saved: Dictionary = vm.serialize()
	vm.set_world_automatic(false)
	vm.deserialize(saved)
	if not root.get_node("GameConfig").world_automatic:
		errors.append("world_automatic should restore from save")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("AUTONOMY_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("AUTONOMY_SYSTEMS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
