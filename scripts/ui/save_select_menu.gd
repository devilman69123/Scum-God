extends Control

const MenuUI := preload("res://scripts/ui/menu_ui.gd")

var _name_edit: LineEdit
var _seed_edit: LineEdit
var _map_option: OptionButton
var _save_list: VBoxContainer
var _status_label: Label

func _ready() -> void:
	_build_ui()
	_refresh_save_list()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = WorldboxTheme.VOID
	add_child(bg)

	var vbox := MenuUI.make_panel(self, "Start Game")
	vbox.get_parent().get_parent().custom_minimum_size = Vector2(520, 620)

	MenuUI.add_label(vbox, "New Game")
	MenuUI.add_label(vbox, "Empty worlds start barren — use god tools to spawn life.")
	_name_edit = MenuUI.add_line_edit_row(vbox, "Name", "New World")
	_seed_edit = MenuUI.add_line_edit_row(vbox, "Seed", "")
	_map_option = _add_map_option_row(vbox, "Map")

	MenuUI.add_button(vbox, "Begin New Game", _on_begin_new_game)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	MenuUI.add_label(vbox, "Saved Games")
	_save_list = MenuUI.add_scroll_list(vbox, 200.0)
	_status_label = MenuUI.add_label(vbox, "")
	MenuUI.add_back_button(vbox, "res://scenes/main_menu.tscn")

func _add_map_option_row(parent: VBoxContainer, label: String) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(90, 0)
	lbl.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
	row.add_child(lbl)
	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WorldboxTheme.style_button(option)
	option.add_item("Procedural World", 0)
	for map_meta in MapLibrary.list_maps():
		option.add_item(str(map_meta.get("name", map_meta.get("id", "Map"))), option.item_count)
		option.set_item_metadata(option.item_count - 1, str(map_meta.get("id", "")))
	row.add_child(option)
	return option

func _refresh_save_list() -> void:
	for child in _save_list.get_children():
		child.queue_free()

	var saves := SaveManager.list_saves()
	if saves.is_empty():
		MenuUI.add_label(_save_list, "No saved games yet.")
		return

	for save_meta in saves:
		var row := HBoxContainer.new()
		_save_list.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var title := Label.new()
		title.text = str(save_meta.get("name", save_meta.get("id", "Save")))
		title.add_theme_color_override("font_color", WorldboxTheme.TEXT_GOLD)
		info.add_child(title)

		var detail := Label.new()
		var ts := int(save_meta.get("timestamp", 0))
		var when := "Unknown time"
		if ts > 0:
			when = Time.get_datetime_string_from_unix_time(ts, true)
		detail.text = "%s • v%s" % [when, save_meta.get("version", "?")]
		detail.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
		info.add_child(detail)

		var load_btn := Button.new()
		load_btn.text = "Load"
		load_btn.custom_minimum_size = Vector2(72, 36)
		WorldboxTheme.style_button(load_btn)
		var slot_id := str(save_meta.get("id", ""))
		load_btn.pressed.connect(_on_load_save.bind(slot_id))
		row.add_child(load_btn)

		var delete_btn := Button.new()
		delete_btn.text = "Delete"
		delete_btn.custom_minimum_size = Vector2(72, 36)
		WorldboxTheme.style_button(delete_btn)
		delete_btn.pressed.connect(_on_delete_save.bind(slot_id))
		row.add_child(delete_btn)

func _on_begin_new_game() -> void:
	var display_name := _name_edit.text.strip_edges()
	if display_name == "":
		_set_status("Enter a world name.")
		return

	var map_id := ""
	if _map_option.selected > 0:
		map_id = str(_map_option.get_item_metadata(_map_option.selected))

	var seed := -1
	var seed_text := _seed_edit.text.strip_edges()
	if seed_text != "":
		if not seed_text.is_valid_int():
			_set_status("Seed must be a whole number.")
			return
		seed = int(seed_text)

	var slot := GameSession.create_new_slot_id()
	GameSession.begin_new_game(slot, display_name, map_id, seed)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_load_save(slot_id: String) -> void:
	GameSession.begin_load_game(slot_id)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_delete_save(slot_id: String) -> void:
	if SaveManager.delete_save(slot_id):
		_set_status("Deleted save.")
		_refresh_save_list()
	else:
		_set_status("Could not delete save.")

func _set_status(text: String) -> void:
	if _status_label:
		_status_label.text = text
