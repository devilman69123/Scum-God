class_name BuildingTool
extends GodTool

var building_id: String = "hut"
var spawn_manager: Node2D = null
var village_manager: Node = null

func _init(bid: String = "hut") -> void:
	building_id = bid
	var display_name := bid.replace("_", " ")
	name = "Build " + display_name.capitalize()

func set_managers(sm: Node2D, vm: Node) -> void:
	spawn_manager = sm
	village_manager = vm

func apply(world_manager: Node2D, world_x: int, world_y: int, radius: float, strength: float) -> void:
	if spawn_manager == null:
		return
	var pos := Vector2(world_x, world_y)
	var village_id := -1
	var village: VillageManager.Village = null
	if village_manager and village_manager.villages.size() > 0:
		village_id = village_manager.get_nearest_village_id(pos, 48.0)
		if village_id >= 0:
			village = village_manager.get_village(village_id)

	var civ := spawn_manager.get_node_or_null("/root/CivilizationManager")
	if civ and village and civ.has_method("can_build") and not civ.can_build(village, building_id):
		EventBus.tool_feedback.emit("Locked: research %s" % civ.get_building_unlock_skill(building_id))
		return

	if spawn_manager.has_method("can_place_building_type"):
		if not spawn_manager.can_place_building_type(building_id, pos):
			EventBus.tool_feedback.emit("Cannot place %s here" % building_id.replace("_", " "))
			return

	var building: SimEntity = spawn_manager.spawn_building(building_id, pos, village_id)
	if building and village_manager and village_id >= 0:
		village_manager.add_building(village_id, building.id)
