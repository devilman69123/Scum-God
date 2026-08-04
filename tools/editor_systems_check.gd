extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	for _i in 2:
		await process_frame

	var mod_loader: Node = root.get_node_or_null("ModLoader")
	var editor: Node = root.get_node_or_null("EditorAPI")
	if mod_loader == null:
		errors.append("ModLoader autoload missing")
	if editor == null:
		errors.append("EditorAPI autoload missing")
	if not errors.is_empty():
		_fail(errors)
		return

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 1306
	root.add_child(main)
	for _i in 4:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		_fail(["No starter village"])
		return

	var village_id: int = vm.villages.keys()[0]
	var human_id := -1
	for id in sm.get_entities():
		var entity: SimEntity = sm.get_entities()[id]
		if entity.is_human():
			human_id = id
			break
	if human_id < 0:
		errors.append("No human to edit")

	if human_id >= 0:
		if not editor.set_entity_field(human_id, "display_name", "Editor Test"):
			errors.append("set_entity_field failed")
		if editor.get_entity(human_id).display_name != "Editor Test":
			errors.append("Entity name not updated")

	if not editor.set_village_field(village_id, "food", 42):
		errors.append("set_village_field food failed")
	if int(vm.get_village(village_id).stockpile.get("food", 0)) != 42:
		errors.append("Village food not updated")

	var tile_x := int(vm.get_village(village_id).center.x)
	var tile_y := int(vm.get_village(village_id).center.y)
	if not editor.set_tile_field(tile_x, tile_y, "elevation", 0.88):
		errors.append("set_tile_field failed")

	editor.set_time_state(5, 2, 10)
	var time_mgr: Node = root.get_node("TimeManager")
	if time_mgr.year != 5 or time_mgr.season != 2:
		errors.append("set_time_state failed")

	if not editor.save_scenario("editor_test"):
		errors.append("save_scenario failed")
	if not editor.load_scenario("editor_test"):
		errors.append("load_scenario failed")

	var code: String = editor.encode_share_code()
	if code == "" or not code.begins_with("SGOD1:"):
		errors.append("encode_share_code failed")

	var social: Node = root.get_node("SocialManager")
	var village2: VillageManager.Village = vm.create_village(vm.get_village(village_id).center + Vector2(60, 0))
	editor.set_relation(village_id, village2.id, 0.75)
	if absf(social.get_relation(village_id, village2.id) - 0.75) > 0.01:
		errors.append("set_relation failed")

	var mod_data := {"founding_min_humans": 2}
	if not mod_loader.save_mod_json("social.json", mod_data):
		errors.append("save_mod_json failed")
	mod_loader.reload_game_data()
	if int(social.config.get("founding_min_humans", 3)) != 2:
		errors.append("Mod reload did not apply social override")

	var hud = main.get_node("HUD")
	if not hud.has_node("EditorPanel"):
		errors.append("EditorPanel missing from HUD")

	if errors.is_empty():
		print("EDITOR_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		_fail(errors)

func _fail(errors: Array) -> void:
	print("EDITOR_SYSTEMS_CHECK: FAIL")
	for e in errors:
		print("  ERROR: ", e)
	quit(1)
