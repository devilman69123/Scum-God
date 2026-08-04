extends PanelContainer

enum TargetKind { NONE, ENTITY, TILE, VILLAGE }

var world_manager: Node2D
var spawn_manager: Node2D
var village_manager: Node

var _target_kind: TargetKind = TargetKind.NONE
var _entity_id: int = -1
var _tile_pos: Vector2i = Vector2i(-1, -1)
var _village_id: int = -1
var _active_tab: int = 0

var _tab_bar: HBoxContainer
var _scroll: ScrollContainer
var _content: VBoxContainer
var _status_label: Label
var _religion_group: ButtonGroup

const TABS := ["Entity", "Village", "Tile", "World", "Rules", "Scenario"]

func _ready() -> void:
	visible = false
	_build_shell()
	EventBus.inspect_tile.connect(_on_inspect_tile)
	EventBus.inspect_entity.connect(_on_inspect_entity)
	EventBus.game_loaded.connect(_on_game_loaded)

func setup(wm: Node2D, sm: Node2D, vm: Node = null) -> void:
	world_manager = wm
	spawn_manager = sm
	village_manager = vm

func toggle() -> void:
	visible = not visible
	if visible:
		_refresh()

func open_for_entity(entity_id: int) -> void:
	_entity_id = entity_id
	_target_kind = TargetKind.ENTITY
	_active_tab = 0
	visible = true
	_refresh()

func open_for_tile(world_x: int, world_y: int) -> void:
	_tile_pos = Vector2i(world_x, world_y)
	_target_kind = TargetKind.TILE
	_active_tab = 2
	visible = true
	_refresh()

func open_for_village(village_id: int) -> void:
	_village_id = village_id
	_target_kind = TargetKind.VILLAGE
	_active_tab = 1
	visible = true
	_refresh()

func _build_shell() -> void:
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var title_row := HBoxContainer.new()
	root.add_child(title_row)
	var title := Label.new()
	title.text = "⚙ World Editor"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.pressed.connect(func(): visible = false)
	title_row.add_child(close_btn)

	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 4)
	root.add_child(_tab_bar)
	for i in TABS.size():
		var tab_btn := Button.new()
		tab_btn.text = TABS[i]
		tab_btn.toggle_mode = true
		tab_btn.button_pressed = i == 0
		tab_btn.pressed.connect(_on_tab_pressed.bind(i))
		_tab_bar.add_child(tab_btn)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status_label)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(260, 280)
	root.add_child(_scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 4)
	_scroll.add_child(_content)

func _on_tab_pressed(index: int) -> void:
	_active_tab = index
	for i in _tab_bar.get_child_count():
		var btn: Button = _tab_bar.get_child(i)
		btn.button_pressed = i == index
	_refresh()

func _on_inspect_tile(world_x: int, world_y: int) -> void:
	_tile_pos = Vector2i(world_x, world_y)
	_target_kind = TargetKind.TILE
	if visible:
		_refresh()

func _on_inspect_entity(entity_id: int) -> void:
	_entity_id = entity_id
	_target_kind = TargetKind.ENTITY
	if visible:
		_refresh()

func _on_game_loaded(_slot: String) -> void:
	_entity_id = -1
	_village_id = -1
	_tile_pos = Vector2i(-1, -1)
	_target_kind = TargetKind.NONE
	if visible:
		_refresh()

func set_status(text: String) -> void:
	if _status_label:
		_status_label.text = text

func _clear_content() -> void:
	for child in _content.get_children():
		child.queue_free()

func _refresh() -> void:
	_clear_content()
	_update_status()
	match _active_tab:
		0: _build_entity_tab()
		1: _build_village_tab()
		2: _build_tile_tab()
		3: _build_world_tab()
		4: _build_rules_tab()
		5: _build_scenario_tab()

func _update_status() -> void:
	match _target_kind:
		TargetKind.ENTITY:
			_status_label.text = "Editing entity #%d" % _entity_id if _entity_id >= 0 else "Select an entity (RMB)"
		TargetKind.TILE:
			_status_label.text = "Editing tile (%d, %d)" % [_tile_pos.x, _tile_pos.y] if _tile_pos.x >= 0 else "Select a tile (RMB)"
		TargetKind.VILLAGE:
			var village = EditorAPI.get_village(_village_id) if _village_id >= 0 else null
			_status_label.text = "Editing village: %s" % village.name if village else "Pick a village below"
		_:
			_status_label.text = "Inspect something, then edit here."

func _build_entity_tab() -> void:
	_add_section("Selection")
	var pick_row := HBoxContainer.new()
	_content.add_child(pick_row)
	var id_spin := SpinBox.new()
	id_spin.min_value = 0
	id_spin.max_value = 99999
	id_spin.value = maxi(0, _entity_id)
	pick_row.add_child(id_spin)
	var pick_btn := Button.new()
	pick_btn.text = "Load"
	pick_btn.pressed.connect(func():
		_entity_id = int(id_spin.value)
		_target_kind = TargetKind.ENTITY
		_refresh()
	)
	pick_row.add_child(pick_btn)

	var entity: SimEntity = EditorAPI.get_entity(_entity_id) if _entity_id >= 0 else null
	if entity == null:
		_add_label("No entity loaded.")
		_add_spawn_buttons()
		return

	_add_section(entity.display_name if entity.display_name != "" else SimEntity.EntityType.keys()[entity.entity_type])
	_add_field_row("Name", entity.display_name, func(v): EditorAPI.set_entity_field(_entity_id, "display_name", v))
	_add_field_row("Health", entity.health, func(v): EditorAPI.set_entity_field(_entity_id, "health", v), 0, entity.max_health)
	_add_field_row("Max Health", entity.max_health, func(v): EditorAPI.set_entity_field(_entity_id, "max_health", v), 1, 500)
	_add_field_row("Hunger", entity.hunger, func(v): EditorAPI.set_entity_field(_entity_id, "hunger", v), 0, 1, 0.01)
	_add_field_row("Thirst", entity.thirst, func(v): EditorAPI.set_entity_field(_entity_id, "thirst", v), 0, 1, 0.01)
	_add_field_row("Warmth", entity.warmth, func(v): EditorAPI.set_entity_field(_entity_id, "warmth", v), 0, 1, 0.01)
	_add_field_row("Speed", entity.speed, func(v): EditorAPI.set_entity_field(_entity_id, "speed", v), 0, 200)
	_add_field_row("Pos X", entity.position.x, func(v): EditorAPI.set_entity_field(_entity_id, "pos_x", v), 0, GameConfig.WORLD_WIDTH)
	_add_field_row("Pos Y", entity.position.y, func(v): EditorAPI.set_entity_field(_entity_id, "pos_y", v), 0, GameConfig.WORLD_HEIGHT)
	_add_field_row("Village ID", entity.village_id, func(v): EditorAPI.set_entity_field(_entity_id, "village_id", v), -1, 999)
	_add_field_row("Dynasty ID", entity.dynasty_id, func(v): EditorAPI.set_entity_field(_entity_id, "dynasty_id", v), -1, 999)
	_add_text_field_row("Job", entity.job, func(v): EditorAPI.set_entity_field(_entity_id, "job", v))
	if entity.is_building():
		_add_text_field_row("Building Type", entity.building_type, func(v): EditorAPI.set_entity_field(_entity_id, "building_type", v))
		_add_checkbox_row("Completed", entity.completed, func(v): EditorAPI.set_entity_field(_entity_id, "completed", v))

	_add_section("Actions")
	var action_row := HBoxContainer.new()
	_content.add_child(action_row)
	var kill_btn := Button.new()
	kill_btn.text = "Kill"
	kill_btn.pressed.connect(func(): EditorAPI.kill_entity(_entity_id); _refresh())
	action_row.add_child(kill_btn)
	var del_btn := Button.new()
	del_btn.text = "Delete"
	del_btn.pressed.connect(func(): EditorAPI.delete_entity(_entity_id); _entity_id = -1; _refresh())
	action_row.add_child(del_btn)
	var heal_btn := Button.new()
	heal_btn.text = "Full Heal"
	heal_btn.pressed.connect(func():
		EditorAPI.set_entity_field(_entity_id, "health", entity.max_health)
		EditorAPI.set_entity_field(_entity_id, "hunger", 0)
		EditorAPI.set_entity_field(_entity_id, "thirst", 0)
		EditorAPI.set_entity_field(_entity_id, "warmth", 1)
		_refresh()
	)
	action_row.add_child(heal_btn)

func _add_spawn_buttons() -> void:
	_add_section("Spawn at map center")
	var row := HBoxContainer.new()
	_content.add_child(row)
	for type_name in ["HUMAN", "DEER", "BOAR", "SHEEP", "COW", "HORSE", "DOG", "WHEAT_SEED", "CORN_SEED", "CARROT_SEED", "FOOD", "TREE"]:
		var btn := Button.new()
		btn.text = type_name
		btn.pressed.connect(_spawn_entity_type.bind(type_name))
		row.add_child(btn)

func _spawn_entity_type(type_name: String) -> void:
	var pos := Vector2(GameConfig.WORLD_WIDTH / 2, GameConfig.WORLD_HEIGHT / 2)
	_entity_id = EditorAPI.spawn_entity_at(type_name, pos)
	_target_kind = TargetKind.ENTITY
	_refresh()

func _build_village_tab() -> void:
	_add_section("Village picker")
	var vm := village_manager
	if vm == null:
		_add_label("Village manager unavailable.")
		return
	for vid in vm.villages:
		var village: VillageManager.Village = vm.get_village(vid)
		if village == null:
			continue
		var btn := Button.new()
		btn.text = "%d: %s" % [vid, village.name]
		btn.pressed.connect(_select_village.bind(vid))
		_content.add_child(btn)

	var village: VillageManager.Village = EditorAPI.get_village(_village_id)
	if village == null:
		_add_label("Select a village above.")
		var create_btn := Button.new()
		create_btn.text = "Create village at center"
		create_btn.pressed.connect(func():
			_village_id = EditorAPI.create_village_at(Vector2(GameConfig.WORLD_WIDTH / 2, GameConfig.WORLD_HEIGHT / 2), "New Village")
			_target_kind = TargetKind.VILLAGE
			_refresh()
		)
		_content.add_child(create_btn)
		return

	_add_section(village.name)
	_add_text_field_row("Name", village.name, func(v): EditorAPI.set_village_field(_village_id, "name", v))
	_add_field_row("Food", int(village.stockpile.get("food", 0)), func(v): EditorAPI.set_village_field(_village_id, "food", v), 0, 9999)
	_add_field_row("Wood", int(village.stockpile.get("wood", 0)), func(v): EditorAPI.set_village_field(_village_id, "wood", v), 0, 9999)
	_add_field_row("Faith", village.faith, func(v): EditorAPI.set_village_field(_village_id, "faith", v), 0, 1, 0.01)
	_add_field_row("Tech Pts", village.tech_points, func(v): EditorAPI.set_village_field(_village_id, "tech_points", v), 0, 9999)
	_add_field_row("Era XP", village.era_xp, func(v): EditorAPI.set_village_era_xp(_village_id, int(v)), 0, 9999)
	_add_field_row("Territory", village.territory_radius, func(v): EditorAPI.set_village_field(_village_id, "territory_radius", v), 8, 120)
	_add_text_field_row("Mood", village.mood, func(v): EditorAPI.set_village_field(_village_id, "mood", v))
	_add_field_row("Leader ID", village.leader_id, func(v): EditorAPI.set_village_field(_village_id, "leader_id", v), -1, 9999)

	var era := get_node_or_null("/root/EraManager")
	if era:
		_add_section("Era")
		var era_pick := OptionButton.new()
		for i in era.get_eras().size():
			var entry: Dictionary = era.get_eras()[i]
			var era_id: String = entry.get("id", "")
			era_pick.add_item(entry.get("name", era_id), i)
			era_pick.set_item_metadata(i, era_id)
			if era_id == village.era_id:
				era_pick.select(i)
		era_pick.item_selected.connect(func(idx: int):
			EditorAPI.set_village_era(_village_id, str(era_pick.get_item_metadata(idx)))
			_refresh()
		)
		_content.add_child(era_pick)
		_add_label(era.summarize_era(village))

	var auto_row := HBoxContainer.new()
	_content.add_child(auto_row)
	var auto_cb := CheckBox.new()
	auto_cb.text = "Automatic (spends tech points)"
	auto_cb.set_block_signals(true)
	auto_cb.button_pressed = village.automatic
	auto_cb.disabled = GameConfig.world_automatic
	auto_cb.set_block_signals(false)
	auto_cb.toggled.connect(func(on: bool): EditorAPI.set_village_automatic(_village_id, on))
	auto_row.add_child(auto_cb)
	if GameConfig.world_automatic:
		_add_label("World automatic is enabled for all villages.")

	var society := get_node_or_null("/root/SocietyManager")
	if society:
		_add_section("Society")
		var type_row := HBoxContainer.new()
		_content.add_child(type_row)
		var type_label := Label.new()
		type_label.text = "Archetype"
		type_row.add_child(type_label)
		var type_pick := OptionButton.new()
		var selected_idx := 0
		for i in society.get_society_types().size():
			var entry: Dictionary = society.get_society_types()[i]
			var type_id: String = entry.get("id", "")
			type_pick.add_item(entry.get("name", type_id), i)
			type_pick.set_item_metadata(i, type_id)
			if type_id == village.society_type:
				selected_idx = i
		type_pick.select(selected_idx)
		type_pick.item_selected.connect(func(idx: int):
			EditorAPI.set_village_society_type(_village_id, str(type_pick.get_item_metadata(idx)))
			_refresh()
		)
		type_row.add_child(type_pick)
		var type_def: Dictionary = society.get_type_def(village.society_type)
		if type_def.has("description"):
			_add_label(str(type_def.get("description", "")))
		_add_section("Priorities")
		for key in society.get_priority_keys():
			var pri_val: float = society.get_priority(village, key)
			_add_field_row(
				key.capitalize(),
				pri_val,
				func(v, k = key): EditorAPI.set_village_priority(_village_id, k, v),
				0.0, 1.0, 0.05
			)

	var civ := get_node_or_null("/root/CivilizationManager")
	if civ:
		_add_section("Religion")
		_religion_group = ButtonGroup.new()
		for entry in civ.config.get("religions", []):
			var rid: String = entry.get("id", "")
			var rbtn := CheckBox.new()
			rbtn.text = entry.get("name", rid)
			rbtn.button_group = _religion_group
			rbtn.set_block_signals(true)
			rbtn.button_pressed = village.religion_id == rid
			rbtn.set_block_signals(false)
			rbtn.toggled.connect(_on_religion_toggled.bind(rid))
			_content.add_child(rbtn)

		_add_section("Laws")
		for entry in civ.config.get("laws", []):
			var lid: String = entry.get("id", "")
			var lbtn := CheckBox.new()
			lbtn.text = entry.get("name", lid)
			lbtn.set_block_signals(true)
			lbtn.button_pressed = village.has_law(lid)
			lbtn.set_block_signals(false)
			lbtn.toggled.connect(_on_law_toggled.bind(lid))
			_content.add_child(lbtn)

		_add_section("Skill Trees")
		for tree_entry in civ.get_trees():
			var tree_id: String = tree_entry.get("id", "")
			_add_label("%s — %s" % [tree_entry.get("name", tree_id), tree_entry.get("description", "")])
			for skill_entry in civ.get_skills_by_tree(tree_id):
				var sid: String = skill_entry.get("id", "")
				var row := HBoxContainer.new()
				_content.add_child(row)
				var info := Label.new()
				var prereqs: Array = skill_entry.get("prerequisites", [])
				var prereq_text := ""
				if not prereqs.is_empty():
					prereq_text = " (needs %s)" % ", ".join(prereqs)
				info.text = "%s [%d]%s" % [skill_entry.get("name", sid), int(skill_entry.get("cost", 0)), prereq_text]
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				row.add_child(info)
				var unlocked := CheckBox.new()
				unlocked.text = "Has"
				unlocked.set_block_signals(true)
				unlocked.button_pressed = village.has_skill(sid)
				unlocked.set_block_signals(false)
				unlocked.toggled.connect(_on_skill_toggled.bind(sid))
				row.add_child(unlocked)
				var researchable := CheckBox.new()
				researchable.text = "Can unlock"
				researchable.set_block_signals(true)
				researchable.button_pressed = village.skills_researchable.is_empty() or sid in village.skills_researchable
				researchable.set_block_signals(false)
				researchable.toggled.connect(_on_skill_researchable_toggled.bind(sid))
				row.add_child(researchable)

	_add_section("Relations")
	var social := get_node_or_null("/root/SocialManager")
	if social:
		for other_id in vm.villages:
			if other_id == _village_id:
				continue
			var other: VillageManager.Village = vm.get_village(other_id)
			if other == null:
				continue
			var rel: float = social.get_relation(_village_id, other_id)
			_add_field_row("vs %s" % other.name, rel, _on_relation_changed.bind(other_id), -1, 1, 0.05)

	_add_section("Disasters")
	for disaster_id in ["drought", "plague", "wildfire", "blight"]:
		var dbtn := Button.new()
		dbtn.text = "Trigger %s" % disaster_id.capitalize()
		dbtn.pressed.connect(_trigger_disaster.bind(disaster_id))
		_content.add_child(dbtn)

func _build_tile_tab() -> void:
	if world_manager == null:
		_add_label("World unavailable.")
		return
	if _tile_pos.x < 0:
		_add_label("Right-click a tile to edit it.")
		return
	var tile: WorldTile = world_manager.get_world_data().get_tile(_tile_pos.x, _tile_pos.y)
	if tile == null:
		_add_label("Invalid tile.")
		return
	_add_section("Tile (%d, %d)" % [_tile_pos.x, _tile_pos.y])
	_add_field_row("Elevation", tile.elevation, func(v): EditorAPI.set_tile_field(_tile_pos.x, _tile_pos.y, "elevation", v), 0, 1, 0.01)
	_add_field_row("Moisture", tile.moisture, func(v): EditorAPI.set_tile_field(_tile_pos.x, _tile_pos.y, "moisture", v), 0, 1, 0.01)
	_add_field_row("Temperature", tile.temperature, func(v): EditorAPI.set_tile_field(_tile_pos.x, _tile_pos.y, "temperature", v), 0, 1, 0.01)
	_add_field_row("Fertility", tile.fertility, func(v): EditorAPI.set_tile_field(_tile_pos.x, _tile_pos.y, "fertility", v), 0, 1, 0.01)
	_add_section("Biome")
	var registry: BiomeRegistry = world_manager.get_biome_registry()
	for biome_id in registry.biomes:
		var btn := Button.new()
		btn.text = registry.get_name(biome_id)
		btn.pressed.connect(_set_biome.bind(biome_id))
		_content.add_child(btn)

func _build_world_tab() -> void:
	_add_section("Time")
	_add_field_row("Year", TimeManager.year, func(v): _apply_time(int(v), TimeManager.season, int(TimeManager.day) % GameConfig.DAYS_PER_SEASON), 1, 9999)
	_add_field_row("Season", TimeManager.season, func(v): _apply_time(TimeManager.year, int(v), int(TimeManager.day) % GameConfig.DAYS_PER_SEASON), 0, 3)
	_add_field_row("Day in season", int(TimeManager.day) % GameConfig.DAYS_PER_SEASON + 1, func(v): _apply_time(TimeManager.year, TimeManager.season, int(v) - 1), 1, GameConfig.DAYS_PER_SEASON)
	if spawn_manager:
		_add_field_row("Sim tick", spawn_manager.sim_tick_count, func(v): EditorAPI.set_sim_tick(int(v)), 0, 9999999)
	if world_manager:
		_add_label("World seed: %d" % world_manager.get_world_seed())
	_add_section("Chronicle")
	var chronicle_edit := LineEdit.new()
	chronicle_edit.placeholder_text = "Custom chronicle entry..."
	_content.add_child(chronicle_edit)
	var log_btn := Button.new()
	log_btn.text = "Log entry"
	log_btn.pressed.connect(func():
		if chronicle_edit.text.strip_edges() != "":
			EditorAPI.log_chronicle(chronicle_edit.text.strip_edges())
			chronicle_edit.text = ""
	)
	_content.add_child(log_btn)

func _apply_time(year: int, season: int, day_in_season: int) -> void:
	EditorAPI.set_time_state(year, season, day_in_season)

func _build_rules_tab() -> void:
	_add_section("Data files (mods override built-in)")
	var file_pick := OptionButton.new()
	for filename in ModLoader.DATA_FILES:
		file_pick.add_item(filename)
	_content.add_child(file_pick)

	var json_edit := TextEdit.new()
	json_edit.custom_minimum_size = Vector2(240, 160)
	json_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_content.add_child(json_edit)

	var load_btn := Button.new()
	load_btn.text = "Load into editor"
	load_btn.pressed.connect(func():
		var fname: String = ModLoader.DATA_FILES[file_pick.selected]
		var data: Dictionary = ModLoader.load_json(fname)
		json_edit.text = JSON.stringify(data, "\t")
	)
	_content.add_child(load_btn)

	var row := HBoxContainer.new()
	_content.add_child(row)
	var save_mod_btn := Button.new()
	save_mod_btn.text = "Save mod"
	save_mod_btn.pressed.connect(_save_mod_pressed.bind(json_edit, file_pick))
	row.add_child(save_mod_btn)
	var reload_btn := Button.new()
	reload_btn.text = "Reload all"
	reload_btn.pressed.connect(_reload_mods_pressed)
	row.add_child(reload_btn)

	var overrides: Array = ModLoader.list_mod_overrides()
	if not overrides.is_empty():
		_add_label("Active overrides: " + ", ".join(overrides))

func _build_scenario_tab() -> void:
	_add_section("Save / load scenarios")
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Scenario name"
	_content.add_child(name_edit)
	var save_btn := Button.new()
	save_btn.text = "Save scenario"
	save_btn.pressed.connect(_save_scenario_pressed.bind(name_edit))
	_content.add_child(save_btn)

	_add_label("Saved scenarios:")
	for scenario_name in EditorAPI.list_scenarios():
		var row := HBoxContainer.new()
		_content.add_child(row)
		var lbl := Label.new()
		lbl.text = scenario_name
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var load_btn := Button.new()
		load_btn.text = "Load"
		load_btn.pressed.connect(_load_scenario_pressed.bind(scenario_name))
		row.add_child(load_btn)

	_add_section("Share code")
	var share_out := LineEdit.new()
	share_out.placeholder_text = "Generated code appears here"
	_content.add_child(share_out)
	var gen_btn := Button.new()
	gen_btn.text = "Generate share code"
	gen_btn.pressed.connect(func():
		var code: String = EditorAPI.encode_share_code()
		if code == "":
			set_status("Share code too large or export failed")
		else:
			share_out.text = code
			set_status("Share code generated")
	)
	_content.add_child(gen_btn)
	var share_in := TextEdit.new()
	share_in.custom_minimum_size = Vector2(240, 80)
	share_in.placeholder_text = "Paste share code here"
	_content.add_child(share_in)
	var import_btn := Button.new()
	import_btn.text = "Import share code"
	import_btn.pressed.connect(_import_share_code_pressed.bind(share_in))
	_content.add_child(import_btn)

func _add_section(title: String) -> void:
	var lbl := Label.new()
	lbl.text = "[ %s ]" % title
	_content.add_child(lbl)

func _add_label(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(lbl)

func _add_field_row(label: String, value: Variant, apply: Callable, min_v: float = -9999, max_v: float = 9999, step: float = 1.0) -> void:
	var row := HBoxContainer.new()
	_content.add_child(row)
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size.x = 90
	row.add_child(lbl)
	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.set_value_no_signal(float(value))
	spin.value_changed.connect(func(v: float): apply.call(v))
	row.add_child(spin)

func _add_text_field_row(label: String, value: String, apply: Callable) -> void:
	var row := HBoxContainer.new()
	_content.add_child(row)
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size.x = 90
	row.add_child(lbl)
	var edit := LineEdit.new()
	edit.text = value
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_submitted.connect(func(t: String): apply.call(t))
	edit.focus_exited.connect(func(): apply.call(edit.text))
	row.add_child(edit)

func _add_checkbox_row(label: String, value: bool, apply: Callable) -> void:
	var cb := CheckBox.new()
	cb.text = label
	cb.set_block_signals(true)
	cb.button_pressed = value
	cb.set_block_signals(false)
	cb.toggled.connect(func(on: bool): apply.call(on))
	_content.add_child(cb)

func _select_village(vid: int) -> void:
	_village_id = vid
	_target_kind = TargetKind.VILLAGE
	_refresh()

func _on_religion_toggled(rid: String, on: bool) -> void:
	if on:
		EditorAPI.set_village_field(_village_id, "religion_id", rid)

func _on_law_toggled(lid: String, on: bool) -> void:
	EditorAPI.set_village_law(_village_id, lid, on)

func _on_skill_toggled(sid: String, on: bool) -> void:
	EditorAPI.set_village_skill(_village_id, sid, on)

func _on_skill_researchable_toggled(sid: String, on: bool) -> void:
	EditorAPI.set_village_skill_researchable(_village_id, sid, on)

func _on_tech_toggled(tid: String, on: bool) -> void:
	EditorAPI.set_village_skill(_village_id, tid, on)

func _on_relation_changed(other_id: int, value: float) -> void:
	EditorAPI.set_relation(_village_id, other_id, value)

func _trigger_disaster(disaster_id: String) -> void:
	if EditorAPI.trigger_disaster(disaster_id, _village_id):
		set_status("Triggered %s on village %d" % [disaster_id, _village_id])
	else:
		set_status("Failed to trigger %s" % disaster_id)

func _set_biome(biome_id: String) -> void:
	EditorAPI.set_tile_field(_tile_pos.x, _tile_pos.y, "biome_id", biome_id)
	_refresh()

func _save_mod_pressed(json_edit: TextEdit, file_pick: OptionButton) -> void:
	var fname: String = ModLoader.DATA_FILES[file_pick.selected]
	var json := JSON.new()
	if json.parse(json_edit.text) != OK or not json.data is Dictionary:
		set_status("Invalid JSON — mod not saved")
		return
	if ModLoader.save_mod_json(fname, json.data):
		ModLoader.reload_game_data()
		set_status("Mod saved: %s" % fname)
	else:
		set_status("Failed to save mod")

func _reload_mods_pressed() -> void:
	ModLoader.reload_game_data()
	set_status("Game data reloaded")

func _save_scenario_pressed(name_edit: LineEdit) -> void:
	var n := name_edit.text.strip_edges()
	if n == "":
		set_status("Enter a scenario name")
		return
	if EditorAPI.save_scenario(n):
		ChronicleManager.log_custom("Scenario saved: %s" % n)
		set_status("Scenario saved: %s" % n)
		_refresh()
	else:
		set_status("Failed to save scenario")

func _load_scenario_pressed(scenario_name: String) -> void:
	if EditorAPI.load_scenario(scenario_name):
		set_status("Loaded scenario: %s" % scenario_name)
	else:
		set_status("Failed to load: %s" % scenario_name)

func _import_share_code_pressed(share_in: TextEdit) -> void:
	if EditorAPI.decode_share_code(share_in.text):
		share_in.text = ""
		set_status("Share code imported")
	else:
		set_status("Invalid share code")
