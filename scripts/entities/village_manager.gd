class_name VillageManager
extends Node

var villages: Dictionary = {}
var next_village_id: int = 0
var spawn_manager: Node2D

class Village:
	var id: int = -1
	var name: String = ""
	var center: Vector2 = Vector2.ZERO
	var member_ids: Array = []
	var stockpile: Dictionary = {"food": 0, "wood": 0}
	var building_ids: Array = []

	func to_dict() -> Dictionary:
		return {
			"id": id,
			"name": name,
			"center": {"x": center.x, "y": center.y},
			"member_ids": member_ids,
			"stockpile": stockpile,
			"building_ids": building_ids,
		}

	func from_dict(data: Dictionary) -> void:
		id = data.get("id", -1)
		name = data.get("name", "")
		var c: Dictionary = data.get("center", {})
		center = Vector2(c.get("x", 0), c.get("y", 0))
		member_ids = data.get("member_ids", [])
		stockpile = data.get("stockpile", {"food": 0, "wood": 0})
		building_ids = data.get("building_ids", [])

func set_spawn_manager(sm: Node2D) -> void:
	spawn_manager = sm

func create_village(center: Vector2, founder_name: String = "") -> Village:
	var village := Village.new()
	village.id = next_village_id
	next_village_id += 1
	village.name = founder_name + "'s Village" if founder_name != "" else "Village %d" % village.id
	village.center = center
	villages[village.id] = village
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		chronicle.log_village_founded(village.name, center)
	return village

func get_nearest_village_id(pos: Vector2) -> int:
	var best_id := -1
	var best_dist := INF
	for id in villages:
		var village: Village = villages[id]
		var dist := pos.distance_to(village.center)
		if dist < best_dist:
			best_dist = dist
			best_id = id
	return best_id

func add_member(village_id: int, entity_id: int) -> void:
	if not villages.has(village_id):
		return
	if entity_id not in villages[village_id].member_ids:
		villages[village_id].member_ids.append(entity_id)

func add_building(village_id: int, building_id: int) -> void:
	if not villages.has(village_id):
		return
	if building_id not in villages[village_id].building_ids:
		villages[village_id].building_ids.append(building_id)

func get_resource_capacity(village_id: int, resource: String) -> int:
	if not villages.has(village_id):
		return 0
	if resource != "food":
		return 99999
	var cap: int = GameConfig.BASE_FOOD_STORAGE
	if spawn_manager == null:
		return cap
	var entity_map: Dictionary = spawn_manager.get_entities()
	for id in entity_map:
		var entity: SimEntity = entity_map[id]
		if entity.is_building() and entity.building_type == "granary" and entity.completed:
			if entity.village_id == village_id:
				cap += entity.storage_capacity
	return cap

func deposit(village_id: int, resource: String, amount: int) -> int:
	if not villages.has(village_id) or amount <= 0:
		return 0
	if not villages[village_id].stockpile.has(resource):
		villages[village_id].stockpile[resource] = 0
	var current: int = maxi(0, int(villages[village_id].stockpile[resource]))
	var cap: int = get_resource_capacity(village_id, resource)
	var space: int = maxi(0, cap - current)
	var added: int = mini(amount, space)
	villages[village_id].stockpile[resource] = current + added
	return added

func withdraw(village_id: int, resource: String, amount: int) -> int:
	if not villages.has(village_id):
		return 0
	var available: int = maxi(0, int(villages[village_id].stockpile.get(resource, 0)))
	var taken := mini(available, amount)
	villages[village_id].stockpile[resource] = available - taken
	return taken

func remove_member(village_id: int, entity_id: int) -> void:
	if villages.has(village_id):
		villages[village_id].member_ids.erase(entity_id)

func get_village(village_id: int) -> Village:
	if villages.has(village_id):
		return villages[village_id]
	return null

func assign_job(village_id: int, entity_id: int, job: String, sm: Node) -> void:
	if not villages.has(village_id):
		return
	var entities: Dictionary = sm.get_entities()
	if not entities.has(entity_id):
		return
	var entity: SimEntity = entities[entity_id]
	entity.job = job
	entity.village_id = village_id
	add_member(village_id, entity_id)

func serialize() -> Dictionary:
	var village_list: Array = []
	for id in villages:
		village_list.append(villages[id].to_dict())
	return {
		"next_village_id": next_village_id,
		"villages": village_list,
	}

func deserialize(data: Dictionary) -> void:
	villages.clear()
	next_village_id = data.get("next_village_id", 0)
	for entry in data.get("villages", []):
		var village := Village.new()
		village.from_dict(entry)
		villages[village.id] = village
