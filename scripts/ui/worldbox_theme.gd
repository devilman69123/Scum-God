class_name WorldboxTheme
extends RefCounted

const VOID := Color("#0c0a14")
const PANEL_BG := Color("#2a1e14")
const PANEL_BORDER := Color("#5c4030")
const PANEL_HIGHLIGHT := Color("#3d2c1e")
const TEXT_CREAM := Color("#f0e4c8")
const TEXT_GOLD := Color("#e8c048")
const BTN_NORMAL := Color("#3d2c1e")
const BTN_HOVER := Color("#5c4030")
const BTN_PRESSED := Color("#2a1e14")

static func apply_to_hud(hud: CanvasLayer) -> void:
	_style_panel(hud.get_node("TopBar"))
	_style_panel(hud.get_node("BottomBar"))
	_style_panel(hud.get_node("ChroniclePanel"))
	_style_panel(hud.get_node("InspectPanel"))

	for path in [
		"TopBar/TopSafeMargin/HBox/ToolLabel",
		"TopBar/TopSafeMargin/HBox/PopLabel",
		"TopBar/TopSafeMargin/HBox/TimeLabel",
	]:
		var label: Label = hud.get_node(path)
		label.add_theme_color_override("font_color", TEXT_CREAM)
		label.add_theme_font_size_override("font_size", 14)

	var chronicle_title: Label = hud.get_node("ChroniclePanel/Margin/VBox/ChronicleTitle")
	chronicle_title.add_theme_color_override("font_color", TEXT_GOLD)
	var chronicle_text: RichTextLabel = hud.get_node("ChroniclePanel/Margin/VBox/ChronicleText")
	chronicle_text.add_theme_color_override("default_color", TEXT_CREAM)

	var inspect_title: Label = hud.get_node("InspectPanel/MarginContainer/VBox/InspectTitle")
	inspect_title.add_theme_color_override("font_color", TEXT_GOLD)
	var inspect_text: RichTextLabel = hud.get_node("InspectPanel/MarginContainer/VBox/InspectText")
	inspect_text.add_theme_color_override("default_color", TEXT_CREAM)

	var primary_row := "BottomBar/BottomSafeMargin/VBox/PrimaryRow"
	for btn_name in ["PauseBtn", "SaveBtn", "LoadBtn", "ChronicleBtn"]:
		style_button(hud.get_node(primary_row + "/" + btn_name))

static func _style_panel(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_HIGHLIGHT
	style.border_color = PANEL_BORDER
	style.set_border_width_all(3)
	style.set_corner_radius_all(2)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 3
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)

static func style_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = BTN_NORMAL
	normal.border_color = PANEL_BORDER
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
	btn.add_theme_font_size_override("font_size", 13)

static func style_slider(slider: HSlider) -> void:
	var area := StyleBoxFlat.new()
	area.bg_color = Color("#1a1210")
	area.set_corner_radius_all(2)
	slider.add_theme_stylebox_override("slider", area)
