extends PanelContainer

var inspect_label: RichTextLabel
var manage_btn: Button
var world_manager: Node2D
var spawn_manager: Node2D
var village_manager: Node
var editor_panel: PanelContainer
var village_management_panel: PanelContainer
var _last_entity_id: int = -1
var _last_tile: Vector2i = Vector2i(-1, -1)
var _last_hq_village_id: int = -1

func _ready() -> void:
	visible = false
	inspect_label = $MarginContainer/VBox/InspectText
	var edit_btn: Button = $MarginContainer/VBox/EditBtn
	manage_btn = $MarginContainer/VBox/ManageBtn
	if edit_btn:
		edit_btn.pressed.connect(_on_edit_pressed)
	if manage_btn:
		manage_btn.pressed.connect(_on_manage_pressed)
	EventBus.inspect_tile.connect(_on_inspect_tile)
	EventBus.inspect_entity.connect(_on_inspect_entity)
	EventBus.entity_died.connect(_on_entity_died)

func setup(wm: Node2D, sm: Node2D, vm: Node = null, editor: PanelContainer = null, village_mgmt: PanelContainer = null) -> void:
	world_manager = wm
	spawn_manager = sm
	village_manager = vm
	editor_panel = editor
	village_management_panel = village_mgmt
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
	_last_tile = Vector2i(world_x, world_y)
	_last_entity_id = -1
	_last_hq_village_id = -1
	if manage_btn:
		manage_btn.visible = false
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
	_last_hq_village_id = -1
	if entity.is_building() and spawn_manager and spawn_manager.is_village_hq_building(entity.building_type) and entity.village_id >= 0:
		_last_hq_village_id = entity.village_id
		text += "\n\nClick Manage Village to set society and skills."
	if entity.is_human():
		if entity.dynasty_id >= 0:
			var dynasty_mgr := get_node_or_null("/root/DynastyManager")
			if dynasty_mgr:
				var dynasty_name: String = dynasty_mgr.get_dynasty_name(entity.dynasty_id)
				if dynasty_name != "":
					text += "\nDynasty: %s" % dynasty_name
		if entity.village_id >= 0:
			text += _format_village_civ(entity.village_id)
			text += _format_village_relations(entity.village_id)
	inspect_label.text = text
	_last_entity_id = entity_id
	_last_tile = Vector2i(-1, -1)
	if manage_btn:
		manage_btn.visible = _last_hq_village_id >= 0
	visible = true

func _on_manage_pressed() -> void:
	if _last_hq_village_id < 0:
		return
	if village_management_panel == null:
		village_management_panel = get_tree().root.get_node_or_null("Main/HUD/VillageManagementPanel")
	if village_management_panel and village_management_panel.has_method("open_for_village"):
		village_management_panel.open_for_village(_last_hq_village_id)

func _on_edit_pressed() -> void:
	if editor_panel == null:
		editor_panel = get_tree().root.get_node_or_null("Main/HUD/EditorPanel")
	if editor_panel == null:
		return
	if _last_entity_id >= 0 and editor_panel.has_method("open_for_entity"):
		editor_panel.open_for_entity(_last_entity_id)
	elif _last_tile.x >= 0 and editor_panel.has_method("open_for_tile"):
		editor_panel.open_for_tile(_last_tile.x, _last_tile.y)
	elif editor_panel.has_method("toggle"):
		editor_panel.toggle()

func _on_entity_died(entity_id: int) -> void:
	if entity_id == _last_entity_id:
		hide_panel()

func _format_village_civ(village_id: int) -> String:
	if village_manager == null:
		return ""
	var village = village_manager.get_village(village_id)
	if village == null:
		return ""
	var civ := get_node_or_null("/root/CivilizationManager")
	if civ == null:
		return ""
	var lines: Array = []
	var era := get_node_or_null("/root/EraManager")
	if era and era.has_method("summarize_era"):
		lines.append("Era: %s" % era.summarize_era(village))
	var society := get_node_or_null("/root/SocietyManager")
	if society:
		lines.append("\nSociety: %s" % society.get_type_name(village.society_type))
		var summary: String = society.summarize_priorities(village)
		if summary != "":
			lines.append("Priorities: %s" % summary)
		if society.is_peaceful(village):
			lines.append("Disposition: Peaceful")
		elif society.is_aggressive(village):
			lines.append("Disposition: Aggressive")
	lines.append("Faith: %s (%.0f%%)" % [civ.get_religion_name(village.religion_id), village.faith * 100.0])
	if village.laws.size() > 0:
		var law_names: Array = []
		for law_id in village.laws:
			law_names.append(civ.get_law_name(law_id))
		lines.append("Laws: %s" % ", ".join(law_names))
	if village.skills_unlocked.size() > 0:
		var by_tree: Dictionary = {}
		for skill_id in village.skills_unlocked:
			var def: Dictionary = civ.get_skill_def(skill_id)
			var tree_id: String = def.get("tree", "tech")
			if not by_tree.has(tree_id):
				by_tree[tree_id] = []
			(by_tree[tree_id] as Array).append(civ.get_skill_name(skill_id))
		for tree_id in by_tree:
			lines.append("%s: %s" % [civ.get_tree_name(tree_id), ", ".join(by_tree[tree_id])])
		var crops: Array = []
		for skill_id in village.skills_unlocked:
			var crop: String = str(civ.get_skill_def(skill_id).get("effects", {}).get("unlock_crop", ""))
			if crop != "":
				crops.append(crop.capitalize())
		if crops.size() > 0:
			lines.append("Crop knowledge: %s" % ", ".join(crops))
	return "\n".join(lines)

func _format_village_relations(village_id: int) -> String:
	if village_manager == null:
		return ""
	var social := get_node_or_null("/root/SocialManager")
	if social == null:
		return ""
	var civ := get_node_or_null("/root/CivilizationManager")
	var lines: Array = []
	for other_id in village_manager.villages:
		if other_id == village_id:
			continue
		var other = village_manager.get_village(other_id)
		if other == null:
			continue
		var relation: float = social.get_relation(village_id, other_id)
		var stance: String = "neutral"
		if civ:
			stance = civ.get_diplomacy_stance(relation)
		lines.append("  vs %s: %.2f (%s)" % [other.name, relation, stance])
	if lines.is_empty():
		return ""
	return "\nRelations:\n" + "\n".join(lines)

func hide_panel() -> void:
	visible = false
	_last_hq_village_id = -1
	if manage_btn:
		manage_btn.visible = false
