extends Control

const MenuUI := preload("res://scripts/ui/menu_ui.gd")

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = WorldboxTheme.VOID
	add_child(bg)

	var logo := TextureRect.new()
	var logo_tex: Texture2D = _load_logo_texture()
	if logo_tex:
		logo.texture = logo_tex
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(280, 120)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var vbox := MenuUI.make_panel(self, "Scum God")
	vbox.get_parent().get_parent().custom_minimum_size = Vector2(460, 560)
	vbox.add_child(logo)
	vbox.move_child(logo, 0)

	MenuUI.add_label(vbox, "Shape civilizations. Watch them rise or fall.")
	MenuUI.add_button(vbox, "Start Game", _on_start_game)
	MenuUI.add_button(vbox, "Map Creator", _on_map_creator)
	MenuUI.add_button(vbox, "Settings", _on_settings)
	if not OS.has_feature("mobile") and not OS.has_feature("Android") and not OS.has_feature("iOS"):
		MenuUI.add_button(vbox, "Quit", _on_quit)

func _on_start_game() -> void:
	get_tree().change_scene_to_file("res://scenes/save_select.tscn")

func _on_map_creator() -> void:
	GameSession.begin_map_creator()
	get_tree().change_scene_to_file("res://scenes/map_creator.tscn")

func _on_settings() -> void:
	get_tree().change_scene_to_file("res://scenes/settings_menu.tscn")

func _on_quit() -> void:
	get_tree().quit()

func _load_logo_texture() -> Texture2D:
	if ResourceLoader.exists("res://assets/branding/logo.png"):
		var tex: Variant = ResourceLoader.load("res://assets/branding/logo.png")
		if tex is Texture2D:
			return tex
	var path: String = ProjectSettings.globalize_path("res://assets/branding/logo.png")
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		if image:
			return ImageTexture.create_from_image(image)
	return null
