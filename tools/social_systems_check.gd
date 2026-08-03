extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var social = root.get_node_or_null("SocialManager")
	if social == null:
		_fail(["SocialManager autoload missing"])
		return
	if float(social.config.get("territory_radius_base", 0)) <= 0:
		errors.append("social.json config not loaded")

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 901
	root.add_child(main)
	for _i in 4:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_a: int = vm.villages.keys()[0]
	var leader_name: String = vm.get_leader_name(village_a)
	if leader_name == "":
		errors.append("Starter village should have a leader")

	if social.get_relation(village_a, village_a) != 1.0:
		errors.append("Self-relation should be 1.0")

	var far_center: Vector2 = Vector2(48, 48)
	var village_b: VillageManager.Village = vm.create_village(far_center)
	vm.deposit(village_b.id, "food", 12)

	social.modify_relation(village_a, village_b.id, -0.3, "test feud")
	if social.get_relation(village_a, village_b.id) > -0.25:
		errors.append("Relation modify failed")

	social.on_border_trespass(village_a, village_b.id, 1)
	var after_trespass: float = social.get_relation(village_a, village_b.id)
	if after_trespass >= -0.25:
		errors.append("Border trespass should lower relation")

	var raid_target: int = social.find_raid_target(village_a, vm)
	if raid_target != village_b.id:
		errors.append("find_raid_target should pick stocked rival village")

	# Leader election picks healthiest member
	for member_id in vm.get_village(village_a).member_ids:
		if sm.get_entities().has(member_id):
			sm.get_entities()[member_id].health = 10.0
	var strong: SimEntity = sm.spawn_entity("HUMAN", vm.get_village(village_a).center + Vector2(2, 0))
	strong.health = 95.0
	vm.add_member(village_a, strong.id)
	strong.village_id = village_a
	var elected: int = vm.pick_leader(village_a)
	if elected != strong.id:
		errors.append("Leader should be healthiest villager")

	# Emergent founding from unaffiliated cluster
	var cluster_origin: Vector2 = Vector2(180, 180)
	var wanderers: Array = []
	for i in 3:
		var pos := cluster_origin + Vector2(i, 0)
		var human: SimEntity = sm.spawn_entity("HUMAN", pos)
		if human:
			human.village_id = -1
			wanderers.append(human)
	var villages_before: int = vm.villages.size()
	vm.check_emergent_founding()
	if vm.villages.size() <= villages_before:
		errors.append("Emergent founding should create a new village")

	# Social save roundtrip
	var saved: Dictionary = social.serialize()
	social.relations.clear()
	social.deserialize(saved)
	if social.get_relation(village_a, village_b.id) > -0.25:
		errors.append("Social relations lost after deserialize")

	var save_mgr = root.get_node("SaveManager")
	if not save_mgr.save_game("social_test"):
		errors.append("save_game failed")
	elif not save_mgr.load_game("social_test"):
		errors.append("load_game failed")
	else:
		if social.get_relation(village_a, village_b.id) > -0.25:
			errors.append("Social relations lost after full save/load")
	save_mgr.delete_save("social_test")

	# Run sim long enough for village AI without crashing
	sm.sim_speed = 10.0
	var start_ticks: int = sm.sim_tick_count
	while sm.sim_tick_count < start_ticks + 120:
		await process_frame

	if errors.is_empty():
		print("SOCIAL_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("SOCIAL_SYSTEMS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
