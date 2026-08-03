extends PanelContainer

var inspect_label: RichTextLabel
var world_manager: Node2D
var spawn_manager: Node2D

func _ready() -> void:
	visible = false
	inspect_label = $MarginContainer/VBox/InspectText
	EventBus.inspect_tile.connect(_on_inspect_tile)
	EventBus.inspect_entity.connect(_on_inspect_entity)

func setup(wm: Node2D, sm: Node2D) -> void:
	world_manager = wm
	spawn_manager = sm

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
	inspect_label.text = entity.summarize()
	visible = true

func hide_panel() -> void:
	visible = false
