extends SceneTree

func _initialize() -> void:
	var errors: Array = []
	var warnings: Array = []

	for autoload_name in ["GameSession", "SettingsManager", "MapLibrary"]:
		if root.get_node_or_null(autoload_name) == null:
			errors.append("Autoload missing: " + autoload_name)

	var menu_scene: PackedScene = load("res://scenes/main_menu.tscn")
	if menu_scene == null:
		errors.append("Failed to load main_menu.tscn")
	else:
		var menu := menu_scene.instantiate()
		if menu == null:
			errors.append("Failed to instantiate main menu")
		else:
			root.add_child(menu)
			for i in 2:
				await process_frame
			if menu.get_child_count() < 1:
				errors.append("Main menu did not build UI")
			menu.queue_free()

	for scene_path in [
		"res://scenes/save_select.tscn",
		"res://scenes/settings_menu.tscn",
		"res://scenes/map_creator.tscn",
	]:
		var packed: PackedScene = load(scene_path)
		if packed == null:
			errors.append("Failed to load scene: " + scene_path)

	var game_session := root.get_node_or_null("GameSession")
	var settings_manager := root.get_node_or_null("SettingsManager")
	var map_library := root.get_node_or_null("MapLibrary")
	var save_manager := root.get_node_or_null("SaveManager")

	if game_session == null:
		errors.append("GameSession autoload missing")
	if settings_manager == null:
		errors.append("SettingsManager autoload missing")
	if map_library == null:
		errors.append("MapLibrary autoload missing")

	if game_session and game_session.create_new_slot_id() == "":
		errors.append("GameSession.create_new_slot_id returned empty")

	if settings_manager and (settings_manager.master_volume < 0.0 or settings_manager.master_volume > 1.0):
		errors.append("SettingsManager master_volume out of range")

	if map_library and map_library.list_maps() == null:
		errors.append("MapLibrary.list_maps returned null")

	if save_manager and save_manager.list_saves() == null:
		errors.append("SaveManager.list_saves returned null")

	var main_scene: PackedScene = load("res://scenes/main.tscn")
	if main_scene == null:
		errors.append("Failed to load main.tscn")
	elif game_session:
		game_session.begin_new_game("menu_check_slot", "Menu Check World", "", 424242)
		var main := main_scene.instantiate()
		if main == null:
			errors.append("Failed to instantiate main scene")
		else:
			main.startup_seed = 424242
			root.add_child(main)
			for i in 4:
				await process_frame
			var wm = main.get_node_or_null("WorldManager")
			if wm == null:
				errors.append("Main scene missing WorldManager after new-game launch")
			elif wm.get_child_count() < 64:
				errors.append("World not generated for new-game launch")
			main.queue_free()
		game_session.reset()

	_print_and_quit(errors, warnings)

func _print_and_quit(errors: Array, warnings: Array) -> void:
	if warnings.size() > 0:
		print("MENU_SYSTEMS_CHECK: WARNINGS")
		for w in warnings:
			print("  WARN: ", w)
	if errors.is_empty():
		print("MENU_SYSTEMS_CHECK: PASS")
		quit(0)
	else:
		print("MENU_SYSTEMS_CHECK: FAIL")
		for e in errors:
			print("  ERROR: ", e)
		quit(1)
