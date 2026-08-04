extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var civ = root.get_node_or_null("CivilizationManager")
	var social = root.get_node_or_null("SocialManager")
	if civ == null or social == null:
		_fail(["CivilizationManager or SocialManager missing"])
		return

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	main.startup_seed = 9040
	root.add_child(main)
	for _j in 20:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_a: VillageManager.Village = vm.get_village(vm.villages.keys()[0])
	var village_b: VillageManager.Village = vm.create_village(village_a.center + Vector2(80, 0), "Border Test")

	if not civ.has_method("can_enter_territory"):
		errors.append("CivilizationManager missing can_enter_territory")
	if not civ.has_method("has_closed_borders"):
		errors.append("CivilizationManager missing has_closed_borders")

	if not civ.can_enter_territory(village_a.id, village_b, social):
		errors.append("Neutral villages should allow entry by default")

	_set_law(village_b, "closed_borders", true)
	if not village_b.has_law("closed_borders"):
		errors.append("closed_borders law should be enabled")
	if village_b.has_law("open_borders"):
		errors.append("closed_borders should remove open_borders")

	if civ.can_enter_territory(village_a.id, village_b, social):
		errors.append("Closed borders should block neutral foreign entry")

	social.modify_relation(village_a.id, village_b.id, -0.5, "test war")
	if not civ.is_at_war_with(social, village_a.id, village_b.id):
		errors.append("Hostile relation should count as at war")
	if not civ.can_enter_territory(village_a.id, village_b, social):
		errors.append("At-war villages should be allowed into closed territory")

	_set_law(village_b, "open_borders", true)
	if village_b.has_law("closed_borders"):
		errors.append("open_borders should remove closed_borders")
	if not civ.can_enter_territory(village_a.id, village_b, social):
		errors.append("Open borders should always allow entry")

	# Movement blocking: foreign villager should not enter closed territory.
	_set_law(village_b, "closed_borders", true)
	_set_law(village_b, "open_borders", false)
	social.set_relation_value(village_a.id, village_b.id, 0.2)

	var foreigner: SimEntity = null
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_human() and entity.alive and entity.village_id == village_a.id:
			foreigner = entity
			break

	var inside_pos := village_b.center + Vector2(5, 0)
	if foreigner == null:
		errors.append("No foreign villager for movement test")
	else:
		if sm._can_entity_enter_position(foreigner, inside_pos):
			errors.append("Foreign villager should be blocked from closed-border territory")

	var raider: SimEntity = sm.spawn_entity("HUMAN", village_b.center + Vector2(village_b.territory_radius + 4, 0))
	if raider == null:
		errors.append("Failed to spawn raider")
	else:
		raider.village_id = village_a.id
		raider.job = "raider"
		raider.raid_target_village_id = village_b.id
		sm._active_raids[village_a.id] = village_b.id
		if not sm._can_entity_enter_position(raider, inside_pos):
			errors.append("Raider should be allowed into closed-border territory")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("BORDER_POLITICS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("BORDER_POLITICS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)

func _set_law(village: VillageManager.Village, law_id: String, enabled: bool) -> void:
	if enabled and law_id not in village.laws:
		village.laws.append(law_id)
	elif not enabled:
		village.laws.erase(law_id)
	if enabled:
		if law_id == "closed_borders":
			village.laws.erase("open_borders")
		elif law_id == "open_borders":
			village.laws.erase("closed_borders")
