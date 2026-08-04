class_name MenuUI
extends RefCounted

static func build_screen_root(script: Script) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.set_script(script)
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = WorldboxTheme.VOID
	root.add_child(bg)
	return root

static func make_panel(parent: Control, title: String) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 520)
	WorldboxTheme._style_wood_panel(panel)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title_label := Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", WorldboxTheme.TEXT_GOLD)
	title_label.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title_label)

	return vbox

static func add_button(parent: VBoxContainer, text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 44)
	WorldboxTheme.style_button(btn)
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn

static func add_label(parent: VBoxContainer, text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
	parent.add_child(lbl)
	return lbl

static func add_back_button(parent: VBoxContainer, scene_path: String) -> Button:
	return add_button(parent, "← Back", func(): get_tree_safe(parent).change_scene_to_file(scene_path))

static func get_tree_safe(node: Node) -> SceneTree:
	return node.get_tree()

static func add_scroll_list(parent: VBoxContainer, min_height: float = 220.0) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, min_height)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	return list

static func add_line_edit_row(parent: VBoxContainer, label: String, default_text: String = "") -> LineEdit:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(90, 0)
	lbl.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
	row.add_child(lbl)
	var edit := LineEdit.new()
	edit.text = default_text
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(edit)
	return edit

static func add_slider_row(parent: VBoxContainer, label: String, value: float, on_change: Callable) -> HSlider:
	var row := VBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = "%s (%.0f%%)" % [label, value * 100.0]
	lbl.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	WorldboxTheme.style_slider(slider)
	slider.value_changed.connect(func(v: float):
		lbl.text = "%s (%.0f%%)" % [label, v * 100.0]
		on_change.call(v)
	)
	row.add_child(slider)
	return slider

static func add_check_row(parent: VBoxContainer, label: String, pressed: bool, on_change: Callable) -> CheckBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var cb := CheckBox.new()
	cb.text = label
	cb.button_pressed = pressed
	cb.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
	cb.toggled.connect(on_change)
	row.add_child(cb)
	return cb
