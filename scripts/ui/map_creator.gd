extends Node2D

@onready var world_manager: Node2D = $WorldManager
@onready var spawn_manager: Node2D = $SpawnManager
@onready var village_manager: Node = $VillageManager
@onready var god_tool_manager: Node2D = $GodToolManager
@onready var game_camera: Camera2D = $GameCamera
@onready var hud: CanvasLayer = $HUD

func _ready() -> void:
	spawn_manager.setup(world_manager, village_manager, game_camera)
	god_tool_manager.setup(world_manager, spawn_manager, village_manager, game_camera)
	hud.setup(god_tool_manager, world_manager)
	world_manager.generate_world(randi())
