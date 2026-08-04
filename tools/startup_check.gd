extends SceneTree

func _initialize() -> void:
	var errors: Array = []
	var warnings: Array = []

	for path in ["res://data/biomes.json", "res://data/spawn_tables.json", "res://data/buildings.json", "res://data/names.json", "res://data/social.json", "res://data/civilization.json", "res://data/society.json", "res://data/eras.json", "res://data/jobs.json", "res://data/disasters.json"]:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			errors.append("Missing data file: " + path)
			continue
		var json := JSON.new()
		if json.parse(file.get_as_text()) != OK:
			errors.append("Invalid JSON: " + path)

	for autoload_name in ["GameConfig", "EventBus", "GameSession", "SettingsManager", "MapLibrary", "SaveManager", "ChronicleManager", "NameGenerator", "TimeManager", "SocialManager", "CivilizationManager", "SocietyManager", "EraManager", "JobManager", "DynastyManager", "DisasterManager", "AudioManager"]:
		if root.get_node_or_null(autoload_name) == null:
			errors.append("Autoload missing before scene load: " + autoload_name)

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		errors.append("Failed to load main.tscn")
		_print_and_quit(errors, warnings)
		return

	var main := scene.instantiate()
	if main == null:
		errors.append("Failed to instantiate main scene")
		_print_and_quit(errors, warnings)
		return

	main.startup_seed = 12345
	root.add_child(main)
	for i in 4:
		await process_frame

	for autoload_name in ["GameConfig", "EventBus", "GameSession", "SettingsManager", "MapLibrary", "SaveManager", "ChronicleManager", "NameGenerator", "TimeManager", "SocialManager", "CivilizationManager", "SocietyManager", "EraManager", "JobManager", "DynastyManager", "DisasterManager", "AudioManager"]:
		if root.get_node_or_null(autoload_name) == null:
			errors.append("Autoload missing after scene load: " + autoload_name)

	var node_paths := [
		"WorldManager", "SpawnManager", "GodToolManager", "VillageManager",
		"GameCamera", "HUD",
		"HUD/LeftDock/Margin/HBox/CategoryTabs",
		"HUD/LeftDock/Margin/HBox/PowerScroll/PowerGrid",
		"HUD/TopInfo/Margin/HBox/ToolLabel",
		"HUD/TimeDock/Margin/HBox/PauseBtn",
		"HUD/BrushPanel/Margin/VBox/BrushRadius",
		"HUD/InspectPanel/MarginContainer/VBox/InspectText",
		"HUD/DiplomacyPanel/Margin/VBox/DiplomacyText",
		"HUD/VillageManagementPanel",
		"HUD/RadialMenu", "HUD/ChroniclePanel", "HUD/VoidBackground",
	]
	for p in node_paths:
		if main.get_node_or_null(p) == null:
			errors.append("Missing node: " + p)

	var wm = main.get_node("WorldManager")
	if wm.get_child_count() < 64:
		errors.append("Expected 64 chunk renderers, got %d" % wm.get_child_count())
	if wm.world_data == null:
		errors.append("WorldManager.world_data not initialized")
	if wm.biome_registry == null or wm.biome_registry.biomes.is_empty():
		errors.append("BiomeRegistry not loaded")

	var sm = main.get_node("SpawnManager")
	var humans: int = sm.get_human_count()
	if humans < 1:
		errors.append("No humans spawned (starter content did not run)")
	elif humans < 5:
		warnings.append("Only %d humans spawned (expected 5)" % humans)

	var entities: Dictionary = sm.get_entities()
	if entities.is_empty():
		errors.append("No entities in world at all")

	var buildings := 0
	for id in entities:
		if entities[id].is_building():
			buildings += 1
	if buildings < 1:
		errors.append("No starter buildings spawned")

	var vm = main.get_node("VillageManager")
	if vm.villages.is_empty():
		errors.append("No starter village created")
	elif vm.get_leader_name(vm.villages.keys()[0]) == "":
		warnings.append("Starter village has no elected leader yet")

	var social_mgr = root.get_node_or_null("SocialManager")
	if social_mgr == null:
		errors.append("SocialManager autoload missing")
	elif social_mgr.config.is_empty():
		errors.append("SocialManager config not loaded")

	var civ_mgr = root.get_node_or_null("CivilizationManager")
	if civ_mgr == null:
		errors.append("CivilizationManager autoload missing")
	elif civ_mgr.config.get("religions", []).is_empty():
		errors.append("CivilizationManager config not loaded")

	var society_mgr = root.get_node_or_null("SocietyManager")
	if society_mgr == null:
		errors.append("SocietyManager autoload missing")
	elif society_mgr.get_society_types().is_empty():
		errors.append("SocietyManager config not loaded")

	var era_mgr = root.get_node_or_null("EraManager")
	if era_mgr == null:
		errors.append("EraManager autoload missing")
	elif era_mgr.get_eras().is_empty():
		errors.append("EraManager config not loaded")

	var starter_village = vm.get_village(vm.villages.keys()[0])
	if starter_village and starter_village.religion_id == "":
		warnings.append("Starter village has no religion assigned")
	if starter_village and starter_village.society_type == "":
		warnings.append("Starter village has no society type assigned")

	var gtm = main.get_node("GodToolManager")
	if gtm.tools.is_empty():
		errors.append("GodToolManager has no tools")
	elif gtm.tools.size() < 17:
		warnings.append("Expected at least 17 god tools, got %d" % gtm.tools.size())

	var camera: Camera2D = main.get_node("GameCamera")
	if not camera.is_current():
		warnings.append("GameCamera is not the current camera")
	if camera.zoom.x <= 0:
		errors.append("GameCamera zoom invalid")

	var save_mgr = root.get_node_or_null("SaveManager")
	if save_mgr == null:
		errors.append("SaveManager autoload missing")
	elif save_mgr.main_node == null:
		errors.append("SaveManager.main_node not set")

	var hud = main.get_node("HUD")
	if not hud.has_method("apply_responsive_layout"):
		errors.append("HUD missing apply_responsive_layout")
	elif not hud.has_method("get_layout_mode"):
		errors.append("HUD missing get_layout_mode")
	else:
		hud.apply_responsive_layout()
		var mode_name: String = ScreenLayout.mode_name(hud.get_layout_mode())
		if mode_name == "unknown":
			warnings.append("HUD layout mode unresolved at default viewport size")

		var tabs: VBoxContainer = hud.get_node("LeftDock/Margin/HBox/CategoryTabs")
		if tabs.get_child_count() != 4:
			errors.append("Expected 4 category tabs, got %d" % tabs.get_child_count())

		var power_grid: HBoxContainer = hud.get_node("LeftDock/Margin/HBox/PowerScroll/PowerGrid")
		if power_grid.get_child_count() < 4:
			errors.append("Power grid missing tool buttons (got %d)" % power_grid.get_child_count())

	for i in 16:
		var tex: Texture2D = ToolIcons.get_tool_icon(i)
		if tex == null or tex.get_width() <= 0:
			errors.append("ToolIcons.get_tool_icon(%d) invalid" % i)

	var chronicle_mgr = root.get_node_or_null("ChronicleManager")
	if chronicle_mgr and chronicle_mgr.get_recent(1).is_empty():
		warnings.append("Chronicle empty after startup (starter log may have failed)")

	var time_mgr = root.get_node_or_null("TimeManager")
	if time_mgr == null or time_mgr.get_time_label() == "":
		errors.append("TimeManager returned empty time label")

	_print_and_quit(errors, warnings)

func _print_and_quit(errors: Array, warnings: Array) -> void:
	if warnings.size() > 0:
		print("STARTUP_CHECK: WARNINGS")
		for w in warnings:
			print("  WARN: ", w)
	if errors.is_empty():
		print("STARTUP_CHECK: PASS")
		quit(0)
	else:
		print("STARTUP_CHECK: FAIL")
		for e in errors:
			print("  ERROR: ", e)
		quit(1)
