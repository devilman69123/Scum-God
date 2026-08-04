extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	main.startup_seed = 4421
	root.add_child(main)
	for _i in 30:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_id: int = vm.villages.keys()[0]
	var village: VillageManager.Village = vm.get_village(village_id)
	var hq_found := false
	for building_id in village.building_ids:
		if not sm.get_entities().has(building_id):
			continue
		var entity: SimEntity = sm.get_entities()[building_id]
		if entity.is_building() and sm.is_village_hq_building(entity.building_type):
			hq_found = true
			if not entity.completed:
				errors.append("Village HQ should spawn completed")
			if entity.village_id != village_id:
				errors.append("Village HQ should belong to its village")
	if not hq_found:
		errors.append("Starter village should have a Village HQ building")

	if not sm.building_defs.has("village_hq"):
		errors.append("buildings.json missing village_hq")

	var panel = main.get_node("HUD/VillageManagementPanel")
	if panel == null:
		errors.append("VillageManagementPanel missing from HUD")
	else:
		var bus: Node = root.get_node_or_null("EventBus")
		if bus and bus.has_signal("village_hq_clicked"):
			bus.village_hq_clicked.emit(village_id)
			for _j in 2:
				await process_frame
			if not panel.visible:
				errors.append("VillageManagementPanel should be visible after HQ click")
		else:
			errors.append("EventBus missing village_hq_clicked signal")

	main.queue_free()
	for _m in 5:
		await process_frame

	if errors.is_empty():
		print("VILLAGE_HQ_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("VILLAGE_HQ_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
