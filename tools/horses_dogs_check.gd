extends SceneTree

func _initialize() -> void:
	var errors: Array = []

	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		_fail(["Failed to load main.tscn"])
		return

	var main := scene.instantiate()
	main.startup_seed = 44044
	root.add_child(main)
	for _i in 6:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var center := Vector2(GameConfig.WORLD_WIDTH / 2, GameConfig.WORLD_HEIGHT / 2)

	var horse: SimEntity = sm.spawn_entity("HORSE", center + Vector2(2, 0))
	if horse == null or not horse.is_horse():
		errors.append("spawn_entity HORSE failed")
	elif horse.entity_type != SimEntity.EntityType.ANIMAL:
		errors.append("Horse should be EntityType.ANIMAL")

	var dog: SimEntity = sm.spawn_entity("DOG", center + Vector2(-2, 0))
	if dog == null or not dog.is_dog():
		errors.append("spawn_entity DOG failed")
	elif dog.subtype != "dog":
		errors.append("Dog subtype should be dog")

	var deer: SimEntity = sm.spawn_entity("DEER", center + Vector2(0, 4))
	if deer == null:
		errors.append("spawn_entity DEER failed")

	var gtm = main.get_node("GodToolManager")
	var has_horse_tool := false
	var has_dog_tool := false
	for tool in gtm.tools:
		if tool is SpawnTool:
			if tool.spawn_type == "HORSE":
				has_horse_tool = true
			if tool.spawn_type == "DOG":
				has_dog_tool = true
	if not has_horse_tool:
		errors.append("God tools missing HORSE")
	if not has_dog_tool:
		errors.append("God tools missing DOG")

	if sm.has_method("_is_huntable_animal"):
		if sm._is_huntable_animal(horse):
			errors.append("Horses should not be huntable")
		if sm._is_huntable_animal(dog):
			errors.append("Dogs should not be huntable")
		if deer and not sm._is_huntable_animal(deer):
			errors.append("Deer should remain huntable")

	var horse_icon: Texture2D = ToolIcons.get_tool_icon(9)
	var dog_icon: Texture2D = ToolIcons.get_tool_icon(10)
	if horse_icon == null or horse_icon.get_width() <= 0:
		errors.append("Horse tool icon missing")
	if dog_icon == null or dog_icon.get_width() <= 0:
		errors.append("Dog tool icon missing")

	main.queue_free()
	_print_and_quit(errors)

func _fail(errors: Array) -> void:
	_print_and_quit(errors)

func _print_and_quit(errors: Array) -> void:
	if errors.is_empty():
		print("HORSES_DOGS_CHECK: PASS")
		quit(0)
	else:
		print("HORSES_DOGS_CHECK: FAIL")
		for e in errors:
			print("  ERROR: ", e)
		quit(1)
