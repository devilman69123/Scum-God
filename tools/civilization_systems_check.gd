extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var civ = root.get_node_or_null("CivilizationManager")
	if civ == null:
		_fail(["CivilizationManager autoload missing"])
		return
	if civ.config.get("religions", []).is_empty():
		errors.append("civilization.json religions not loaded")

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 1204
	root.add_child(main)
	for _i in 4:
		await process_frame

	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_id: int = vm.villages.keys()[0]
	var village: VillageManager.Village = vm.get_village(village_id)
	if village.religion_id == "":
		errors.append("Starter village missing religion")
	if village.laws.is_empty():
		errors.append("Starter village missing default laws")

	if civ.get_diplomacy_stance(0.5) != "trading":
		errors.append("Diplomacy stance mapping wrong for 0.5")
	if civ.get_diplomacy_stance(-0.5) != "hostile":
		errors.append("Diplomacy stance mapping wrong for -0.5")

	village.laws.append("war_ban")
	if civ.can_launch_raid(village):
		errors.append("war_ban should block raids")
	village.laws.erase("war_ban")

	village.tech_points = 20
	civ._tick_tech(vm)
	if village.automatic and village.skills_unlocked.is_empty():
		errors.append("Tech research should unlock at least one skill")

	var village2: VillageManager.Village = vm.create_village(village.center + Vector2(70, 0))
	village2.skills_unlocked.append("trade_1")
	village.skills_unlocked.append("trade_1")
	vm.deposit(village_id, "food", 2)
	vm.deposit(village_id, "wood", 5)
	vm.deposit(village2.id, "food", 20)
	vm.deposit(village2.id, "wood", 10)
	var social = root.get_node("SocialManager")
	social.modify_relation(village_id, village2.id, 0.5, "test")
	var traded_before: int = int(village.stockpile.get("food", 0))
	civ._tick_trade(vm, 1)
	if int(village.stockpile.get("food", 0)) <= traded_before:
		errors.append("Trade tick should increase buyer food")

	var saved: Dictionary = civ.serialize()
	civ._trade_cooldowns.clear()
	civ.deserialize(saved)
	if civ._trade_cooldowns.is_empty() and not saved.get("trade_cooldowns", {}).is_empty():
		errors.append("Civilization trade cooldowns not restored")

	var save_mgr = root.get_node("SaveManager")
	if save_mgr.save_game("civ_test") and save_mgr.load_game("civ_test"):
		var reloaded: VillageManager.Village = vm.get_village(village_id)
		if reloaded.religion_id != village.religion_id:
			errors.append("Village religion lost after save/load")
		if reloaded.skills_unlocked.size() != village.skills_unlocked.size():
			errors.append("Village skills lost after save/load")
	save_mgr.delete_save("civ_test")

	if errors.is_empty():
		print("CIVILIZATION_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("CIVILIZATION_SYSTEMS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
