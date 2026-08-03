class_name TileArt
extends RefCounted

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
	var base := biome_registry.get_color(tile.biome_id)
	var size := GameConfig.TILE_SIZE
	var rng := _tile_rng(world_x, world_y)

	# Flat fill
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
		"forest":
			_paint_grass(image, px, py, base, rng, true)
			_paint_tree(image, px, py, rng)
		"desert":
			_paint_sand(image, px, py, base, rng)
		"tundra":
			_paint_grass(image, px, py, base, rng, false)
		"snow":
			_paint_snow(image, px, py, base, rng)
		"mountain":
			_paint_mountain(image, px, py, base, tile.elevation, rng)

	# WorldBox land tiles have a subtle bottom-right edge shadow
	if biome_registry.is_walkable(tile.biome_id):
		_paint_land_shadow(image, px, py, size)

static func _tile_rng(wx: int, wy: int) -> int:
	return (wx * 73856093) ^ (wy * 19349663)

static func _paint_water(image: Image, px: int, py: int, base: Color, rng: int) -> void:
	var size := GameConfig.TILE_SIZE
	var highlight := base.lightened(0.18)
	var shadow := base.darkened(0.12)
	# Wave speckles
	for i in 3:
		var tx := (rng + i * 17) % (size - 1) + 1
		var ty := (rng + i * 31) % (size - 2) + 1
		image.set_pixel(px + tx, py + ty, highlight)
	# Darker depth line at bottom
	for tx in range(1, size - 1):
		image.set_pixel(px + tx, py + size - 1, shadow)

static func _paint_sand(image: Image, px: int, py: int, base: Color, rng: int) -> void:
	var size := GameConfig.TILE_SIZE
	var grain := base.darkened(0.08)
	for i in 4:
		var tx := (rng + i * 13) % size
		var ty := (rng + i * 23) % size
		image.set_pixel(px + tx, py + ty, grain)

static func _paint_grass(image: Image, px: int, py: int, base: Color, rng: int, dark: bool) -> void:
	var size := GameConfig.TILE_SIZE
	var sprout := base.lightened(0.15) if not dark else base.lightened(0.08)
	for i in 5:
		var tx := (rng + i * 11) % size
		var ty := (rng + i * 19) % size
		image.set_pixel(px + tx, py + ty, sprout)

static func _paint_tree(image: Image, px: int, py: int, rng: int) -> void:
	var size := GameConfig.TILE_SIZE
	var cx := px + size / 2
	var cy := py + size / 2
	var trunk := Color("#5c3d1e")
	var leaves := Color("#2d7a28") if (rng % 2) == 0 else Color("#358f2e")
	var leaves2 := leaves.lightened(0.12)
	# Trunk
	image.set_pixel(cx, cy + 1, trunk)
	image.set_pixel(cx, cy + 2, trunk)
	# Foliage blob (WorldBox-style round tree)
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
	for i in 3:
		var tx := (rng + i * 7) % size
		var ty := (rng + i * 29) % size
		image.set_pixel(px + tx, py + ty, sparkle)
	image.set_pixel(px + size - 1, py + size - 1, shade)

static func _paint_mountain(image: Image, px: int, py: int, base: Color, elevation: float, rng: int) -> void:
	var size := GameConfig.TILE_SIZE
	var rock := base.darkened(0.15)
	var peak := Color("#e8ecf0") if elevation > 0.82 else base.lightened(0.1)
	var cx := px + size / 2
	# Rocky texture
	for i in 4:
		var tx := (rng + i * 9) % size
		var ty := (rng + i * 21) % size
		image.set_pixel(px + tx, py + ty, rock)
	# Snow cap
	if elevation > 0.78:
		image.set_pixel(cx, py + 1, peak)
		image.set_pixel(cx - 1, py + 2, peak)
		image.set_pixel(cx, py + 2, peak)
		image.set_pixel(cx + 1, py + 2, peak)
		image.set_pixel(cx, py + 3, peak)

static func _paint_land_shadow(image: Image, px: int, py: int, size: int) -> void:
	for tx in range(1, size):
		var c := image.get_pixel(px + tx, py + size - 1)
		image.set_pixel(px + tx, py + size - 1, c.darkened(0.12))
	for ty in range(1, size):
		var c2 := image.get_pixel(px + size - 1, py + ty)
		image.set_pixel(px + size - 1, py + ty, c2.darkened(0.10))
