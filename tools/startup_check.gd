extends SceneTree

func _initialize() -> void:
	var errors: Array = []
	var warnings: Array = []

	# Verify data files parse
	for path in ["res://data/biomes.json", "res://data/spawn_tables.json", "res://data/buildings.json", "res://data/names.json"]:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			errors.append("Missing data file: " + path)
			continue
		var json := JSON.new()
		if json.parse(file.get_as_text()) != OK:
			errors.append("Invalid JSON: " + path)

	# Load main scene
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

	root.add_child(main)
	# Allow _ready cascade + chunk renderer init
	for i in 4:
		await process_frame

	# Node path checks
	var node_paths := [
		"WorldManager", "SpawnManager", "GodToolManager", "VillageManager",
		"GameCamera", "HUD",
		"HUD/LeftDock/Margin/HBox/CategoryTabs",
		"HUD/LeftDock/Margin/HBox/PowerScroll/PowerGrid",
		"HUD/TopInfo/Margin/HBox/ToolLabel",
		"HUD/TimeDock/Margin/HBox/PauseBtn",
		"HUD/InspectPanel/MarginContainer/VBox/InspectText",
		"HUD/RadialMenu", "HUD/ChroniclePanel", "HUD/VoidBackground",
	]
	for p in node_paths:
		if main.get_node_or_null(p) == null:
			errors.append("Missing node: " + p)

	var wm = main.get_node("WorldManager")
	if wm.get_child_count() < 64:
		errors.append("Expected 64 chunk renderers, got %d" % wm.get_child_count())

	var sm = main.get_node("SpawnManager")
	var humans: int = sm.get_human_count()
	if humans < 1:
		errors.append("No humans spawned (starter content did not run)")
	elif humans < 5:
		warnings.append("Only %d humans spawned (expected 5)" % humans)

	var entities: Dictionary = sm.get_entities()
	if entities.is_empty():
		errors.append("No entities in world at all")

	var gtm = main.get_node("GodToolManager")
	if gtm.tools.is_empty():
		errors.append("GodToolManager has no tools")

	var camera: Camera2D = main.get_node("GameCamera")
	if not camera.is_current():
		warnings.append("GameCamera is not the current camera")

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
