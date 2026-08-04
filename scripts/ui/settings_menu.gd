extends Control

const MenuUI := preload("res://scripts/ui/menu_ui.gd")

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = WorldboxTheme.VOID
	add_child(bg)

	var vbox := MenuUI.make_panel(self, "Settings")
	vbox.get_parent().get_parent().custom_minimum_size = Vector2(480, 620)

	MenuUI.add_slider_row(vbox, "Master Volume", SettingsManager.master_volume, SettingsManager.set_master_volume)
	MenuUI.add_check_row(vbox, "Sound Effects", SettingsManager.sfx_enabled, SettingsManager.set_sfx_enabled)
	MenuUI.add_check_row(vbox, "Show Need Bars", SettingsManager.draw_need_bars, SettingsManager.set_draw_need_bars)
	MenuUI.add_check_row(vbox, "Automatic Mode Default", SettingsManager.world_automatic_default, SettingsManager.set_world_automatic_default)
	_add_sim_speed_row(vbox)
	MenuUI.add_back_button(vbox, "res://scenes/main_menu.tscn")

func _add_sim_speed_row(parent: VBoxContainer) -> void:
	var row := VBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = "Default Sim Speed"
	lbl.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
	row.add_child(lbl)

	var option := OptionButton.new()
	option.add_item("Paused", 0)
	option.add_item("1×", 1)
	option.add_item("3×", 2)
	option.add_item("10×", 3)
	option.selected = SettingsManager.default_sim_speed_index
	WorldboxTheme.style_button(option)
	option.item_selected.connect(func(index: int) -> void:
		SettingsManager.set_default_sim_speed_index(index)
	)
	row.add_child(option)
