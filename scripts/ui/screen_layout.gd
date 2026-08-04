class_name ScreenLayout
extends RefCounted

enum LayoutMode {
	PHONE_FOLDED,   # Very narrow cover screen (~400-520px)
	PHONE_PORTRAIT, # Standard tall phone
	PHONE_LANDSCAPE,
	TABLET,
	DESKTOP_WIDE,
}

const COMPACT_WIDTH := 520
const NARROW_WIDTH := 720
const TABLET_WIDTH := 1000

static func get_mode(viewport_size: Vector2) -> LayoutMode:
	var w := viewport_size.x
	var h := maxf(viewport_size.y, 1.0)
	var aspect := w / h
	if w < COMPACT_WIDTH:
		return LayoutMode.PHONE_FOLDED
	if aspect < 0.72:
		return LayoutMode.PHONE_PORTRAIT
	if aspect > 1.45 and w >= TABLET_WIDTH:
		return LayoutMode.DESKTOP_WIDE
	if aspect > 1.2:
		return LayoutMode.PHONE_LANDSCAPE
	if w >= TABLET_WIDTH:
		return LayoutMode.TABLET
	return LayoutMode.PHONE_PORTRAIT

static func is_compact(mode: LayoutMode) -> bool:
	return mode == LayoutMode.PHONE_FOLDED or mode == LayoutMode.PHONE_PORTRAIT

static func get_safe_margin_insets(viewport: Viewport) -> Dictionary:
	var insets := {"left": 0, "top": 0, "right": 0, "bottom": 0}
	if viewport == null:
		return insets
	var usable := viewport.get_visible_rect()
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return insets
	# Safe area is in screen coordinates; clamp to usable viewport
	insets["left"] = clampi(safe.position.x, 0, int(usable.size.x))
	insets["top"] = clampi(safe.position.y, 0, int(usable.size.y))
	insets["right"] = clampi(int(usable.size.x) - safe.end.x, 0, int(usable.size.x))
	insets["bottom"] = clampi(int(usable.size.y) - safe.end.y, 0, int(usable.size.y))
	# Minimum padding for touch targets on devices without safe area reporting
	var min_pad := 8
	if insets["left"] == 0 and insets["right"] == 0 and insets["top"] == 0 and insets["bottom"] == 0:
		insets["left"] = min_pad
		insets["right"] = min_pad
		insets["bottom"] = min_pad
	return insets

static func get_default_camera_zoom(viewport_size: Vector2) -> float:
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	if viewport_size.x < COMPACT_WIDTH:
		return 2.0
	if aspect < 0.65:
		return 2.2
	if aspect < 0.85:
		return 2.5
	if aspect > 1.5:
		return 2.8
	return 2.5

static func get_bottom_bar_height(mode: LayoutMode) -> float:
	return get_time_dock_height()

static func get_top_bar_height(mode: LayoutMode) -> float:
	return get_top_info_height()

static func get_top_info_height() -> float:
	return 36.0

static func get_time_dock_height() -> float:
	return 48.0

static func get_left_dock_width(mode: LayoutMode, show_powers: bool) -> float:
	var tab_col := 52.0
	if mode == LayoutMode.PHONE_FOLDED:
		tab_col = 46.0
	if not show_powers:
		return tab_col + 8.0
	var power_col := 200.0
	if mode == LayoutMode.PHONE_FOLDED:
		power_col = 160.0
	elif mode == LayoutMode.TABLET or mode == LayoutMode.DESKTOP_WIDE:
		power_col = 260.0
	return tab_col + power_col

static func get_icon_button_size(mode: LayoutMode) -> int:
	match mode:
		LayoutMode.PHONE_FOLDED:
			return 34
		LayoutMode.PHONE_PORTRAIT:
			return 38
		_:
			return 42

static func get_chronicle_width(viewport_size: Vector2) -> float:
	return clampf(viewport_size.x * 0.42, 200.0, 340.0)

static func get_font_size(mode: LayoutMode) -> int:
	match mode:
		LayoutMode.PHONE_FOLDED:
			return 12
		LayoutMode.PHONE_PORTRAIT:
			return 13
		_:
			return 14

static func mode_name(mode: LayoutMode) -> String:
	match mode:
		LayoutMode.PHONE_FOLDED: return "folded"
		LayoutMode.PHONE_PORTRAIT: return "portrait"
		LayoutMode.PHONE_LANDSCAPE: return "landscape"
		LayoutMode.TABLET: return "tablet"
		LayoutMode.DESKTOP_WIDE: return "wide"
	return "unknown"
