class_name WorldboxTheme
extends RefCounted

# WorldBox-inspired palette: dark walnut panels, gold accents, cream text.
const VOID := Color("#0c0a14")
const PANEL_BG := Color(0.16, 0.11, 0.08, 0.94)
const PANEL_BORDER := Color("#4a3525")
const PANEL_INNER := Color("#6b4c35")
const PANEL_HIGHLIGHT := Color(0.22, 0.16, 0.11, 0.96)
const TEXT_CREAM := Color("#f5e6c8")
const TEXT_GOLD := Color("#ffcc44")
const BTN_NORMAL := Color("#3a2818")
const BTN_HOVER := Color("#5a4030")
const BTN_PRESSED := Color("#2a1e14")
const BTN_SELECTED := Color("#6b4c28")
const BTN_SELECTED_BORDER := Color("#e8b830")

static func apply_to_hud(hud: CanvasLayer) -> void:
	_style_wood_panel(hud.get_node("LeftDock"))
	_style_wood_panel(hud.get_node("TopInfo"))
	_style_wood_panel(hud.get_node("TimeDock"))
	_style_wood_panel(hud.get_node("BrushPanel"))
	_style_wood_panel(hud.get_node("ChroniclePanel"))
	_style_wood_panel(hud.get_node("DiplomacyPanel"))
	_style_wood_panel(hud.get_node("EditorPanel"))
	_style_wood_panel(hud.get_node("VillageManagementPanel"))
	_style_wood_panel(hud.get_node("InspectPanel"))

	for path in ["TopInfo/Margin/HBox/PopLabel", "TopInfo/Margin/HBox/TimeLabel", "TopInfo/Margin/HBox/ToolLabel"]:
		if hud.has_node(path):
			var label: Label = hud.get_node(path)
			label.add_theme_color_override("font_color", TEXT_CREAM)
			label.add_theme_font_size_override("font_size", 13)

	if hud.has_node("ChroniclePanel/Margin/VBox/ChronicleTitle"):
		var chronicle_title: Label = hud.get_node("ChroniclePanel/Margin/VBox/ChronicleTitle")
		chronicle_title.add_theme_color_override("font_color", TEXT_GOLD)
	if hud.has_node("ChroniclePanel/Margin/VBox/ChronicleText"):
		var chronicle_text: RichTextLabel = hud.get_node("ChroniclePanel/Margin/VBox/ChronicleText")
		chronicle_text.add_theme_color_override("default_color", TEXT_CREAM)
	if hud.has_node("DiplomacyPanel/Margin/VBox/DiplomacyTitle"):
		var diplomacy_title: Label = hud.get_node("DiplomacyPanel/Margin/VBox/DiplomacyTitle")
		diplomacy_title.add_theme_color_override("font_color", TEXT_GOLD)
	if hud.has_node("DiplomacyPanel/Margin/VBox/DiplomacyText"):
		var diplomacy_text: RichTextLabel = hud.get_node("DiplomacyPanel/Margin/VBox/DiplomacyText")
		diplomacy_text.add_theme_color_override("default_color", TEXT_CREAM)

	if hud.has_node("InspectPanel/MarginContainer/VBox/InspectTitle"):
		var inspect_title: Label = hud.get_node("InspectPanel/MarginContainer/VBox/InspectTitle")
		inspect_title.add_theme_color_override("font_color", TEXT_GOLD)
	if hud.has_node("InspectPanel/MarginContainer/VBox/InspectText"):
		var inspect_text: RichTextLabel = hud.get_node("InspectPanel/MarginContainer/VBox/InspectText")
		inspect_text.add_theme_color_override("default_color", TEXT_CREAM)

static func _style_wood_panel(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = PANEL_BORDER
	style.set_border_width_all(3)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 4
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	# Beveled top-left highlight like WorldBox wooden frames
	style.border_blend = true
	panel.add_theme_stylebox_override("panel", style)

static func make_icon_button_style(selected: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BTN_SELECTED if selected else BTN_NORMAL
	style.border_color = BTN_SELECTED_BORDER if selected else PANEL_INNER
	style.set_border_width_all(3 if selected else 2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	if selected:
		style.shadow_color = Color(0.9, 0.7, 0.2, 0.35)
		style.shadow_size = 3
	return style

static func style_icon_button(btn: TextureButton, selected: bool = false) -> void:
	var normal := make_icon_button_style(selected)
	var hover: StyleBoxFlat = make_icon_button_style(selected)
	hover.bg_color = BTN_HOVER if not selected else BTN_SELECTED.lightened(0.08)
	var pressed: StyleBoxFlat = make_icon_button_style(selected)
	pressed.bg_color = BTN_PRESSED
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", normal)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED

static func style_tab_button(btn: TextureButton, selected: bool = false) -> void:
	style_icon_button(btn, selected)

static func style_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = BTN_NORMAL
	normal.border_color = PANEL_INNER
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 6
	normal.content_margin_right = 6
	normal.content_margin_top = 2
	normal.content_margin_bottom = 2
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = BTN_HOVER
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = BTN_PRESSED
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", TEXT_CREAM)
	btn.add_theme_color_override("font_hover_color", TEXT_GOLD)
	btn.add_theme_font_size_override("font_size", 12)

static func style_slider(slider: HSlider) -> void:
	var area := StyleBoxFlat.new()
	area.bg_color = Color("#1a1210")
	area.set_corner_radius_all(2)
	area.set_content_margin_all(2)
	slider.add_theme_stylebox_override("slider", area)
	var grab := StyleBoxFlat.new()
	grab.bg_color = TEXT_GOLD
	grab.set_corner_radius_all(2)
	slider.add_theme_stylebox_override("grabber_area", area)
	slider.add_theme_stylebox_override("grabber_area_highlight", area)
