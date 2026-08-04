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

	# Emergent founding from unaffiliated cluster (5 people, long enough together)
	var cluster_origin: Vector2 = Vector2(180, 180)
	for i in 5:
		var pos := cluster_origin + Vector2(i, 0)
		var human: SimEntity = sm.spawn_entity("HUMAN", pos)
		if human:
			human.village_id = -1
	var villages_before: int = vm.villages.size()
	vm.check_emergent_founding()
	vm.check_emergent_founding()
	if vm.villages.size() <= villages_before:
		errors.append("Emergent founding should create a new village after 5 settlers team up")

	var new_vid: int = -1
	for vid in vm.villages:
		if vid == village_a or vid == village_b.id:
			continue
		if vm.get_live_member_count(vid) >= 5:
			new_vid = vid
			break
	if new_vid >= 0:
		var founded: VillageManager.Village = vm.get_village(new_vid)
		if vm.get_live_member_count(new_vid) < 5:
			errors.append("Founded village should have 5 members")
		var job_counts: Dictionary = {}
		for member_id in founded.member_ids:
			if sm.get_entities().has(member_id):
				var job_name: String = sm.get_entities()[member_id].job
				job_counts[job_name] = int(job_counts.get(job_name, 0)) + 1
		if int(job_counts.get("leader", 0)) != 1:
			errors.append("Founded village should have exactly one leader job")
		if int(job_counts.get("soldier", 0)) != 1:
			errors.append("Founded village should start with 1 soldier")
		if int(job_counts.get("farmer", 0)) != 1:
			errors.append("Founded village should start with 1 farmer")
		if int(job_counts.get("gatherer", 0)) != 1:
			errors.append("Founded village should start with 1 gatherer")
		if int(job_counts.get("worker", 0)) != 1:
			errors.append("Founded village should start with 1 worker")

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
