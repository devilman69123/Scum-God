extends Node2D

@onready var world_manager: Node2D = $WorldManager
@onready var spawn_manager: Node2D = $SpawnManager
@onready var god_tool_manager: Node2D = $GodToolManager
@onready var village_manager: Node = $VillageManager
@onready var game_camera: Camera2D = $GameCamera
@onready var hud: CanvasLayer = $HUD

func _ready() -> void:
	world_manager.generate_world(randi())
	spawn_manager.setup(world_manager)
	god_tool_manager.setup(world_manager, spawn_manager, village_manager)
	hud.setup(god_tool_manager, spawn_manager, world_manager)
	SaveManager.set_main(self)

	EventBus.world_generated.connect(_on_world_generated)

func _on_world_generated() -> void:
	_seed_starter_content()

func _seed_starter_content() -> void:
	var cx := GameConfig.WORLD_WIDTH / 2
	var cy := GameConfig.WORLD_HEIGHT / 2

	# Spawn starter humans
	for i in 5:
		var offset := Vector2(randf_range(-10, 10), randf_range(-10, 10))
		spawn_manager.spawn_entity("HUMAN", Vector2(cx, cy) + offset)

	# Spawn some animals
	for i in 3:
		var offset := Vector2(randf_range(-20, 20), randf_range(-20, 20))
		spawn_manager.spawn_entity("ANIMAL", Vector2(cx, cy) + offset)

	# Spawn food
	for i in 8:
		var offset := Vector2(randf_range(-15, 15), randf_range(-15, 15))
		spawn_manager.spawn_entity("FOOD", Vector2(cx, cy) + offset)

	# Spawn trees
	for i in 6:
		var offset := Vector2(randf_range(-25, 25), randf_range(-25, 25))
		spawn_manager.spawn_entity("TREE", Vector2(cx, cy) + offset)

	# Create starter village
	var village: VillageManager.Village = village_manager.create_village(Vector2(cx, cy))
	var hut: SimEntity = spawn_manager.spawn_building("hut", Vector2(cx + 5, cy + 3), village.id)
	if hut:
		village_manager.add_building(village.id, hut.id)
	var farm: SimEntity = spawn_manager.spawn_building("farm", Vector2(cx - 5, cy + 5), village.id)
	if farm:
		village_manager.add_building(village.id, farm.id)

	# Assign jobs
	var entities: Dictionary = spawn_manager.get_entities()
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.is_human():
			village_manager.add_member(village.id, id)
			if entity.job == "":
				village_manager.assign_job(village.id, id, "farmer", spawn_manager)

	ChronicleManager.log_custom("The world awakens. Five souls wander a new land.")
