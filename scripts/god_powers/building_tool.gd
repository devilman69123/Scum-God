class_name BuildingTool
extends GodTool

var building_id: String = "hut"
var spawn_manager: Node2D = null
var village_manager: Node = null

func _init(bid: String = "hut") -> void:
	building_id = bid
	name = "Build " + bid.capitalize()

func set_managers(sm: Node2D, vm: Node) -> void:
	spawn_manager = sm
	village_manager = vm

func apply(world_manager: Node2D, world_x: int, world_y: int, radius: float, strength: float) -> void:
	if spawn_manager == null:
		return
	var pos := Vector2(world_x, world_y)
	var village_id := -1
	if village_manager and village_manager.villages.size() > 0:
		village_id = village_manager.get_nearest_village_id(pos, 48.0)
	var building: SimEntity = spawn_manager.spawn_building(building_id, pos, village_id)
	if building and village_manager and village_id >= 0:
		village_manager.add_building(village_id, building.id)
