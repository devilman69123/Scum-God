extends CanvasLayer

@onready var tool_label: Label = $TopBar/Margin/HBox/ToolLabel
@onready var brush_radius_slider: HSlider = $BrushPanel/Margin/VBox/BrushRadius
@onready var brush_strength_slider: HSlider = $BrushPanel/Margin/VBox/BrushStrength
@onready var name_edit: LineEdit = $SavePanel/Margin/VBox/NameEdit
@onready var status_label: Label = $SavePanel/Margin/VBox/StatusLabel

var god_tool_manager: Node2D
var world_manager: Node2D

const TERRAIN_TOOLS := ["Raise Land", "Lower Land", "Add Moisture", "Add Heat"]

func _ready() -> void:
	_style_panels()
	WorldboxTheme.style_slider(brush_radius_slider)
	WorldboxTheme.style_slider(brush_strength_slider)
	brush_radius_slider.value_changed.connect(_on_radius_changed)
	brush_strength_slider.value_changed.connect(_on_strength_changed)
	$TopBar/Margin/HBox/BackBtn.pressed.connect(_on_back_pressed)
	$SavePanel/Margin/VBox/SaveBtn.pressed.connect(_on_save_pressed)
	for i in TERRAIN_TOOLS.size():
		var btn: Button = $ToolDock/Margin/HBox.get_child(i)
		btn.pressed.connect(_on_tool_pressed.bind(i))

func setup(gtm: Node2D, wm: Node2D) -> void:
	god_tool_manager = gtm
	world_manager = wm
	if gtm:
		gtm.select_tool(0)
		brush_radius_slider.value = gtm.brush_radius
		brush_strength_slider.value = gtm.brush_strength
		_update_tool_label()

func _style_panels() -> void:
	for path in ["TopBar", "ToolDock", "BrushPanel", "SavePanel"]:
		if has_node(path):
			WorldboxTheme._style_wood_panel(get_node(path))
	for path in ["TopBar/Margin/HBox/ToolLabel", "SavePanel/Margin/VBox/StatusLabel"]:
		if has_node(path):
			var label: Label = get_node(path)
			label.add_theme_color_override("font_color", WorldboxTheme.TEXT_CREAM)
	for btn_path in ["TopBar/Margin/HBox/BackBtn", "SavePanel/Margin/VBox/SaveBtn"]:
		if has_node(btn_path):
			WorldboxTheme.style_button(get_node(btn_path))
	for i in TERRAIN_TOOLS.size():
		var btn: Button = $ToolDock/Margin/HBox.get_child(i)
		WorldboxTheme.style_button(btn)

func _on_tool_pressed(index: int) -> void:
	if god_tool_manager:
		god_tool_manager.select_tool(index)
		_update_tool_label()

func _update_tool_label() -> void:
	if god_tool_manager and tool_label:
		var tool = god_tool_manager.get_current_tool()
		tool_label.text = tool.name if tool else "Terrain"

func _on_radius_changed(value: float) -> void:
	if god_tool_manager:
		god_tool_manager.set_brush_radius(value)

func _on_strength_changed(value: float) -> void:
	if god_tool_manager:
		god_tool_manager.set_brush_strength(value)

func _on_back_pressed() -> void:
	GameSession.reset()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_save_pressed() -> void:
	var display_name := name_edit.text.strip_edges()
	if display_name == "":
		status_label.text = "Enter a map name."
		return
	var map_id := MapLibrary.create_map_id()
	if MapLibrary.save_map(map_id, display_name, world_manager):
		status_label.text = "Saved as %s" % display_name
	else:
		status_label.text = "Save failed."
