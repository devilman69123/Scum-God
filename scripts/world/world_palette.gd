class_name WorldPalette
extends RefCounted

# Shared WorldBox-inspired colors for tiles, entities, and UI icons.

const OUTLINE := Color("#2a1a10")
const SKIN := Color("#f0d8b0")
const SKIN_DARK := Color("#d8b890")

const TREE_TRUNK := Color("#5c3d1e")
const TREE_LEAVES := Color("#2d8a28")
const TREE_LEAVES_ALT := Color("#3aa030")
const TREE_LEAVES_LIGHT := Color("#48b838")

const WATER_HIGHLIGHT := Color("#5ec8f0")
const WATER_SHADOW := Color("#0a2848")

const BUILDING_ROOF := Color("#a83828")
const BUILDING_DOOR := Color("#3a2010")
const BUILDING_WINDOW := Color("#ffe8a0")
const BUILDING_SOIL := Color("#6b4a28")
const BUILDING_CROP := Color("#5cb848")

const WHEAT := Color("#d4b038")
const CORN_STALK := Color("#5cb848")
const CORN_COB := Color("#f0d040")
const CARROT_LEAF := Color("#4aaa40")
const CARROT_ROOT := Color("#e07020")

const FOOD_BERRY := Color("#cc2222")
const FOOD_BERRY_LIGHT := Color("#e84040")
const FOOD_STEM := Color("#3a7a28")

const PROGRESS_GOLD := Color("#e8c848")

static func tree_leaves_for_seed(seed: int) -> Color:
	return TREE_LEAVES if seed % 2 == 0 else TREE_LEAVES_ALT

static func tree_leaves_light_for_seed(seed: int) -> Color:
	return TREE_LEAVES_LIGHT if seed % 2 == 0 else TREE_LEAVES_ALT.lightened(0.1)

static func tile_variant_color(base: Color, world_x: int, world_y: int) -> Color:
	match (world_x + world_y) % 3:
		0:
			return base.lightened(0.05)
		2:
			return base.darkened(0.04)
		_:
			return base
