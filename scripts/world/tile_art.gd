class_name TileArt
extends RefCounted

const Palette = preload("res://scripts/world/world_palette.gd")

# WorldBox-inspired pixel palette helpers and tile painting.

static func paint_tile(
	image: Image,
	px: int,
	py: int,
	tile: WorldTile,
	biome_registry: BiomeRegistry,
	world_x: int,
	world_y: int
) -> void:
	var base := Palette.tile_variant_color(
		biome_registry.get_color(tile.biome_id), world_x, world_y
	)
	var size := GameConfig.TILE_SIZE
	var rng := _tile_rng(world_x, world_y)

	for ty in size:
		for tx in size:
			image.set_pixel(px + tx, py + ty, base)

	match tile.biome_id:
		"deep_ocean", "shallow_water":
			_paint_water(image, px, py, base, rng)
		"beach":
			_paint_sand(image, px, py, base, rng)
		"grassland":
			_paint_grass(image, px, py, base, rng, false)
			if rng % 11 == 0:
				_paint_tree(image, px, py, rng, 0)
		"forest":
			_paint_grass(image, px, py, base, rng, true)
			_paint_tree(image, px, py, rng, 0)
			if rng % 3 == 0:
				_paint_tree(image, px, py, rng + 7, 2)
		"desert":
			_paint_sand(image, px, py, base, rng)
		"tundra":
			_paint_grass(image, px, py, base, rng, false)
		"snow":
			_paint_snow(image, px, py, base, rng)
		"mountain":
			_paint_mountain(image, px, py, base, tile.elevation, rng)

	if biome_registry.is_walkable(tile.biome_id):
		_paint_land_shadow(image, px, py, size)

	_paint_paths(image, px, py, tile)

static func _paint_paths(image: Image, px: int, py: int, tile: WorldTile) -> void:
	if tile.path_wear < GameConfig.PATH_DIRT_THRESHOLD and tile.road_level < 1:
		return
	var size := GameConfig.TILE_SIZE
	var dirt := Color("#8a7048").lerp(Color("#6a5538"), 1.0 - tile.path_wear)
	if tile.road_level >= 2:
		dirt = Color("#7a7a78").lerp(Color("#9a9a98"), 0.5)
	elif tile.road_level >= 1 or tile.path_wear >= GameConfig.PATH_DIRT_THRESHOLD:
		dirt = Color("#8a7048").lerp(Color("#a08860"), tile.path_wear)
	for ty in range(1, size - 1):
		for tx in range(1, size - 1):
			var existing := image.get_pixel(px + tx, py + ty)
			image.set_pixel(px + tx, py + ty, existing.lerp(dirt, 0.55 if tile.road_level < 2 else 0.72))

static func _tile_rng(wx: int, wy: int) -> int:
	return (wx * 73856093) ^ (wy * 19349663)

static func _paint_water(image: Image, px: int, py: int, base: Color, rng: int) -> void:
	var size := GameConfig.TILE_SIZE
	var highlight := base.lightened(0.22)
	var shadow := base.darkened(0.14)
	var shimmer := Palette.WATER_HIGHLIGHT.lerp(base, 0.35)
	for i in 4:
		var tx := (rng + i * 17) % (size - 1) + 1
		var ty := (rng + i * 31) % (size - 2) + 1
		image.set_pixel(px + tx, py + ty, highlight if i % 2 == 0 else shimmer)
	for tx in range(1, size - 1):
		image.set_pixel(px + tx, py + size - 1, shadow)
	# Horizontal wave lines
	var wave_y := py + 2 + (rng % 3)
	for tx in range(1, size - 1, 2):
		image.set_pixel(px + tx, wave_y, highlight.darkened(0.05))

static func _paint_sand(image: Image, px: int, py: int, base: Color, rng: int) -> void:
	var size := GameConfig.TILE_SIZE
	var grain := base.darkened(0.08)
	var bright := base.lightened(0.06)
	for i in 5:
		var tx := (rng + i * 13) % size
		var ty := (rng + i * 23) % size
		image.set_pixel(px + tx, py + ty, grain if i % 2 == 0 else bright)

static func _paint_grass(image: Image, px: int, py: int, base: Color, rng: int, dark: bool) -> void:
	var size := GameConfig.TILE_SIZE
	var sprout := base.lightened(0.18) if not dark else base.lightened(0.10)
	var shadow := base.darkened(0.06)
	for i in 6:
		var tx := (rng + i * 11) % size
		var ty := (rng + i * 19) % size
		image.set_pixel(px + tx, py + ty, sprout if i % 3 != 0 else shadow)

static func _paint_tree(image: Image, px: int, py: int, rng: int, offset_x: int = 0) -> void:
	var size := GameConfig.TILE_SIZE
	var cx := px + size / 2 + offset_x
	var cy := py + size / 2
	var trunk := Palette.TREE_TRUNK
	var leaves := Palette.tree_leaves_for_seed(rng)
	var leaves2 := Palette.tree_leaves_light_for_seed(rng)
	image.set_pixel(cx, cy + 1, trunk)
	image.set_pixel(cx, cy + 2, trunk)
	image.set_pixel(cx - 1, cy - 1, leaves)
	image.set_pixel(cx, cy - 1, leaves2)
	image.set_pixel(cx + 1, cy - 1, leaves)
	image.set_pixel(cx - 1, cy, leaves)
	image.set_pixel(cx, cy, leaves2)
	image.set_pixel(cx + 1, cy, leaves)
	image.set_pixel(cx, cy - 2, leaves2)

static func _paint_snow(image: Image, px: int, py: int, base: Color, rng: int) -> void:
	var size := GameConfig.TILE_SIZE
	var sparkle := Color("#ffffff")
	var shade := Color("#c8d8e8")
	for i in 4:
		var tx := (rng + i * 7) % size
		var ty := (rng + i * 29) % size
		image.set_pixel(px + tx, py + ty, sparkle)
	image.set_pixel(px + size - 1, py + size - 1, shade)
	image.set_pixel(px, py + size - 1, shade)

static func _paint_mountain(image: Image, px: int, py: int, base: Color, elevation: float, rng: int) -> void:
	var size := GameConfig.TILE_SIZE
	var rock := base.darkened(0.15)
	var peak := Color("#e8ecf0") if elevation > 0.82 else base.lightened(0.1)
	var cx := px + size / 2
	for i in 5:
		var tx := (rng + i * 9) % size
		var ty := (rng + i * 21) % size
		image.set_pixel(px + tx, py + ty, rock)
	if elevation > 0.78:
		image.set_pixel(cx, py + 1, peak)
		image.set_pixel(cx - 1, py + 2, peak)
		image.set_pixel(cx, py + 2, peak)
		image.set_pixel(cx + 1, py + 2, peak)
		image.set_pixel(cx, py + 3, peak)

static func _paint_land_shadow(image: Image, px: int, py: int, size: int) -> void:
	for tx in range(1, size):
		var c := image.get_pixel(px + tx, py + size - 1)
		image.set_pixel(px + tx, py + size - 1, c.darkened(0.14))
	for ty in range(1, size):
		var c2 := image.get_pixel(px + size - 1, py + ty)
		image.set_pixel(px + size - 1, py + ty, c2.darkened(0.12))
