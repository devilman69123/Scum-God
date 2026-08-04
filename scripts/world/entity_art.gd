class_name EntityArt
extends RefCounted

# WorldBox-inspired pixel entity sprites.

static var _human_pixels_a: Array
static var _human_pixels_b: Array
static var _animal_pixels: Array
static var _caches_ready: bool = false

static func _ensure_caches() -> void:
	if _caches_ready:
		return
	var body := Color("#f0d8b0")
	var outline := Color("#2a1a10")
	var shirt_a := Color("#4a8fd4")
	var shirt_b := Color("#c44a4a")
	_human_pixels_a = [
		[0, outline, body, outline, 0],
		[outline, body, body, body, outline],
		[outline, shirt_a, shirt_a, shirt_a, outline],
		[0, outline, body, outline, 0],
		[outline, 0, 0, 0, outline],
	]
	_human_pixels_b = [
		[0, outline, body, outline, 0],
		[outline, body, body, body, outline],
		[outline, shirt_b, shirt_b, shirt_b, outline],
		[0, outline, body, outline, 0],
		[outline, 0, 0, 0, outline],
	]
	var fur := Color("#8b5a2b")
	var belly := Color("#c48a50")
	var animal_outline := Color("#3a2010")
	_animal_pixels = [
		[0, animal_outline, fur, animal_outline, 0],
		[animal_outline, fur, fur, fur, animal_outline],
		[animal_outline, fur, belly, fur, animal_outline],
		[0, animal_outline, animal_outline, animal_outline, 0],
	]
	_caches_ready = true

static func draw_entity(canvas: CanvasItem, entity: SimEntity, draw_pos: Vector2) -> void:
	if entity.is_building():
		_draw_building(canvas, entity, draw_pos)
		return
	match entity.entity_type:
		SimEntity.EntityType.HUMAN:
			_draw_human(canvas, entity, draw_pos)
		SimEntity.EntityType.ANIMAL:
			_draw_animal(canvas, entity, draw_pos)
		SimEntity.EntityType.FOOD:
			_draw_food(canvas, draw_pos)
		SimEntity.EntityType.CROP:
			_draw_crop(canvas, entity, draw_pos)
		SimEntity.EntityType.TREE:
			_draw_tree(canvas, draw_pos, entity.id)
		SimEntity.EntityType.ITEM:
			_draw_item(canvas, draw_pos)
		_:
			canvas.draw_circle(draw_pos, 2, entity.color)

static func _draw_human(_canvas: CanvasItem, entity: SimEntity, pos: Vector2) -> void:
	_ensure_caches()
	var pixels: Array = _human_pixels_a if entity.id % 2 == 0 else _human_pixels_b
	_draw_pixel_sprite(_canvas, pos, pixels, 1.2)

static func _draw_animal(canvas: CanvasItem, entity: SimEntity, pos: Vector2) -> void:
	match entity.subtype:
		"deer":
			_draw_deer(canvas, pos)
		"boar":
			_draw_boar(canvas, pos)
		"sheep":
			_draw_sheep(canvas, pos)
		"cow":
			_draw_cow(canvas, pos)
		_:
			_ensure_caches()
			_draw_pixel_sprite(canvas, pos, _animal_pixels, 1.0)

static func _draw_deer(canvas: CanvasItem, pos: Vector2) -> void:
	var fur := Color("#b8895a")
	var antler := Color("#8a6848")
	canvas.draw_rect(Rect2(pos.x - 3, pos.y - 1, 6, 3), fur)
	canvas.draw_rect(Rect2(pos.x - 2, pos.y - 3, 4, 2), fur)
	canvas.draw_line(pos + Vector2(-2, -3), pos + Vector2(-3, -6), antler, 1.0)
	canvas.draw_line(pos + Vector2(2, -3), pos + Vector2(3, -6), antler, 1.0)

static func _draw_boar(canvas: CanvasItem, pos: Vector2) -> void:
	var fur := Color("#5a4038")
	var tusk := Color("#e8e0d0")
	canvas.draw_rect(Rect2(pos.x - 4, pos.y - 1, 8, 4), fur)
	canvas.draw_rect(Rect2(pos.x - 3, pos.y - 3, 5, 2), fur)
	canvas.draw_rect(Rect2(pos.x + 2, pos.y, 1, 2), tusk)
	canvas.draw_rect(Rect2(pos.x + 3, pos.y, 1, 2), tusk)

static func _draw_sheep(canvas: CanvasItem, pos: Vector2) -> void:
	var wool := Color("#e8e4dc")
	var face := Color("#2a2018")
	canvas.draw_circle(pos + Vector2(0, -1), 4, wool)
	canvas.draw_rect(Rect2(pos.x - 1, pos.y - 2, 2, 2), face)

static func _draw_cow(canvas: CanvasItem, pos: Vector2) -> void:
	var body := Color("#4a3828")
	var spot := Color("#e8e0d8")
	canvas.draw_rect(Rect2(pos.x - 4, pos.y - 1, 8, 5), body)
	canvas.draw_rect(Rect2(pos.x - 2, pos.y - 4, 5, 3), body)
	canvas.draw_rect(Rect2(pos.x, pos.y - 2, 2, 2), spot)

static func _draw_food(canvas: CanvasItem, pos: Vector2) -> void:
	canvas.draw_circle(pos, 2.5, Color("#cc2222"))
	canvas.draw_circle(pos + Vector2(-0.5, -0.5), 1.0, Color("#e84040"))
	canvas.draw_rect(Rect2(pos.x - 0.5, pos.y - 4, 1, 2), Color("#3a7a28"))

static func _draw_crop(canvas: CanvasItem, entity: SimEntity, pos: Vector2) -> void:
	var progress := clampf(entity.growth_progress, 0.0, 1.0)
	var soil := Color("#5a4028")
	canvas.draw_rect(Rect2(pos.x - 2, pos.y, 4, 2), soil)
	if progress < 0.35:
		canvas.draw_rect(Rect2(pos.x - 0.5, pos.y - 2, 1, 2), Color("#7ec850"))
		return
	match entity.subtype:
		"wheat":
			var wheat := Color("#d4b038")
			for i in 3:
				canvas.draw_rect(Rect2(pos.x - 2 + i * 1.5, pos.y - 4 - progress * 2, 1, 4 + progress * 2), wheat)
		"corn":
			var stalk := Color("#5cb848")
			var cob := Color("#f0d040")
			canvas.draw_rect(Rect2(pos.x - 0.5, pos.y - 5, 1, 6), stalk)
			canvas.draw_rect(Rect2(pos.x, pos.y - 4, 2, 3), cob)
		"carrot":
			var leaf := Color("#4aaa40")
			var root := Color("#e07020")
			for i in 2:
				canvas.draw_rect(Rect2(pos.x - 1 + i, pos.y - 4, 1, 3), leaf)
			canvas.draw_rect(Rect2(pos.x - 1, pos.y - 1, 2, 3), root)
		_:
			canvas.draw_circle(pos + Vector2(0, -2), 2 + progress * 2, entity.color)

static func _draw_tree(canvas: CanvasItem, pos: Vector2, seed: int) -> void:
	var trunk := Color("#5c3d1e")
	var leaves := Color("#2d8a28") if seed % 2 == 0 else Color("#3aa030")
	canvas.draw_rect(Rect2(pos.x - 1, pos.y, 2, 4), trunk)
	canvas.draw_circle(pos + Vector2(0, -2), 4, leaves)
	canvas.draw_circle(pos + Vector2(-1, -3), 2, leaves.lightened(0.1))

static func _draw_item(canvas: CanvasItem, pos: Vector2) -> void:
	canvas.draw_rect(Rect2(pos.x - 2, pos.y - 2, 4, 4), Color("#b8a8d0"))
	canvas.draw_rect(Rect2(pos.x - 1.5, pos.y - 1.5, 3, 3), Color("#d0c4e8"))

static func _draw_building(canvas: CanvasItem, entity: SimEntity, pos: Vector2) -> void:
	var alpha := 0.55 if not entity.completed else 1.0
	var wall := Color(entity.color, alpha)
	var roof := Color("#a83828", alpha)
	var door := Color("#3a2010", alpha)
	var w := 10.0
	var h := 8.0
	match entity.building_type:
		"hut":
			var pts := PackedVector2Array([
				pos + Vector2(-w / 2, 0),
				pos + Vector2(0, -h * 0.8),
				pos + Vector2(w / 2, 0),
			])
			canvas.draw_colored_polygon(pts, roof)
			canvas.draw_rect(Rect2(pos.x - w / 2, pos.y - 1, w, h), wall)
			canvas.draw_rect(Rect2(pos.x - 1.5, pos.y + 2, 3, 4), door)
		"farm":
			var soil := Color("#6b4a28", alpha)
			var crop := Color("#5cb848", alpha)
			canvas.draw_rect(Rect2(pos.x - 6, pos.y - 2, 12, 10), soil)
			for i in 4:
				canvas.draw_rect(Rect2(pos.x - 5 + i * 3, pos.y - 4, 2, 4), crop)
		"granary":
			canvas.draw_rect(Rect2(pos.x - 5, pos.y - 4, 10, 10), wall)
			canvas.draw_rect(Rect2(pos.x - 6, pos.y - 5, 12, 3), roof)
			canvas.draw_rect(Rect2(pos.x - 1, pos.y + 1, 2, 4), door)
		"village_hq":
			canvas.draw_rect(Rect2(pos.x - 7, pos.y - 2, 14, 12), wall)
			canvas.draw_rect(Rect2(pos.x - 8, pos.y - 5, 16, 4), roof)
			canvas.draw_rect(Rect2(pos.x - 2, pos.y + 4, 4, 6), door)
			canvas.draw_rect(Rect2(pos.x - 5, pos.y - 1, 3, 3), Color("#ffe8a0", alpha))
			canvas.draw_rect(Rect2(pos.x + 2, pos.y - 1, 3, 3), Color("#ffe8a0", alpha))
		_:
			canvas.draw_rect(Rect2(pos - Vector2(5, 5), Vector2(10, 10)), wall)

	if not entity.completed:
		var denom: float = maxf(entity.build_time, 0.001)
		var progress := entity.build_progress / denom
		canvas.draw_rect(Rect2(pos.x - 6, pos.y + 8, 12 * progress, 2), Color("#e8c848"))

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
	var bar_y := pos.y - 8
	var bg := Color(0, 0, 0, 0.5)
	canvas.draw_rect(Rect2(pos.x - 5, bar_y, 10, 2), bg)
	canvas.draw_rect(Rect2(pos.x - 5, bar_y - 3, 10, 2), bg)
	canvas.draw_rect(Rect2(pos.x - 5, bar_y, 10 * (1.0 - entity.hunger), 2), Color("#5cb848"))
	canvas.draw_rect(Rect2(pos.x - 5, bar_y - 3, 10 * (1.0 - entity.thirst), 2), Color("#4a9fd4"))
