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
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	texture = ImageTexture.new()
	_image = Image.create(
		GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		false,
		Image.FORMAT_RGBA8
	)
	_update_texture()

func _update_texture() -> void:
	for ly in GameConfig.CHUNK_SIZE:
		for lx in GameConfig.CHUNK_SIZE:
			_paint_tile(lx, ly)
	texture.set_image(_image)
	sprite.texture = texture
	chunk.dirty = false

func _paint_tile(local_x: int, local_y: int) -> void:
	var tile: WorldTile = chunk.tiles[local_y][local_x]
	var px := local_x * GameConfig.TILE_SIZE
	var py := local_y * GameConfig.TILE_SIZE
	var world_x := chunk.chunk_x * GameConfig.CHUNK_SIZE + local_x
	var world_y := chunk.chunk_y * GameConfig.CHUNK_SIZE + local_y
	TileArt.paint_tile(_image, px, py, tile, biome_registry, world_x, world_y)

func refresh() -> void:
	if chunk.dirty:
		_update_texture()

func refresh_tile(local_x: int, local_y: int) -> void:
	if _image == null:
		return
	_paint_tile(local_x, local_y)
	texture.set_image(_image)
	chunk.dirty = false
