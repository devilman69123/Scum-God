extends PanelContainer

var village_manager: Node
var _village_id: int = -1
var _active_tab: int = 0

var _title_label: Label
var _tab_bar: HBoxContainer
var _scroll: ScrollContainer
var _content: VBoxContainer
var _summary_label: Label

const TABS := ["Era", "Society", "Politics", "Buildings", "Skills"]

func _on_era_advanced(village_id: int, _era_id: String) -> void:
	if visible and village_id == _village_id:
		_refresh()

func _is_village_automatic(village: VillageManager.Village) -> bool:
	if village_manager and village_manager.has_method("is_village_automatic"):
		return village_manager.is_village_automatic(village)
	return GameConfig.world_automatic or village.automatic

func _ready() -> void:
	visible = false
	_build_shell()
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.village_hq_clicked.connect(_on_village_hq_clicked)
		bus.skill_unlocked.connect(_on_skill_changed)
		bus.tech_unlocked.connect(_on_skill_changed)
		bus.village_automatic_changed.connect(_on_autonomy_changed)
		bus.world_automatic_changed.connect(_on_world_automatic_changed)
		bus.era_advanced.connect(_on_era_advanced)
		bus.game_loaded.connect(_on_game_loaded)

func setup(vm: Node) -> void:
	village_manager = vm

func open_for_village(village_id: int) -> void:
	_village_id = village_id
	visible = true
	_refresh()

func close_panel() -> void:
	visible = false
	_village_id = -1

func _on_village_hq_clicked(village_id: int) -> void:
	open_for_village(village_id)

func _on_game_loaded(_slot: String) -> void:
	close_panel()

func _on_skill_changed(village_id: int, _skill_id: String) -> void:
	if visible and village_id == _village_id:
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
	_title_label = Label.new()
	_title_label.text = "🏛 Village"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title_label)
	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.pressed.connect(close_panel)
	WorldboxTheme.style_button(close_btn)
	title_row.add_child(close_btn)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_summary_label)

	_tab_bar = HBoxContainer.new()
	root.add_child(_tab_bar)
	for i in TABS.size():
		var tab_btn := Button.new()
		tab_btn.text = TABS[i]
		tab_btn.pressed.connect(_on_tab_pressed.bind(i))
		WorldboxTheme.style_button(tab_btn)
		_tab_bar.add_child(tab_btn)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(220, 280)
	root.add_child(_scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 4)
	_scroll.add_child(_content)

func _on_tab_pressed(index: int) -> void:
	_active_tab = index
	_refresh()

func _refresh() -> void:
	_clear_content()
	_update_tab_styles()
	var village: VillageManager.Village = _get_village()
	if village == null:
		_title_label.text = "🏛 Village"
		_summary_label.text = "Village not found."
		return

	_title_label.text = "🏛 %s" % village.name
	var mode_text := "Automatic" if _is_village_automatic(village) else "Manual"
	if GameConfig.world_automatic:
		mode_text = "Automatic (world)"
	_summary_label.text = "Food %d · Wood %d · Tech %d · %s" % [
		int(village.stockpile.get("food", 0)),
		int(village.stockpile.get("wood", 0)),
		village.tech_points,
		mode_text,
	]
	var era := get_node_or_null("/root/EraManager")
	if era:
		_summary_label.text += "\n%s" % era.summarize_era(village)

	match _active_tab:
		0:
			_build_era_tab(village)
		1:
			_build_autonomy_tab(village)
			_build_society_tab(village)
		2:
			_build_politics_tab(village)
		3:
			_build_buildings_tab(village)
		4:
			_build_skills_tab(village)

func _get_village() -> VillageManager.Village:
	if village_manager == null or _village_id < 0:
		return null
	return village_manager.get_village(_village_id)

func _clear_content() -> void:
	for child in _content.get_children():
		child.queue_free()

func _update_tab_styles() -> void:
	for i in _tab_bar.get_child_count():
		var btn: Button = _tab_bar.get_child(i)
		WorldboxTheme.style_button(btn)
		if i == _active_tab:
			btn.add_theme_color_override("font_color", WorldboxTheme.TEXT_GOLD)

func _on_autonomy_changed(village_id: int, _enabled: bool) -> void:
	if visible and village_id == _village_id:
		_refresh()

func _on_world_automatic_changed(_enabled: bool) -> void:
	if visible:
		_refresh()

func _build_era_tab(village: VillageManager.Village) -> void:
	var era := get_node_or_null("/root/EraManager")
	if era == null:
		_add_label("Era system unavailable.")
		return
	var def: Dictionary = era.get_era_def(village.era_id)
	_add_section("Current Era")
	_add_label("%s" % era.get_era_name(village.era_id))
	if def.has("description"):
		_add_label(str(def.get("description", "")))

	_add_section("Set Era")
	var era_row := HBoxContainer.new()
	_content.add_child(era_row)
	var era_label := Label.new()
	era_label.text = "Era"
	era_row.add_child(era_label)
	var era_pick := OptionButton.new()
	era_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var selected_era_idx := 0
	for i in era.get_eras().size():
		var entry: Dictionary = era.get_eras()[i]
		var era_id: String = entry.get("id", "")
		era_pick.add_item(entry.get("name", era_id), i)
		era_pick.set_item_metadata(i, era_id)
		if era_id == village.era_id:
			selected_era_idx = i
	era_pick.select(selected_era_idx)
	era_pick.item_selected.connect(func(idx: int):
		EditorAPI.set_village_era(_village_id, str(era_pick.get_item_metadata(idx)))
		_refresh()
	)
	era_row.add_child(era_pick)
	_add_spin_row("Era XP", village.era_xp, 0, 999, func(v: int):
		EditorAPI.set_village_era_xp(_village_id, v)
		_refresh()
	)
	_add_label("Each village has its own era. Changing era here affects only this settlement.")

	var next: Dictionary = era.get_next_era(village)
	if next.is_empty():
		_add_label("This village has reached the final era.")
	else:
		var progress: float = era.get_era_progress(village)
		_add_label("Progress to %s: %.0f%%" % [next.get("name", "next era"), progress * 100.0])
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.value = progress
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content.add_child(bar)
		_add_label("Unlocks at next era:")
		for skill_id in next.get("unlock_skills", []):
			var civ := get_node_or_null("/root/CivilizationManager")
			var skill_name: String = str(skill_id)
			if civ:
				skill_name = civ.get_skill_name(str(skill_id))
			_add_label("  • %s" % skill_name)
	_add_section("Era Timeline")
	for entry in era.get_eras():
		var era_id: String = entry.get("id", "")
		var level: int = int(entry.get("level", 0))
		var current_level: int = era.get_village_era_level(village)
		var marker := "✓" if level <= current_level else "○"
		_add_label("%s %s" % [marker, entry.get("name", era_id)])

func _build_autonomy_tab(village: VillageManager.Village) -> void:
	_add_section("Autonomy")
	var auto_row := HBoxContainer.new()
	_content.add_child(auto_row)
	var auto_cb := CheckBox.new()
	auto_cb.text = "Automatic village"
	auto_cb.set_block_signals(true)
	auto_cb.button_pressed = village.automatic
	auto_cb.disabled = GameConfig.world_automatic
	auto_cb.set_block_signals(false)
	auto_cb.toggled.connect(func(on: bool):
		EditorAPI.set_village_automatic(_village_id, on)
		_refresh()
	)
	auto_row.add_child(auto_cb)
	if GameConfig.world_automatic:
		_add_label("World automatic mode is on — all villages run themselves.")
	elif village.automatic:
		_add_label("This village spends tech points and researches skills on its own, guided by society priorities.")
	else:
		_add_label("Manual mode — you choose which skills to research in the Skills tab.")

func _build_society_tab(village: VillageManager.Village) -> void:
	var society := get_node_or_null("/root/SocietyManager")
	if society == null:
		_add_label("Society system unavailable.")
		return

	_add_section("Archetype")
	var type_row := HBoxContainer.new()
	_content.add_child(type_row)
	var type_label := Label.new()
	type_label.text = "Society"
	type_row.add_child(type_label)
	var type_pick := OptionButton.new()
	type_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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

	var disposition := "Balanced"
	if society.is_peaceful(village):
		disposition = "Peaceful"
	elif society.is_aggressive(village):
		disposition = "Aggressive"
	_add_label("Disposition: %s" % disposition)

	_add_section("Priorities")
	for key in society.get_priority_keys():
		var pri_val: float = society.get_priority(village, key)
		_add_slider_row(
			key.capitalize(),
			pri_val,
			func(v, k = key): EditorAPI.set_village_priority(_village_id, k, v)
		)

func _build_politics_tab(village: VillageManager.Village) -> void:
	var civ := get_node_or_null("/root/CivilizationManager")
	var social := get_node_or_null("/root/SocialManager")
	if civ == null:
		_add_label("Civilization system unavailable.")
		return

	_add_section("Border Policy")
	_add_label("Current: %s" % civ.get_border_policy_label(village))
	_add_label(
		"Closed borders turn away foreign villagers unless they are raiding or at war, reducing unintended tension."
	)

	var border_laws: Array = ["open_borders", "closed_borders"]
	for law_id in border_laws:
		var law_def: Dictionary = {}
		for entry in civ.config.get("laws", []):
			if entry.get("id", "") == law_id:
				law_def = entry
				break
		var row := HBoxContainer.new()
		_content.add_child(row)
		var cb := CheckBox.new()
		cb.text = law_def.get("name", law_id)
		cb.set_block_signals(true)
		cb.button_pressed = village.has_law(law_id)
		cb.set_block_signals(false)
		cb.toggled.connect(func(on: bool):
			EditorAPI.set_village_law(_village_id, law_id, on)
			_refresh()
		)
		row.add_child(cb)
		if law_def.has("description"):
			var detail := Label.new()
			detail.text = str(law_def.get("description", ""))
			detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detail.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
			_content.add_child(detail)

	_add_section("Labor Policy")
	_add_label("Enslave border intruders and raid prisoners to perform basic village labor.")
	var slavery_def: Dictionary = {}
	for entry in civ.config.get("laws", []):
		if entry.get("id", "") == "slavery":
			slavery_def = entry
			break
	var slavery_row := HBoxContainer.new()
	_content.add_child(slavery_row)
	var slavery_cb := CheckBox.new()
	slavery_cb.text = slavery_def.get("name", "Slavery")
	slavery_cb.set_block_signals(true)
	slavery_cb.button_pressed = village.has_law("slavery")
	slavery_cb.set_block_signals(false)
	slavery_cb.toggled.connect(func(on: bool):
		EditorAPI.set_village_law(_village_id, "slavery", on)
		_refresh()
	)
	slavery_row.add_child(slavery_cb)
	if slavery_def.has("description"):
		var slavery_detail := Label.new()
		slavery_detail.text = str(slavery_def.get("description", ""))
		slavery_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slavery_detail.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
		_content.add_child(slavery_detail)
	if village.has_law("slavery"):
		var slave_count := 0
		if village_manager and village_manager.spawn_manager:
			for id in village_manager.spawn_manager.get_entities():
				var member: SimEntity = village_manager.spawn_manager.get_entities()[id]
				if member.is_human() and member.alive and member.village_id == village.id and member.is_slave:
					slave_count += 1
		_add_label("Active slaves: %d" % slave_count)

	_add_section("Other Laws")
	for entry in civ.config.get("laws", []):
		var law_id: String = entry.get("id", "")
		if law_id in border_laws or law_id == "slavery":
			continue
		var row := HBoxContainer.new()
		_content.add_child(row)
		var cb := CheckBox.new()
		cb.text = entry.get("name", law_id)
		cb.set_block_signals(true)
		cb.button_pressed = village.has_law(law_id)
		cb.set_block_signals(false)
		cb.toggled.connect(func(on: bool):
			EditorAPI.set_village_law(_village_id, law_id, on)
			_refresh()
		)
		row.add_child(cb)

	if social and village_manager and village_manager.villages.size() > 1:
		_add_section("Foreign Relations")
		for other_id in village_manager.villages:
			if other_id == village.id:
				continue
			var other: VillageManager.Village = village_manager.get_village(other_id)
			if other == null:
				continue
			var relation: float = social.get_relation(village.id, other_id)
			var stance: String = civ.get_diplomacy_stance(relation)
			var access := "may enter" if civ.can_enter_territory(village.id, other, social) else "blocked"
			var reverse := "may enter" if civ.can_enter_territory(other_id, village, social) else "blocked"
			_add_label(
				"%s: %s (%.2f) — they %s us, we %s them" % [
					other.name, stance, relation, reverse, access
				]
			)

func _build_buildings_tab(village: VillageManager.Village) -> void:
	var civ := get_node_or_null("/root/CivilizationManager")
	if civ == null:
		_add_label("Civilization system unavailable.")
		return

	_add_section("Available Construction")
	_add_label("Research building abilities in the Skills tab to unlock new structures.")

	for entry in civ.get_placeable_buildings():
		var building_id: String = str(entry.get("id", ""))
		var building_name: String = str(entry.get("name", building_id))
		var unlocked: bool = civ.can_build(village, building_id)
		var row := HBoxContainer.new()
		_content.add_child(row)

		var status := Label.new()
		status.text = "✓" if unlocked else "🔒"
		status.custom_minimum_size = Vector2(24, 0)
		row.add_child(status)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var title := Label.new()
		title.text = building_name
		title.add_theme_color_override("font_color", WorldboxTheme.TEXT_GOLD if unlocked else WorldboxTheme.TEXT_CREAM)
		info.add_child(title)

		if not unlocked and bool(entry.get("requires_unlock", false)):
			var skill_id: String = str(entry.get("unlock_skill", ""))
			var detail := Label.new()
			detail.text = "Requires: %s" % civ.get_skill_name(skill_id)
			detail.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
			info.add_child(detail)
		elif unlocked:
			var detail := Label.new()
			detail.text = "Ready to build"
			detail.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
			info.add_child(detail)

func _build_skills_tab(village: VillageManager.Village) -> void:
	var civ := get_node_or_null("/root/CivilizationManager")
	if civ == null:
		_add_label("Civilization system unavailable.")
		return

	_add_label("Tech points: %d" % village.tech_points)
	_add_label("Unlocked: %d skills" % village.skills_unlocked.size())
	var village_auto := _is_village_automatic(village)
	if village_auto:
		_add_label("Skills are researched automatically based on society priorities.")

	for tree_entry in civ.get_trees():
		var tree_id: String = tree_entry.get("id", "")
		_add_section(tree_entry.get("name", tree_id))
		_add_label(tree_entry.get("description", ""))
		for skill_entry in civ.get_skills_by_tree(tree_id):
			_build_skill_row(village, civ, skill_entry, village_auto)

func _build_skill_row(village: VillageManager.Village, civ: Node, skill_entry: Dictionary, village_auto: bool = false) -> void:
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

	if village.has_skill(sid):
		var done := Label.new()
		done.text = "✓"
		done.add_theme_color_override("font_color", WorldboxTheme.TEXT_GOLD)
		row.add_child(done)
		return

	var era := get_node_or_null("/root/EraManager")
	if village_auto:
		var pending := Label.new()
		if village.has_skill(sid):
			pass
		elif era and not era.skill_available_in_era(skill_entry, village):
			pending.text = "Era"
		elif civ.can_research(village, sid):
			pending.text = "Queued"
		elif not civ.prerequisites_met(village, sid):
			pending.text = "Locked"
		else:
			pending.text = "—"
		row.add_child(pending)
		return

	var research_btn := Button.new()
	if era and not era.skill_available_in_era(skill_entry, village):
		research_btn.text = "Need era"
		research_btn.disabled = true
	elif civ.can_research(village, sid):
		research_btn.text = "Research"
		research_btn.pressed.connect(_on_research_pressed.bind(sid))
	elif not civ.prerequisites_met(village, sid):
		research_btn.text = "Locked"
		research_btn.disabled = true
	elif village.tech_points < int(skill_entry.get("cost", 0)):
		research_btn.text = "Need pts"
		research_btn.disabled = true
	else:
		research_btn.text = "Unavailable"
		research_btn.disabled = true
	WorldboxTheme.style_button(research_btn)
	row.add_child(research_btn)

func _on_research_pressed(skill_id: String) -> void:
	var village: VillageManager.Village = _get_village()
	var civ := get_node_or_null("/root/CivilizationManager")
	if village == null or civ == null:
		return
	if civ.unlock_skill(village, skill_id, true):
		_refresh()

func _add_section(title: String) -> void:
	var lbl := Label.new()
	lbl.text = "[ %s ]" % title
	lbl.add_theme_color_override("font_color", WorldboxTheme.TEXT_GOLD)
	_content.add_child(lbl)

func _add_label(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(lbl)

func _add_spin_row(label: String, value: int, min_value: int, max_value: int, apply: Callable) -> void:
	var row := HBoxContainer.new()
	_content.add_child(row)
	var lbl := Label.new()
	lbl.text = label
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	var spin := SpinBox.new()
	spin.min_value = min_value
	spin.max_value = max_value
	spin.step = 1
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.set_value_no_signal(value)
	spin.value_changed.connect(func(v: float):
		apply.call(int(v))
	)
	row.add_child(spin)

func _add_slider_row(label: String, value: float, apply: Callable) -> void:
	var row := VBoxContainer.new()
	_content.add_child(row)
	var header := HBoxContainer.new()
	row.add_child(header)
	var lbl := Label.new()
	lbl.text = "%s (%.0f%%)" % [label, value * 100.0]
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.set_value_no_signal(value)
	slider.value_changed.connect(func(v: float):
		apply.call(v)
		lbl.text = "%s (%.0f%%)" % [label, v * 100.0]
	)
	WorldboxTheme.style_slider(slider)
	row.add_child(slider)
