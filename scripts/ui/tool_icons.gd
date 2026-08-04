class_name ToolIcons
extends RefCounted

const SIZE := 24
static var _cache: Dictionary = {}

static func get_tool_icon(tool_index: int) -> Texture2D:
	var key := "tool_%d" % tool_index
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match tool_index:
		0: _draw_raise(img)
		1: _draw_lower(img)
		2: _draw_moisture(img)
		3: _draw_temperature(img)
		4: _draw_human(img)
		5: _draw_deer(img)
		6: _draw_boar(img)
		7: _draw_sheep(img)
		8: _draw_cow(img)
		9: _draw_horse(img)
		10: _draw_dog(img)
		11: _draw_wheat_seed(img)
		12: _draw_corn_seed(img)
		13: _draw_carrot_seed(img)
		14: _draw_food(img)
		15: _draw_tree(img)
		16: _draw_hut(img)
		17: _draw_farm(img)
		18: _draw_granary(img)
		19: _draw_dock(img)
		20: _draw_boatyard_icon(img)
		21: _draw_workshop_icon(img)
		22: _draw_tower_icon(img)
		23: _draw_market_icon(img)
		_: _draw_hut(img)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_category_icon(category_index: int) -> Texture2D:
	var key := "cat_%d" % category_index
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match category_index:
		0: _draw_home(img)
		1: _draw_terrain_tab(img)
		2: _draw_life_tab(img)
		3: _draw_build_tab(img)
		_: _draw_unknown(img)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_ui_icon(icon_id: String) -> Texture2D:
	if _cache.has(icon_id):
		return _cache[icon_id]
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match icon_id:
		"pause": _draw_pause(img)
		"play": _draw_play(img)
		"speed": _draw_hourglass(img)
		"save": _draw_save(img)
		"load": _draw_load(img)
		"chronicle": _draw_scroll(img)
		"diplomacy": _draw_diplomacy(img)
		"editor": _draw_editor(img)
		"auto": _draw_auto(img)
		"inspect": _draw_inspect(img)
		_: _draw_unknown(img)
	var tex := ImageTexture.create_from_image(img)
	_cache[icon_id] = tex
	return tex

static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < SIZE and y >= 0 and y < SIZE:
		img.set_pixel(x, y, c)

static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for py in range(y, y + h):
		for px in range(x, x + w):
			_px(img, px, py, c)

static func _draw_raise(img: Image) -> void:
	var g := Color("#5cb85c")
	var d := Color("#2d6b2d")
	_rect(img, 10, 6, 4, 10, d)
	_px(img, 8, 14, g); _px(img, 9, 13, g); _px(img, 10, 12, g)
	_px(img, 11, 11, g); _px(img, 12, 10, g); _px(img, 13, 11, g)
	_px(img, 14, 12, g); _px(img, 15, 13, g); _px(img, 16, 14, g)

static func _draw_lower(img: Image) -> void:
	var b := Color("#8b5a2b")
	var d := Color("#4a3018")
	_rect(img, 10, 8, 4, 10, d)
	_px(img, 8, 10, b); _px(img, 9, 11, b); _px(img, 10, 12, b)
	_px(img, 11, 13, b); _px(img, 12, 14, b); _px(img, 13, 13, b)
	_px(img, 14, 12, b); _px(img, 15, 11, b); _px(img, 16, 10, b)

static func _draw_moisture(img: Image) -> void:
	var w := Color("#4a9fd4")
	var l := Color("#7ec8f0")
	_px(img, 12, 5, l); _px(img, 11, 6, w); _px(img, 12, 6, w); _px(img, 13, 6, w)
	_px(img, 10, 7, w); _px(img, 11, 7, l); _px(img, 12, 7, l); _px(img, 13, 7, w); _px(img, 14, 7, w)
	_px(img, 10, 8, w); _px(img, 11, 8, w); _px(img, 12, 8, l); _px(img, 13, 8, w); _px(img, 14, 8, w)
	_px(img, 11, 9, w); _px(img, 12, 9, w); _px(img, 13, 9, w)
	_px(img, 12, 10, w); _px(img, 11, 11, w); _px(img, 12, 11, w); _px(img, 13, 11, w)
	_px(img, 12, 12, w); _px(img, 11, 13, w); _px(img, 12, 13, w); _px(img, 13, 13, w)
	_px(img, 12, 14, w); _px(img, 12, 15, l)

static func _draw_temperature(img: Image) -> void:
	var o := Color("#ff8830")
	var y := Color("#ffcc44")
	var r := Color("#cc4422")
	_px(img, 12, 4, y); _px(img, 11, 5, o); _px(img, 12, 5, y); _px(img, 13, 5, o)
	_px(img, 11, 6, o); _px(img, 12, 6, o); _px(img, 13, 6, o)
	_px(img, 12, 7, o); _px(img, 11, 8, r); _px(img, 12, 8, o); _px(img, 13, 8, r)
	_px(img, 10, 9, r); _px(img, 11, 9, o); _px(img, 12, 9, y); _px(img, 13, 9, o); _px(img, 14, 9, r)
	_px(img, 10, 10, o); _px(img, 11, 10, y); _px(img, 12, 10, y); _px(img, 13, 10, y); _px(img, 14, 10, o)
	_px(img, 11, 11, o); _px(img, 12, 11, o); _px(img, 13, 11, o)
	_px(img, 12, 12, r); _px(img, 11, 13, r); _px(img, 12, 13, r); _px(img, 13, 13, r)

static func _draw_human(img: Image) -> void:
	var skin := Color("#f0d0a0")
	var shirt := Color("#4a8fd4")
	var out := Color("#2a1a10")
	_px(img, 12, 5, skin); _px(img, 11, 6, out); _px(img, 12, 6, skin); _px(img, 13, 6, out)
	_px(img, 11, 7, skin); _px(img, 12, 7, skin); _px(img, 13, 7, skin)
	_px(img, 10, 8, out); _px(img, 11, 8, shirt); _px(img, 12, 8, shirt); _px(img, 13, 8, shirt); _px(img, 14, 8, out)
	_px(img, 11, 9, shirt); _px(img, 12, 9, shirt); _px(img, 13, 9, shirt)
	_px(img, 11, 10, out); _px(img, 12, 10, skin); _px(img, 13, 10, out)
	_px(img, 10, 11, out); _px(img, 11, 11, skin); _px(img, 13, 11, skin); _px(img, 14, 11, out)

static func _draw_deer(img: Image) -> void:
	var fur := Color("#b8895a")
	var antler := Color("#8a6848")
	_rect(img, 9, 12, 6, 3, fur)
	_rect(img, 10, 10, 4, 2, fur)
	_px(img, 8, 9, antler); _px(img, 7, 8, antler)
	_px(img, 15, 9, antler); _px(img, 16, 8, antler)

static func _draw_boar(img: Image) -> void:
	var fur := Color("#5a4038")
	var tusk := Color("#e8e0d0")
	_rect(img, 8, 12, 8, 4, fur)
	_rect(img, 9, 10, 5, 2, fur)
	_px(img, 15, 13, tusk); _px(img, 16, 13, tusk)

static func _draw_sheep(img: Image) -> void:
	var wool := Color("#e8e4dc")
	var face := Color("#2a2018")
	_rect(img, 9, 10, 6, 5, wool)
	_rect(img, 11, 11, 2, 2, face)

static func _draw_cow(img: Image) -> void:
	var body := Color("#4a3828")
	var spot := Color("#e8e0d8")
	_rect(img, 8, 12, 8, 5, body)
	_rect(img, 9, 9, 5, 3, body)
	_rect(img, 11, 11, 2, 2, spot)

static func _draw_horse(img: Image) -> void:
	var fur := Color("#8a6848")
	var mane := Color("#6a5038")
	_rect(img, 8, 12, 8, 4, fur)
	_rect(img, 9, 9, 5, 3, fur)
	_px(img, 8, 8, mane); _px(img, 9, 7, mane)
	_px(img, 7, 13, fur); _px(img, 16, 13, fur)

static func _draw_dog(img: Image) -> void:
	var fur := Color("#8a6038")
	var ear := Color("#6a4a30")
	var nose := Color("#2a2018")
	_rect(img, 9, 12, 6, 3, fur)
	_rect(img, 10, 10, 4, 2, fur)
	_px(img, 9, 9, ear); _px(img, 14, 9, ear)
	_px(img, 12, 11, nose)
	_px(img, 8, 14, fur); _px(img, 15, 14, fur)

static func _draw_wheat_seed(img: Image) -> void:
	var soil := Color("#5a4028")
	var sprout := Color("#7ec850")
	var wheat := Color("#d4b038")
	_rect(img, 8, 15, 8, 2, soil)
	_px(img, 12, 14, sprout); _px(img, 12, 13, sprout)
	_px(img, 11, 10, wheat); _px(img, 12, 9, wheat); _px(img, 13, 10, wheat)

static func _draw_corn_seed(img: Image) -> void:
	var soil := Color("#5a4028")
	var stalk := Color("#5cb848")
	var cob := Color("#f0d040")
	_rect(img, 8, 15, 8, 2, soil)
	_px(img, 12, 14, stalk); _px(img, 12, 13, stalk); _px(img, 12, 12, stalk)
	_px(img, 13, 11, cob); _px(img, 13, 10, cob)

static func _draw_carrot_seed(img: Image) -> void:
	var soil := Color("#5a4028")
	var leaf := Color("#4aaa40")
	var root := Color("#e07020")
	_rect(img, 8, 15, 8, 2, soil)
	_px(img, 11, 13, leaf); _px(img, 13, 13, leaf)
	_rect(img, 11, 14, 2, 3, root)

static func _draw_animal(img: Image) -> void:
	var fur := Color("#8b5a2b")
	var eye := Color("#1a1008")
	_rect(img, 8, 10, 8, 5, fur)
	_px(img, 7, 12, fur); _px(img, 16, 12, fur)
	_px(img, 9, 11, eye); _px(img, 14, 11, eye)
	_px(img, 7, 13, fur); _px(img, 6, 12, fur)
	_px(img, 17, 13, fur); _px(img, 18, 12, fur)

static func _draw_food(img: Image) -> void:
	var red := Color("#cc3333")
	var green := Color("#44aa44")
	_px(img, 12, 6, green)
	_px(img, 11, 7, red); _px(img, 12, 7, red); _px(img, 13, 7, red)
	_px(img, 10, 8, red); _px(img, 11, 8, red); _px(img, 12, 8, red); _px(img, 13, 8, red); _px(img, 14, 8, red)
	_px(img, 10, 9, red); _px(img, 11, 9, red); _px(img, 12, 9, red); _px(img, 13, 9, red); _px(img, 14, 9, red)
	_px(img, 11, 10, red); _px(img, 12, 10, red); _px(img, 13, 10, red)
	_px(img, 12, 11, red)

static func _draw_tree(img: Image) -> void:
	var trunk := Color("#6b4226")
	var leaf := Color("#3a9a3a")
	var dark := Color("#2a7a2a")
	_rect(img, 11, 14, 2, 5, trunk)
	_px(img, 10, 12, dark); _px(img, 11, 11, leaf); _px(img, 12, 11, leaf); _px(img, 13, 12, dark)
	_px(img, 9, 10, dark); _px(img, 10, 10, leaf); _px(img, 11, 10, leaf); _px(img, 12, 10, leaf); _px(img, 13, 10, leaf); _px(img, 14, 10, dark)
	_px(img, 10, 9, leaf); _px(img, 11, 9, leaf); _px(img, 12, 9, leaf); _px(img, 13, 9, leaf)
	_px(img, 11, 8, dark); _px(img, 12, 8, dark)

static func _draw_item(img: Image) -> void:
	var gold := Color("#e8c048")
	var dark := Color("#8a6820")
	_rect(img, 8, 10, 8, 6, dark)
	_rect(img, 9, 9, 6, 1, gold)
	_px(img, 10, 11, gold); _px(img, 13, 11, gold)
	_px(img, 11, 12, gold); _px(img, 12, 12, gold)

static func _draw_hut(img: Image) -> void:
	var wall := Color("#8b6848")
	var roof := Color("#a04030")
	_rect(img, 9, 12, 6, 5, wall)
	_px(img, 8, 11, roof); _px(img, 9, 10, roof); _px(img, 10, 9, roof); _px(img, 11, 8, roof)
	_px(img, 12, 8, roof); _px(img, 13, 9, roof); _px(img, 14, 10, roof); _px(img, 15, 11, roof)
	_px(img, 11, 14, Color("#2a1a10"))

static func _draw_farm(img: Image) -> void:
	var wheat := Color("#d4a830")
	var green := Color("#5a9a3a")
	_rect(img, 8, 14, 8, 3, green)
	for x in [9, 11, 13, 15]:
		_px(img, x, 8, wheat); _px(img, x, 9, wheat); _px(img, x, 10, wheat)
		_px(img, x - 1, 11, wheat); _px(img, x, 11, wheat)

static func _draw_granary(img: Image) -> void:
	var wall := Color("#9a7a50")
	var roof := Color("#6b4a30")
	_rect(img, 8, 11, 8, 6, wall)
	_rect(img, 7, 9, 10, 2, roof)
	_rect(img, 9, 13, 2, 4, Color("#4a3018"))
	_rect(img, 13, 13, 2, 4, Color("#4a3018"))

static func _draw_dock(img: Image) -> void:
	var wood := Color("#5a7088")
	var plank := Color("#6a8098")
	_rect(img, 6, 14, 12, 3, wood)
	_rect(img, 7, 11, 10, 3, plank)
	_rect(img, 10, 8, 4, 3, Color("#4a6078"))

static func _draw_boatyard_icon(img: Image) -> void:
	var wood := Color("#8a6848")
	_rect(img, 7, 12, 10, 5, wood)
	_rect(img, 8, 9, 8, 3, Color("#6a5038"))
	_rect(img, 11, 13, 2, 3, Color("#4a3018"))

static func _draw_workshop_icon(img: Image) -> void:
	_rect(img, 7, 12, 10, 6, Color("#6a5040"))
	_rect(img, 8, 9, 8, 3, Color("#5a4030"))
	_rect(img, 10, 13, 2, 4, Color("#4a3018"))

static func _draw_tower_icon(img: Image) -> void:
	_rect(img, 10, 8, 4, 10, Color("#9a9a98"))
	_rect(img, 9, 7, 6, 2, Color("#7a7a78"))
	_rect(img, 11, 10, 2, 2, Color("#4a6078"))

static func _draw_market_icon(img: Image) -> void:
	_rect(img, 6, 12, 12, 5, Color("#9a7848"))
	_rect(img, 7, 9, 10, 3, Color("#6b4a30"))
	_rect(img, 8, 13, 3, 3, Color("#4a3018"))
	_rect(img, 13, 13, 3, 3, Color("#4a3018"))

static func _draw_home(img: Image) -> void:
	var gold := Color("#e8c048")
	var dark := Color("#5c4030")
	_rect(img, 9, 9, 6, 6, dark)
	_rect(img, 10, 10, 4, 4, Color("#3a2818"))
	_px(img, 11, 11, gold); _px(img, 12, 11, gold)
	_px(img, 11, 12, gold); _px(img, 12, 12, gold)

static func _draw_terrain_tab(img: Image) -> void:
	var g := Color("#5cb85c")
	var b := Color("#8b5a2b")
	_rect(img, 6, 14, 12, 3, b)
	_px(img, 8, 12, g); _px(img, 9, 11, g); _px(img, 10, 10, g); _px(img, 11, 9, g)
	_px(img, 12, 8, g); _px(img, 13, 9, g); _px(img, 14, 10, g); _px(img, 15, 11, g); _px(img, 16, 12, g)

static func _draw_life_tab(img: Image) -> void:
	var skin := Color("#f0d0a0")
	var heart := Color("#cc4444")
	_px(img, 12, 6, heart); _px(img, 11, 7, heart); _px(img, 12, 7, heart); _px(img, 13, 7, heart)
	_px(img, 10, 8, heart); _px(img, 11, 8, heart); _px(img, 12, 8, heart); _px(img, 13, 8, heart); _px(img, 14, 8, heart)
	_px(img, 11, 9, heart); _px(img, 12, 9, heart); _px(img, 13, 9, heart)
	_px(img, 12, 10, heart)
	_px(img, 12, 13, skin); _px(img, 11, 14, skin); _px(img, 12, 14, skin); _px(img, 13, 14, skin)

static func _draw_build_tab(img: Image) -> void:
	_draw_hut(img)

static func _draw_pause(img: Image) -> void:
	var c := Color("#f0e4c8")
	_rect(img, 9, 7, 2, 10, c)
	_rect(img, 13, 7, 2, 10, c)

static func _draw_play(img: Image) -> void:
	var c := Color("#f0e4c8")
	_px(img, 10, 7, c); _px(img, 11, 7, c); _px(img, 12, 8, c)
	_px(img, 10, 8, c); _px(img, 11, 8, c); _px(img, 12, 9, c); _px(img, 13, 9, c)
	_px(img, 10, 9, c); _px(img, 11, 9, c); _px(img, 12, 10, c); _px(img, 13, 10, c)
	_px(img, 10, 10, c); _px(img, 11, 10, c); _px(img, 12, 11, c); _px(img, 13, 11, c)
	_px(img, 10, 11, c); _px(img, 11, 11, c); _px(img, 12, 12, c)
	_px(img, 10, 12, c); _px(img, 11, 12, c); _px(img, 12, 13, c)
	_px(img, 10, 13, c); _px(img, 11, 13, c); _px(img, 12, 14, c)
	_px(img, 10, 14, c); _px(img, 11, 14, c); _px(img, 12, 15, c)
	_px(img, 10, 15, c); _px(img, 11, 15, c)

static func _draw_hourglass(img: Image) -> void:
	var c := Color("#e8c048")
	_rect(img, 9, 6, 6, 2, c)
	_rect(img, 9, 16, 6, 2, c)
	_px(img, 10, 8, c); _px(img, 15, 8, c)
	_px(img, 11, 9, c); _px(img, 14, 9, c)
	_px(img, 12, 10, c); _px(img, 13, 10, c)
	_px(img, 12, 11, c); _px(img, 13, 11, c)
	_px(img, 11, 12, c); _px(img, 14, 12, c)
	_px(img, 10, 13, c); _px(img, 15, 13, c)

static func _draw_save(img: Image) -> void:
	var c := Color("#f0e4c8")
	_rect(img, 8, 6, 8, 12, c)
	_rect(img, 9, 7, 6, 3, Color("#3a2818"))
	_rect(img, 11, 10, 2, 5, Color("#5c4030"))

static func _draw_load(img: Image) -> void:
	var c := Color("#f0e4c8")
	_rect(img, 8, 6, 8, 12, c)
	_rect(img, 9, 7, 6, 2, Color("#3a2818"))
	_rect(img, 10, 9, 4, 7, Color("#5c4030"))
	_px(img, 12, 11, c)

static func _draw_scroll(img: Image) -> void:
	var p := Color("#f0e4c8")
	var ink := Color("#3a2818")
	_rect(img, 8, 7, 8, 10, p)
	_rect(img, 7, 8, 1, 8, Color("#c8a870"))
	_rect(img, 16, 8, 1, 8, Color("#c8a870"))
	_rect(img, 10, 10, 4, 1, ink)
	_rect(img, 10, 12, 5, 1, ink)
	_rect(img, 10, 14, 3, 1, ink)

static func _draw_diplomacy(img: Image) -> void:
	var gold := Color("#e8c048")
	var cream := Color("#f0e4c8")
	_rect(img, 6, 11, 5, 2, cream)
	_rect(img, 13, 11, 5, 2, cream)
	_px(img, 11, 10, gold); _px(img, 12, 10, gold)
	_px(img, 11, 11, gold); _px(img, 12, 11, gold)
	_px(img, 11, 12, gold); _px(img, 12, 12, gold)
	_px(img, 11, 13, gold); _px(img, 12, 13, gold)

static func _draw_editor(img: Image) -> void:
	var gear := Color("#c8c8c8")
	var hole := Color("#3a2818")
	_px(img, 12, 7, gear); _px(img, 11, 8, gear); _px(img, 13, 8, gear)
	_px(img, 10, 9, gear); _px(img, 14, 9, gear)
	_px(img, 10, 10, gear); _px(img, 11, 10, hole); _px(img, 12, 10, hole); _px(img, 13, 10, gear); _px(img, 14, 10, gear)
	_px(img, 10, 11, gear); _px(img, 11, 11, hole); _px(img, 12, 11, hole); _px(img, 13, 11, gear); _px(img, 14, 11, gear)
	_px(img, 10, 12, gear); _px(img, 14, 12, gear)
	_px(img, 11, 13, gear); _px(img, 12, 13, gear); _px(img, 13, 13, gear)
	_px(img, 12, 14, gear)

static func _draw_auto(img: Image) -> void:
	var gold := Color("#e8c048")
	var dark := Color("#3a2818")
	_px(img, 12, 6, gold)
	_px(img, 11, 7, gold); _px(img, 12, 7, gold); _px(img, 13, 7, gold)
	_px(img, 10, 8, gold); _px(img, 11, 8, gold); _px(img, 12, 8, dark); _px(img, 13, 8, gold); _px(img, 14, 8, gold)
	_px(img, 10, 9, gold); _px(img, 11, 9, dark); _px(img, 12, 9, dark); _px(img, 13, 9, dark); _px(img, 14, 9, gold)
	_px(img, 10, 10, gold); _px(img, 11, 10, dark); _px(img, 12, 10, dark); _px(img, 13, 10, dark); _px(img, 14, 10, gold)
	_px(img, 11, 11, gold); _px(img, 12, 11, gold); _px(img, 13, 11, gold)
	_px(img, 12, 12, gold); _px(img, 11, 13, gold); _px(img, 12, 13, gold); _px(img, 13, 13, gold)
	_px(img, 10, 14, gold); _px(img, 11, 14, gold); _px(img, 12, 14, gold); _px(img, 13, 14, gold); _px(img, 14, 14, gold)

static func _draw_inspect(img: Image) -> void:
	var glass := Color("#7ec8f0")
	var handle := Color("#8b6848")
	_px(img, 14, 8, glass); _px(img, 13, 9, glass); _px(img, 14, 9, glass); _px(img, 15, 9, glass)
	_px(img, 12, 10, glass); _px(img, 13, 10, glass); _px(img, 14, 10, glass); _px(img, 15, 10, glass); _px(img, 16, 10, glass)
	_px(img, 12, 11, glass); _px(img, 13, 11, Color("#ffffff")); _px(img, 14, 11, glass); _px(img, 15, 11, glass); _px(img, 16, 11, glass)
	_px(img, 12, 12, glass); _px(img, 13, 12, glass); _px(img, 14, 12, glass); _px(img, 15, 12, glass); _px(img, 16, 12, glass)
	_px(img, 13, 13, glass); _px(img, 14, 13, glass); _px(img, 15, 13, glass)
	_rect(img, 14, 14, 2, 4, handle)

static func _draw_unknown(img: Image) -> void:
	var c := Color("#888888")
	_px(img, 11, 8, c); _px(img, 13, 8, c)
	_px(img, 10, 14, c); _px(img, 11, 15, c); _px(img, 12, 15, c); _px(img, 13, 15, c); _px(img, 14, 14, c)
