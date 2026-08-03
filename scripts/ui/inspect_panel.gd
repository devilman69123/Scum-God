extends PanelContainer

var inspect_label: RichTextLabel
var world_manager: Node2D
var spawn_manager: Node2D
var village_manager: Node

func _ready() -> void:
	visible = false
	inspect_label = $MarginContainer/VBox/InspectText
	EventBus.inspect_tile.connect(_on_inspect_tile)
	EventBus.inspect_entity.connect(_on_inspect_entity)

func setup(wm: Node2D, sm: Node2D, vm: Node = null) -> void:
	world_manager = wm
	spawn_manager = sm
	village_manager = vm
	if village_manager == null and sm and sm.get("village_manager"):
		village_manager = sm.village_manager

func _on_inspect_tile(world_x: int, world_y: int) -> void:
	if world_manager == null:
		return
	var tile: WorldTile = world_manager.get_world_data().get_tile(world_x, world_y)
	if tile == null:
		hide_panel()
		return
	var registry: BiomeRegistry = world_manager.get_biome_registry()
	var text := "Tile (%d, %d)\n" % [world_x, world_y]
	text += "Biome: %s\n" % registry.get_name(tile.biome_id)
	text += "Elevation: %.2f\n" % tile.elevation
	text += "Moisture: %.2f\n" % tile.moisture
	text += "Temperature: %.2f\n" % tile.temperature
	text += "Fertility: %.2f\n" % tile.fertility
	text += "Walkable: %s" % ("Yes" if world_manager.is_walkable(world_x, world_y) else "No")
	inspect_label.text = text
	visible = true

func _on_inspect_entity(entity_id: int) -> void:
	if spawn_manager == null:
		return
	var entities: Dictionary = spawn_manager.get_entities()
	if not entities.has(entity_id):
		hide_panel()
		return
	var entity: SimEntity = entities[entity_id]
	var text: String = entity.summarize(village_manager)
	if entity.is_human() and entity.village_id >= 0:
		text += _format_village_relations(entity.village_id)
	inspect_label.text = text
	visible = true

func _format_village_relations(village_id: int) -> String:
	if village_manager == null:
		return ""
	var social := get_node_or_null("/root/SocialManager")
	if social == null:
		return ""
	var lines: Array = []
	for other_id in village_manager.villages:
		if other_id == village_id:
			continue
		var other = village_manager.get_village(other_id)
		if other == null:
			continue
		var relation: float = social.get_relation(village_id, other_id)
		lines.append("  vs %s: %.2f" % [other.name, relation])
	if lines.is_empty():
		return ""
	return "\nRelations:\n" + "\n".join(lines)

func hide_panel() -> void:
	visible = false
