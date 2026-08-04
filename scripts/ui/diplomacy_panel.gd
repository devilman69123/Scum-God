extends PanelContainer

var diplomacy_text: RichTextLabel
var village_manager: Node

func _ready() -> void:
	visible = false
	diplomacy_text = $Margin/VBox/DiplomacyText
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.relation_changed.connect(_on_world_changed)
		bus.trade_completed.connect(func(_a, _b): _refresh_if_visible())
		bus.tech_unlocked.connect(func(_v, _t): _refresh_if_visible())

func setup(vm: Node) -> void:
	village_manager = vm

func toggle() -> void:
	visible = not visible
	if visible:
		refresh()

func refresh() -> void:
	if village_manager == null:
		diplomacy_text.text = "No villages yet."
		return
	var civ := get_node_or_null("/root/CivilizationManager")
	var social := get_node_or_null("/root/SocialManager")
	var society := get_node_or_null("/root/SocietyManager")
	if civ == null or social == null:
		diplomacy_text.text = "Diplomacy systems unavailable."
		return
	var lines: Array = []
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null:
			continue
		var leader: String = village_manager.get_leader_name(vid)
		var religion: String = civ.get_religion_name(village.religion_id)
		lines.append("[b]%s[/b]" % village.name)
		lines.append("  Leader: %s" % (leader if leader != "" else "—"))
		if society:
			var society_name: String = society.get_type_name(village.society_type)
			var disposition := ""
			if society.is_peaceful(village):
				disposition = " (peaceful)"
			elif society.is_aggressive(village):
				disposition = " (aggressive)"
			lines.append("  Society: %s%s" % [society_name, disposition])
			var pri_summary: String = society.summarize_priorities(village)
			if pri_summary != "":
				lines.append("  Priorities: %s" % pri_summary)
		lines.append("  Faith: %s (%.0f%%)" % [religion, village.faith * 100.0])
		var auto_label := "Automatic"
		if GameConfig.world_automatic:
			auto_label = "Automatic (world)"
		elif not village.automatic:
			auto_label = "Manual"
		lines.append("  Mode: %s" % auto_label)
		var era := get_node_or_null("/root/EraManager")
		if era:
			lines.append("  Era: %s" % era.summarize_era(village))
		lines.append("  Skills: %d pts, %d unlocked" % [village.tech_points, village.skills_unlocked.size()])
		if village.skills_unlocked.size() > 0:
			var by_tree: Dictionary = {}
			for skill_id in village.skills_unlocked:
				var def: Dictionary = civ.get_skill_def(skill_id)
				var tree_id: String = def.get("tree", "tech")
				if not by_tree.has(tree_id):
					by_tree[tree_id] = []
				(by_tree[tree_id] as Array).append(civ.get_skill_name(skill_id))
			for tree_id in by_tree:
				lines.append("    %s: %s" % [civ.get_tree_name(tree_id), ", ".join(by_tree[tree_id])])
		if village.laws.size() > 0:
			var law_names: Array = []
			for law_id in village.laws:
				law_names.append(civ.get_law_name(law_id))
			lines.append("  Laws: %s" % ", ".join(law_names))
		lines.append("  Borders: %s" % civ.get_border_policy_label(village))
		if civ.allows_slavery(village):
			lines.append("  Labor: Slavery enabled")
		lines.append("")
	if village_manager.villages.size() > 1:
		lines.append("[b]Relations[/b]")
		var ids: Array = village_manager.villages.keys()
		for i in ids.size():
			for j in range(i + 1, ids.size()):
				var a_id: int = ids[i]
				var b_id: int = ids[j]
				var a: VillageManager.Village = village_manager.get_village(a_id)
				var b: VillageManager.Village = village_manager.get_village(b_id)
				if a == null or b == null:
					continue
				var relation: float = social.get_relation(a_id, b_id)
				var stance: String = civ.get_diplomacy_stance(relation)
				lines.append("  %s ↔ %s: %.2f (%s)" % [a.name, b.name, relation, stance])
	diplomacy_text.text = "\n".join(lines)

func _on_world_changed(_a: int, _b: int, _value: float) -> void:
	_refresh_if_visible()

func _refresh_if_visible() -> void:
	if visible:
		refresh()
