class_name EntityArt
extends RefCounted

const Palette = preload("res://scripts/world/world_palette.gd")

# WorldBox-inspired pixel entity sprites.

static var _animal_pixels: Array
static var _tree_pixels: Array
static var _hut_pixels: Array
static var _farm_pixels: Array
static var _granary_pixels: Array
static var _hq_pixels: Array
static var _dock_pixels: Array
static var _boatyard_pixels: Array
static var _workshop_pixels: Array
static var _tower_pixels: Array
static var _market_pixels: Array
static var _ranch_pixels: Array
static var _stables_pixels: Array
static var _wall_pixels: Array
static var _outpost_pixels: Array
static var _boat_pixels: Array
static var _horse_pixels: Array
static var _cart_pixels: Array
static var _caches_ready: bool = false

static func _ensure_caches() -> void:
	if _caches_ready:
		return
	_animal_pixels = [
		[0, Palette.OUTLINE, Color("#8b5a2b"), Palette.OUTLINE, 0],
		[Palette.OUTLINE, Color("#8b5a2b"), Color("#8b5a2b"), Color("#8b5a2b"), Palette.OUTLINE],
		[Palette.OUTLINE, Color("#8b5a2b"), Color("#c48a50"), Color("#8b5a2b"), Palette.OUTLINE],
		[0, Palette.OUTLINE, Palette.OUTLINE, Palette.OUTLINE, 0],
	]
	_tree_pixels = [
		[0, Color("#2a7a2a"), Color("#3a9a3a"), Color("#2a7a2a"), 0],
		[Color("#2a7a2a"), Color("#3a9a3a"), Color("#48b838"), Color("#3a9a3a"), Color("#2a7a2a")],
		[0, Color("#3a9a3a"), Color("#48b838"), Color("#3a9a3a"), 0],
		[0, 0, Palette.TREE_TRUNK, 0, 0],
		[0, 0, Palette.TREE_TRUNK, 0, 0],
	]
	_hut_pixels = [
		[0, 0, Palette.BUILDING_ROOF, 0, 0],
		[0, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, 0],
		[Color("#8b6848"), Color("#8b6848"), Color("#8b6848"), Color("#8b6848"), Color("#8b6848")],
		[Color("#8b6848"), Color("#8b6848"), Palette.BUILDING_DOOR, Color("#8b6848"), Color("#8b6848")],
		[Color("#8b6848"), Color("#8b6848"), Palette.BUILDING_DOOR, Color("#8b6848"), Color("#8b6848")],
	]
	_farm_pixels = [
		[0, Palette.WHEAT, Palette.WHEAT, Palette.WHEAT, 0],
		[Palette.WHEAT, Palette.WHEAT, Palette.WHEAT, Palette.WHEAT, Palette.WHEAT],
		[0, Palette.BUILDING_CROP, Palette.BUILDING_CROP, Palette.BUILDING_CROP, 0],
		[Palette.BUILDING_SOIL, Palette.BUILDING_SOIL, Palette.BUILDING_SOIL, Palette.BUILDING_SOIL, Palette.BUILDING_SOIL],
		[Palette.BUILDING_SOIL, Palette.BUILDING_SOIL, Palette.BUILDING_SOIL, Palette.BUILDING_SOIL, Palette.BUILDING_SOIL],
	]
	_granary_pixels = [
		[Color("#6b4a30"), Color("#6b4a30"), Color("#6b4a30"), Color("#6b4a30"), Color("#6b4a30")],
		[Color("#9a7a50"), Color("#9a7a50"), Color("#9a7a50"), Color("#9a7a50"), Color("#9a7a50")],
		[Color("#9a7a50"), Palette.BUILDING_DOOR, Color("#9a7a50"), Palette.BUILDING_DOOR, Color("#9a7a50")],
		[Color("#9a7a50"), Palette.BUILDING_DOOR, Color("#9a7a50"), Palette.BUILDING_DOOR, Color("#9a7a50")],
		[Color("#9a7a50"), Color("#9a7a50"), Color("#9a7a50"), Color("#9a7a50"), Color("#9a7a50")],
	]
	_hq_pixels = [
		[0, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, 0],
		[Color("#8b6848"), Color("#8b6848"), Color("#8b6848"), Color("#8b6848"), Color("#8b6848")],
		[Color("#8b6848"), Palette.BUILDING_WINDOW, Palette.BUILDING_WINDOW, Palette.BUILDING_WINDOW, Color("#8b6848")],
		[Color("#8b6848"), Color("#8b6848"), Palette.BUILDING_DOOR, Color("#8b6848"), Color("#8b6848")],
		[Color("#8b6848"), Color("#8b6848"), Palette.BUILDING_DOOR, Color("#8b6848"), Color("#8b6848")],
		[Color("#8b6848"), Color("#8b6848"), Color("#8b6848"), Color("#8b6848"), Color("#8b6848")],
	]
	_dock_pixels = [
		[0, Color("#4a6078"), Color("#4a6078"), Color("#4a6078"), 0],
		[Color("#4a6078"), Color("#6a8098"), Color("#6a8098"), Color("#6a8098"), Color("#4a6078")],
		[Color("#5a7088"), Color("#5a7088"), Color("#5a7088"), Color("#5a7088"), Color("#5a7088")],
		[Color("#3a5068"), Color("#3a5068"), Color("#3a5068"), Color("#3a5068"), Color("#3a5068")],
	]
	_boatyard_pixels = [
		[0, Color("#6a5038"), Color("#6a5038"), Color("#6a5038"), 0],
		[Color("#6a5038"), Color("#8a6848"), Color("#8a6848"), Color("#8a6848"), Color("#6a5038")],
		[Color("#6a5038"), Color("#8a6848"), Palette.BUILDING_DOOR, Color("#8a6848"), Color("#6a5038")],
		[Color("#5a4030"), Color("#5a4030"), Color("#5a4030"), Color("#5a4030"), Color("#5a4030")],
	]
	_workshop_pixels = [
		[0, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, 0],
		[Color("#6a5040"), Color("#6a5040"), Color("#6a5040"), Color("#6a5040"), Color("#6a5040")],
		[Color("#6a5040"), Palette.BUILDING_WINDOW, Palette.BUILDING_DOOR, Palette.BUILDING_WINDOW, Color("#6a5040")],
		[Color("#6a5040"), Color("#6a5040"), Color("#6a5040"), Color("#6a5040"), Color("#6a5040")],
	]
	_tower_pixels = [
		[0, Color("#7a7a78"), Color("#7a7a78"), Color("#7a7a78"), 0],
		[Color("#7a7a78"), Color("#9a9a98"), Color("#9a9a98"), Color("#9a9a98"), Color("#7a7a78")],
		[Color("#7a7a78"), Color("#9a9a98"), Color("#9a9a98"), Color("#9a9a98"), Color("#7a7a78")],
		[Color("#6a6a68"), Color("#6a6a68"), Color("#6a6a68"), Color("#6a6a68"), Color("#6a6a68")],
	]
	_market_pixels = [
		[0, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, 0],
		[Color("#9a7848"), Color("#9a7848"), Color("#9a7848"), Color("#9a7848"), Color("#9a7848")],
		[Color("#9a7848"), Palette.BUILDING_DOOR, Palette.BUILDING_WINDOW, Palette.BUILDING_DOOR, Color("#9a7848")],
		[Color("#9a7848"), Color("#9a7848"), Color("#9a7848"), Color("#9a7848"), Color("#9a7848")],
	]
	_ranch_pixels = [
		[0, Color("#8a7048"), Color("#8a7048"), Color("#8a7048"), 0],
		[Color("#8a7048"), Color("#a08860"), Color("#a08860"), Color("#8a7048"), Color("#8a7048")],
		[Color("#6a5038"), Palette.BUILDING_DOOR, Color("#6a5038"), Palette.BUILDING_DOOR, Color("#6a5038")],
		[Color("#6a5038"), Color("#6a5038"), Color("#6a5038"), Color("#6a5038"), Color("#6a5038")],
	]
	_stables_pixels = [
		[0, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, Palette.BUILDING_ROOF, 0],
		[Color("#7a6040"), Color("#7a6040"), Color("#7a6040"), Color("#7a6040"), Color("#7a6040")],
		[Color("#7a6040"), Palette.BUILDING_DOOR, Palette.BUILDING_WINDOW, Palette.BUILDING_DOOR, Color("#7a6040")],
		[Color("#6a5030"), Color("#6a5030"), Color("#6a5030"), Color("#6a5030"), Color("#6a5030")],
	]
	_wall_pixels = [
		[Color("#6a6a68"), Color("#8a8a88"), Color("#8a8a88"), Color("#8a8a88"), Color("#6a6a68")],
		[Color("#6a6a68"), Color("#8a8a88"), Color("#8a8a88"), Color("#8a8a88"), Color("#6a6a68")],
		[Color("#6a6a68"), Color("#8a8a88"), Color("#8a8a88"), Color("#8a8a88"), Color("#6a6a68")],
	]
	_outpost_pixels = [
		[0, Color("#7a7a78"), Color("#7a7a78"), 0, 0],
		[Color("#7a7a78"), Color("#9a9a98"), Color("#9a9a98"), Color("#7a7a78"), 0],
		[Color("#6a6a68"), Color("#6a6a68"), Palette.BUILDING_DOOR, Color("#6a6a68"), Color("#6a6a68")],
		[Color("#6a6a68"), Color("#6a6a68"), Color("#6a6a68"), Color("#6a6a68"), Color("#6a6a68")],
	]
	_boat_pixels = [
		[0, Color("#6a5038"), Color("#6a5038"), Color("#6a5038"), 0],
		[Color("#6a5038"), Color("#8a6848"), Color("#8a6848"), Color("#6a5038"), Color("#6a5038")],
		[0, Color("#4a7088"), Color("#4a7088"), Color("#4a7088"), 0],
	]
	_horse_pixels = [
		[0, Color("#8a6848"), Color("#8a6848"), Color("#8a6848"), 0],
		[Color("#8a6848"), Color("#a08058"), Color("#a08058"), Color("#8a6848"), Color("#8a6848")],
		[0, Palette.OUTLINE, Palette.OUTLINE, Palette.OUTLINE, 0],
	]
	_cart_pixels = [
		[0, Color("#6a5038"), Color("#8a6848"), Color("#6a5038"), 0],
		[Color("#6a5038"), Color("#8a6848"), Color("#8a6848"), Color("#6a5038"), Color("#6a5038")],
		[0, Palette.OUTLINE, Palette.OUTLINE, Palette.OUTLINE, 0],
	]
	_caches_ready = true

static func draw_entity(
	canvas: CanvasItem,
	entity: SimEntity,
	draw_pos: Vector2,
	village_shirt_color: Color = Color.TRANSPARENT
) -> void:
	draw_pos = draw_pos.floor()
	if entity.is_building():
		_draw_building(canvas, entity, draw_pos, village_shirt_color)
		return
	match entity.entity_type:
		SimEntity.EntityType.HUMAN:
			_draw_human(canvas, entity, draw_pos, village_shirt_color)
		SimEntity.EntityType.ANIMAL:
			_draw_animal(canvas, entity, draw_pos)
		SimEntity.EntityType.FOOD:
			_draw_food(canvas, draw_pos)
		SimEntity.EntityType.CROP:
			_draw_crop(canvas, entity, draw_pos)
		SimEntity.EntityType.TREE:
			_draw_tree(canvas, draw_pos)
		SimEntity.EntityType.ITEM:
			_draw_item(canvas, draw_pos)
		_:
			canvas.draw_rect(Rect2(draw_pos.x - 1, draw_pos.y - 1, 2, 2), entity.color)

static func _draw_human(canvas: CanvasItem, entity: SimEntity, pos: Vector2, shirt_color: Color) -> void:
	var shirt := shirt_color if shirt_color.a > 0.01 else (
		Color("#4a8fd4") if entity.id % 2 == 0 else Color("#c44a4a")
	)
	var pixels: Array = [
		[0, Palette.OUTLINE, Palette.SKIN, Palette.OUTLINE, 0],
		[Palette.OUTLINE, Palette.SKIN, Palette.SKIN, Palette.SKIN, Palette.OUTLINE],
		[Palette.OUTLINE, shirt, shirt, shirt, Palette.OUTLINE],
		[0, Palette.OUTLINE, Palette.SKIN, Palette.OUTLINE, 0],
		[Palette.OUTLINE, 0, 0, 0, Palette.OUTLINE],
	]
	var scale := 1.0
	var tree := Engine.get_main_loop()
	if tree is SceneTree:
		var life = tree.root.get_node_or_null("LifeManager")
		if life and life.has_method("is_child") and life.is_child(entity):
			scale = float(life.config.get("child_size_scale", 0.82))
	_draw_pixel_sprite(canvas, pos, pixels, scale)

static func _draw_animal(canvas: CanvasItem, entity: SimEntity, pos: Vector2) -> void:
	if entity.is_boat():
		_draw_boat(canvas, pos)
		return
	if entity.is_cart():
		_draw_cart(canvas, pos)
		return
	match entity.subtype:
		"deer":
			_draw_deer(canvas, pos)
		"horse":
			_draw_horse_sprite(canvas, pos)
		"boar":
			_draw_boar(canvas, pos)
		"sheep":
			_draw_sheep(canvas, pos)
		"cow":
			_draw_cow(canvas, pos)
		"dog":
			_draw_dog(canvas, pos)
		_:
			_ensure_caches()
			_draw_pixel_sprite(canvas, pos, _animal_pixels, 1.0)

static func _draw_deer(canvas: CanvasItem, pos: Vector2) -> void:
	var pixels := [
		[0, Color("#8a6848"), Color("#b8895a"), Color("#8a6848"), 0],
		[Color("#8a6848"), Color("#b8895a"), Color("#b8895a"), Color("#b8895a"), Color("#8a6848")],
		[0, Color("#b8895a"), Color("#b8895a"), Color("#b8895a"), 0],
		[0, Palette.OUTLINE, 0, Palette.OUTLINE, 0],
	]
	_draw_pixel_sprite(canvas, pos, pixels, 1.0)
	canvas.draw_line(pos + Vector2(-2, -3), pos + Vector2(-3, -5), Color("#8a6848"), 1.0)
	canvas.draw_line(pos + Vector2(2, -3), pos + Vector2(3, -5), Color("#8a6848"), 1.0)

static func _draw_boar(canvas: CanvasItem, pos: Vector2) -> void:
	var pixels := [
		[0, Color("#5a4038"), Color("#5a4038"), Color("#5a4038"), 0],
		[Color("#5a4038"), Color("#5a4038"), Color("#5a4038"), Color("#5a4038"), Color("#5a4038")],
		[Color("#5a4038"), Color("#5a4038"), Color("#5a4038"), Color("#e8e0d0"), Color("#5a4038")],
		[0, Palette.OUTLINE, Palette.OUTLINE, Palette.OUTLINE, 0],
	]
	_draw_pixel_sprite(canvas, pos, pixels, 1.0)

static func _draw_sheep(canvas: CanvasItem, pos: Vector2) -> void:
	var pixels := [
		[0, Color("#e8e4dc"), Color("#e8e4dc"), Color("#e8e4dc"), 0],
		[Color("#e8e4dc"), Color("#e8e4dc"), Color("#2a2018"), Color("#e8e4dc"), Color("#e8e4dc")],
		[0, Color("#e8e4dc"), Color("#e8e4dc"), Color("#e8e4dc"), 0],
		[0, Palette.OUTLINE, 0, Palette.OUTLINE, 0],
	]
	_draw_pixel_sprite(canvas, pos, pixels, 1.0)

static func _draw_cow(canvas: CanvasItem, pos: Vector2) -> void:
	var pixels := [
		[0, Color("#4a3828"), Color("#4a3828"), Color("#4a3828"), 0],
		[Color("#4a3828"), Color("#4a3828"), Color("#e8e0d8"), Color("#4a3828"), Color("#4a3828")],
		[Color("#4a3828"), Color("#4a3828"), Color("#4a3828"), Color("#4a3828"), Color("#4a3828")],
		[0, Palette.OUTLINE, Palette.OUTLINE, Palette.OUTLINE, 0],
	]
	_draw_pixel_sprite(canvas, pos, pixels, 1.0)

static func _draw_dog(canvas: CanvasItem, pos: Vector2) -> void:
	var pixels := [
		[0, Color("#6a4a30"), Color("#8a6038"), Color("#6a4a30"), 0],
		[Color("#6a4a30"), Color("#8a6038"), Color("#2a2018"), Color("#8a6038"), Color("#6a4a30")],
		[0, Color("#8a6038"), Color("#8a6038"), Color("#8a6038"), 0],
		[Color("#6a4a30"), Palette.OUTLINE, 0, Palette.OUTLINE, Color("#6a4a30")],
	]
	_draw_pixel_sprite(canvas, pos, pixels, 1.0)
	canvas.draw_line(pos + Vector2(3, -2), pos + Vector2(4, -4), Color("#6a4a30"), 1.0)

static func _draw_food(canvas: CanvasItem, pos: Vector2) -> void:
	canvas.draw_rect(Rect2(pos.x - 1, pos.y - 1, 2, 2), Palette.FOOD_BERRY)
	canvas.draw_rect(Rect2(pos.x, pos.y - 2, 1, 1), Palette.FOOD_BERRY_LIGHT)
	canvas.draw_rect(Rect2(pos.x, pos.y - 4, 1, 2), Palette.FOOD_STEM)

static func _draw_crop(canvas: CanvasItem, entity: SimEntity, pos: Vector2) -> void:
	var progress := clampf(entity.growth_progress, 0.0, 1.0)
	canvas.draw_rect(Rect2(pos.x - 2, pos.y, 4, 2), Palette.BUILDING_SOIL)
	if progress < 0.35:
		canvas.draw_rect(Rect2(pos.x, pos.y - 2, 1, 2), Color("#7ec850"))
		return
	match entity.subtype:
		"wheat":
			for i in 3:
				canvas.draw_rect(Rect2(pos.x - 2 + i * 1.5, pos.y - 4 - progress * 2, 1, 4 + progress * 2), Palette.WHEAT)
		"corn":
			canvas.draw_rect(Rect2(pos.x, pos.y - 5, 1, 6), Palette.CORN_STALK)
			canvas.draw_rect(Rect2(pos.x + 1, pos.y - 4, 2, 3), Palette.CORN_COB)
		"carrot":
			for i in 2:
				canvas.draw_rect(Rect2(pos.x - 1 + i, pos.y - 4, 1, 3), Palette.CARROT_LEAF)
			canvas.draw_rect(Rect2(pos.x, pos.y - 1, 2, 3), Palette.CARROT_ROOT)
		_:
			canvas.draw_rect(Rect2(pos.x - 1, pos.y - 3, 2, 3), entity.color)

static func _draw_tree(canvas: CanvasItem, pos: Vector2) -> void:
	_ensure_caches()
	_draw_pixel_sprite(canvas, pos + Vector2(0, 1), _tree_pixels, 1.0)

static func _draw_item(canvas: CanvasItem, pos: Vector2) -> void:
	canvas.draw_rect(Rect2(pos.x - 2, pos.y - 1, 4, 3), Color("#8a6820"))
	canvas.draw_rect(Rect2(pos.x - 1, pos.y - 2, 2, 1), Palette.PROGRESS_GOLD)

static func _draw_boat(canvas: CanvasItem, pos: Vector2) -> void:
	_ensure_caches()
	_draw_pixel_sprite(canvas, pos, _boat_pixels, 1.4)

static func _draw_cart(canvas: CanvasItem, pos: Vector2) -> void:
	_ensure_caches()
	_draw_pixel_sprite(canvas, pos, _cart_pixels, 1.5)

static func _draw_horse_sprite(canvas: CanvasItem, pos: Vector2) -> void:
	_ensure_caches()
	_draw_pixel_sprite(canvas, pos, _horse_pixels, 1.3)

static func _draw_building(canvas: CanvasItem, entity: SimEntity, pos: Vector2, flag_color: Color) -> void:
	_ensure_caches()
	var alpha := 0.55 if not entity.completed else 1.0
	var pixels: Array
	var scale := 1.0
	match entity.building_type:
		"hut":
			pixels = _tint_pixels(_hut_pixels, entity.color, alpha)
			scale = 1.6
		"farm":
			pixels = _apply_alpha(_farm_pixels, alpha)
			scale = 1.8
		"granary":
			pixels = _tint_pixels(_granary_pixels, entity.color, alpha)
			scale = 1.6
		"village_hq":
			pixels = _tint_pixels(_hq_pixels, entity.color, alpha)
			scale = 2.0
		"fishing_dock":
			pixels = _tint_pixels(_dock_pixels, entity.color, alpha)
			scale = 1.7
		"boatyard":
			pixels = _tint_pixels(_boatyard_pixels, entity.color, alpha)
			scale = 1.8
		"workshop":
			pixels = _tint_pixels(_workshop_pixels, entity.color, alpha)
			scale = 1.6
		"watchtower":
			pixels = _tint_pixels(_tower_pixels, entity.color, alpha)
			scale = 1.5
		"market":
			pixels = _tint_pixels(_market_pixels, entity.color, alpha)
			scale = 1.8
		"horse_ranch":
			pixels = _tint_pixels(_ranch_pixels, entity.color, alpha)
			scale = 1.8
		"stables":
			pixels = _tint_pixels(_stables_pixels, entity.color, alpha)
			scale = 1.7
		"village_wall":
			pixels = _tint_pixels(_wall_pixels, entity.color, alpha)
			scale = 1.3
		"guard_outpost":
			pixels = _tint_pixels(_outpost_pixels, entity.color, alpha)
			scale = 1.5
		_:
			pixels = _tint_pixels(_hut_pixels, entity.color, alpha)
			scale = 1.4
	_draw_pixel_sprite(canvas, pos + Vector2(0, 2), pixels, scale)
	if entity.building_type == "village_hq" and entity.completed:
		var banner := flag_color if flag_color.a > 0.01 else entity.color
		canvas.draw_rect(Rect2(pos.x + 4, pos.y - 8, 2, 4), banner)
		canvas.draw_rect(Rect2(pos.x + 3, pos.y - 9, 4, 1), banner.lightened(0.15))
	if not entity.completed:
		var denom: float = maxf(entity.build_time, 0.001)
		var progress := entity.build_progress / denom
		canvas.draw_rect(Rect2(pos.x - 6, pos.y + 10, 12 * progress, 2), Palette.PROGRESS_GOLD)

static func _tint_pixels(pixels: Array, tint: Color, alpha: float) -> Array:
	var out: Array = []
	for row in pixels:
		var out_row: Array = []
		for cell in row:
			if cell is int and cell == 0:
				out_row.append(0)
			else:
				var mixed: Color = (cell as Color).lerp(tint, 0.35)
				out_row.append(Color(mixed.r, mixed.g, mixed.b, alpha))
		out.append(out_row)
	return out

static func _apply_alpha(pixels: Array, alpha: float) -> Array:
	var out: Array = []
	for row in pixels:
		var out_row: Array = []
		for cell in row:
			if cell is int and cell == 0:
				out_row.append(0)
			else:
				out_row.append(Color(cell.r, cell.g, cell.b, alpha))
		out.append(out_row)
	return out

static func _draw_pixel_sprite(canvas: CanvasItem, center: Vector2, pixels: Array, scale: float) -> void:
	var rows: int = pixels.size()
	var cols: int = pixels[0].size() if rows > 0 else 0
	var offset := Vector2(cols * scale / 2.0, rows * scale / 2.0)
	for y in rows:
		for x in cols:
			var c = pixels[y][x]
			if c is Color and c.a > 0.01:
				canvas.draw_rect(
					Rect2(center.x - offset.x + x * scale, center.y - offset.y + y * scale, scale, scale),
					c
				)

static func draw_need_bars(canvas: CanvasItem, pos: Vector2, entity: SimEntity) -> void:
	if not entity.is_human() or not entity.alive:
		return
	var bar_y := pos.y - 7
	var bg := Color(0, 0, 0, 0.45)
	canvas.draw_rect(Rect2(pos.x - 4, bar_y, 8, 1), bg)
	canvas.draw_rect(Rect2(pos.x - 4, bar_y, 8 * (1.0 - entity.hunger), 1), Color("#5cb848"))
