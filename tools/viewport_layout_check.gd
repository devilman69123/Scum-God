extends SceneTree

const VIEWPORTS := [
	{"name": "folded_cover", "size": Vector2i(400, 1080), "expected": "folded"},
	{"name": "narrow_phone", "size": Vector2i(390, 844), "expected": "folded"},
	{"name": "unfolded_portrait", "size": Vector2i(884, 2176), "expected": "portrait"},
	{"name": "phone_landscape", "size": Vector2i(844, 390), "expected": "landscape"},
	{"name": "tablet", "size": Vector2i(1000, 900), "expected": "tablet"},
	{"name": "desktop_wide", "size": Vector2i(1920, 1080), "expected": "wide"},
]

func _initialize() -> void:
	var errors: Array = []

	for vp_def in VIEWPORTS:
		var mode := ScreenLayout.get_mode(Vector2(vp_def["size"]))
		var actual := ScreenLayout.mode_name(mode)
		if actual != vp_def["expected"]:
			errors.append(
				"%s: expected layout '%s', got '%s'" % [vp_def["name"], vp_def["expected"], actual]
			)

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		errors.append("Failed to load main.tscn")
		_print_and_quit(errors)
		return

	var main := scene.instantiate()
	root.add_child(main)
	for _i in 4:
		await process_frame

	var hud = main.get_node("HUD")
	if hud == null or not hud.has_method("apply_responsive_layout"):
		errors.append("HUD missing apply_responsive_layout")
		_print_and_quit(errors)
		return

	for vp_def in VIEWPORTS:
		var vp_size: Vector2i = vp_def["size"]
		if root is Window:
			(root as Window).size = vp_size
		for _i in 3:
			await process_frame

		hud.apply_responsive_layout()
		var top_info: Control = hud.get_node("TopInfo")
		var time_dock: Control = hud.get_node("TimeDock")
		var left_dock: Control = hud.get_node("LeftDock")
		if top_info.size.y <= 0:
			errors.append("%s: top info panel invalid size" % vp_def["name"])
		if time_dock.size.y <= 0:
			errors.append("%s: time dock invalid size" % vp_def["name"])
		if left_dock.size.x <= 0 or left_dock.size.y <= 0:
			errors.append("%s: left dock invalid size" % vp_def["name"])

	_print_and_quit(errors)

func _print_and_quit(errors: Array) -> void:
	if errors.is_empty():
		print("VIEWPORT_LAYOUT_CHECK: PASS (%d viewports)" % VIEWPORTS.size())
		quit(0)
	else:
		print("VIEWPORT_LAYOUT_CHECK: FAIL")
		for e in errors:
			print("  ERROR: ", e)
		quit(1)
