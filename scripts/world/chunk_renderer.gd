class_name ChunkRenderer
extends Node2D

var chunk: ChunkData
var biome_registry: BiomeRegistry
var texture: ImageTexture
var sprite: Sprite2D
var _image: Image

func setup(c: ChunkData, registry: BiomeRegistry) -> void:
	chunk = c
	biome_registry = registry
	name = "Chunk_%d_%d" % [c.chunk_x, c.chunk_y]
	position = Vector2(
		c.chunk_x * GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		c.chunk_y * GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE
	)

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.centered = false
	add_child(sprite)
	texture = ImageTexture.new()
	_image = Image.create(
		GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		false,
		Image.FORMAT_RGBA8
	)
	_update_texture()

func _tile_color(tile: WorldTile) -> Color:
	var color := biome_registry.get_color(tile.biome_id)
	var shade := 0.85 + tile.elevation * 0.15
	return Color(color.r * shade, color.g * shade, color.b * shade)

func _update_texture() -> void:
	for ly in GameConfig.CHUNK_SIZE:
		for lx in GameConfig.CHUNK_SIZE:
			_paint_tile(lx, ly)
	texture.set_image(_image)
	sprite.texture = texture
	chunk.dirty = false

func _paint_tile(local_x: int, local_y: int) -> void:
	var tile: WorldTile = chunk.tiles[local_y][local_x]
	var color := _tile_color(tile)
	var px := local_x * GameConfig.TILE_SIZE
	var py := local_y * GameConfig.TILE_SIZE
	for ty in GameConfig.TILE_SIZE:
		for tx in GameConfig.TILE_SIZE:
			_image.set_pixel(px + tx, py + ty, color)

func refresh() -> void:
	if chunk.dirty:
		_update_texture()

func refresh_tile(local_x: int, local_y: int) -> void:
	if _image == null:
		return
	_paint_tile(local_x, local_y)
	texture.set_image(_image)
	chunk.dirty = false
