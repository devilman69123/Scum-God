class_name SpawnTool
extends GodTool

var spawn_type: String = "HUMAN"
var spawn_manager: Node2D = null

func _init(type_name: String = "HUMAN") -> void:
	spawn_type = type_name
	name = "Spawn " + type_name.capitalize()

func set_spawn_manager(sm: Node2D) -> void:
	spawn_manager = sm

func apply(world_manager: Node2D, world_x: int, world_y: int, radius: float, strength: float) -> void:
	if spawn_manager == null:
		return
	var count := maxi(1, int(strength * 3))
	for i in count:
		var offset := Vector2(randf_range(-radius, radius), randf_range(-radius, radius))
		var pos := Vector2(world_x, world_y) + offset
		if spawn_manager.is_position_walkable(int(pos.x), int(pos.y)):
			spawn_manager.spawn_entity(spawn_type, pos)
