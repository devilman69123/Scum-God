extends Node2D

@onready var world_manager: Node2D = $WorldManager
@onready var spawn_manager: Node2D = $SpawnManager
@onready var god_tool_manager: Node2D = $GodToolManager
@onready var village_manager: Node = $VillageManager
@onready var game_camera: Camera2D = $GameCamera
@onready var hud: CanvasLayer = $HUD

func _ready() -> void:
	world_manager.generate_world(randi())
	spawn_manager.setup(world_manager, village_manager)
	god_tool_manager.setup(world_manager, spawn_manager, village_manager, game_camera)
	hud.setup(god_tool_manager, spawn_manager, world_manager)
	SaveManager.set_main(self)

	EventBus.world_generated.connect(_on_world_generated)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_pause_sim(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pause_sim(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		pass  # Player resumes manually
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		pass

func _pause_sim(paused: bool) -> void:
	if spawn_manager:
		spawn_manager.set_paused(paused)
	EventBus.sim_paused.emit(paused)

func _on_world_generated() -> void:
	_seed_starter_content()

func _seed_starter_content() -> void:
	var cx := GameConfig.WORLD_WIDTH / 2
	var cy := GameConfig.WORLD_HEIGHT / 2
	var center := Vector2(cx, cy)

	# Find walkable spawn point near center
	var spawn_pos := _find_walkable_near(center, 30)
	if spawn_pos == Vector2.INF:
		spawn_pos = center

	for i in 5:
		var offset := Vector2(randf_range(-8, 8), randf_range(-8, 8))
		var pos := spawn_pos + offset
		if spawn_manager.is_position_walkable(int(pos.x), int(pos.y)):
			spawn_manager.spawn_entity("HUMAN", pos)

	for i in 3:
		var offset := Vector2(randf_range(-15, 15), randf_range(-15, 15))
		spawn_manager.spawn_entity("ANIMAL", spawn_pos + offset)

	for i in 8:
		var offset := Vector2(randf_range(-12, 12), randf_range(-12, 12))
		spawn_manager.spawn_entity("FOOD", spawn_pos + offset)

	for i in 6:
		var offset := Vector2(randf_range(-20, 20), randf_range(-20, 20))
		var pos := spawn_pos + offset
		if spawn_manager.is_position_walkable(int(pos.x), int(pos.y)):
			spawn_manager.spawn_entity("TREE", pos)

	var village: VillageManager.Village = village_manager.create_village(spawn_pos)
	var hut_pos := _find_walkable_near(spawn_pos + Vector2(5, 3), 10)
	if hut_pos != Vector2.INF:
		var hut: SimEntity = spawn_manager.spawn_building("hut", hut_pos, village.id)
		if hut:
			village_manager.add_building(village.id, hut.id)

	var farm_pos := _find_walkable_near(spawn_pos + Vector2(-5, 5), 10)
	if farm_pos != Vector2.INF:
		var farm: SimEntity = spawn_manager.spawn_building("farm", farm_pos, village.id)
		if farm:
			village_manager.add_building(village.id, farm.id)

	var farmer_count := 0
	var entities: Dictionary = spawn_manager.get_entities()
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.is_human():
			village_manager.add_member(village.id, id)
			if farmer_count < 2 and entity.job == "":
				village_manager.assign_job(village.id, id, "farmer", spawn_manager)
				farmer_count += 1

	ChronicleManager.log_custom("The world awakens. Five souls wander a new land.")

func _find_walkable_near(origin: Vector2, radius: int) -> Vector2:
	for r in range(1, radius + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var pos := origin + Vector2(dx, dy)
				if spawn_manager.is_position_walkable(int(pos.x), int(pos.y)):
					return pos
	return Vector2.INF
