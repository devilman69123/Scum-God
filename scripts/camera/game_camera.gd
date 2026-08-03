extends Camera2D

const MIN_ZOOM: float = 0.3
const MAX_ZOOM: float = 4.0
const ZOOM_SPEED: float = 0.1
const PAN_SPEED: float = 400.0

var is_dragging: bool = false
var drag_start: Vector2 = Vector2.ZERO
var drag_camera_start: Vector2 = Vector2.ZERO

func _ready() -> void:
	var world_pixel_w := GameConfig.WORLD_WIDTH * GameConfig.TILE_SIZE
	var world_pixel_h := GameConfig.WORLD_HEIGHT * GameConfig.TILE_SIZE
	position = Vector2(world_pixel_w / 2.0, world_pixel_h / 2.0)
	make_current()
	apply_viewport_fit()
	get_viewport().size_changed.connect(_on_viewport_size_changed)

func apply_viewport_fit() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0:
		return
	var z: float = ScreenLayout.get_default_camera_zoom(vp_size)
	zoom = Vector2(z, z)

func _on_viewport_size_changed() -> void:
	apply_viewport_fit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_in()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_out()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			if mb.pressed:
				is_dragging = true
				drag_start = mb.position
				drag_camera_start = position
			else:
				is_dragging = false

	if event is InputEventMouseMotion and is_dragging:
		var mm := event as InputEventMouseMotion
		var delta := (drag_start - mm.position) / zoom
		position = drag_camera_start + delta

	if event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		var new_zoom := zoom * mg.factor
		zoom = Vector2.ONE * clampf(new_zoom.x, MIN_ZOOM, MAX_ZOOM)

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == 1:
			position -= sd.relative / zoom

func _process(delta: float) -> void:
	var pan := Vector2.ZERO
	if Input.is_action_pressed("camera_up"):
		pan.y -= 1
	if Input.is_action_pressed("camera_down"):
		pan.y += 1
	if Input.is_action_pressed("camera_left"):
		pan.x -= 1
	if Input.is_action_pressed("camera_right"):
		pan.x += 1
	if pan != Vector2.ZERO:
		position += pan.normalized() * PAN_SPEED * delta / zoom.x

func _zoom_in() -> void:
	var z := clampf(zoom.x + ZOOM_SPEED, MIN_ZOOM, MAX_ZOOM)
	zoom = Vector2(z, z)

func _zoom_out() -> void:
	var z := clampf(zoom.x - ZOOM_SPEED, MIN_ZOOM, MAX_ZOOM)
	zoom = Vector2(z, z)

func screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos

func screen_to_tile(screen_pos: Vector2) -> Vector2i:
	var world_pos := screen_to_world(screen_pos)
	return Vector2i(
		int(world_pos.x / GameConfig.TILE_SIZE),
		int(world_pos.y / GameConfig.TILE_SIZE)
	)
