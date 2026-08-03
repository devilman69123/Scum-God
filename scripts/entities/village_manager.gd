class_name VillageManager
extends Node

var villages: Dictionary = {}
var next_village_id: int = 0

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

func create_village(center: Vector2, founder_name: String = "") -> Village:
	var village := Village.new()
	village.id = next_village_id
	next_village_id += 1
	village.name = founder_name + "'s Village" if founder_name != "" else "Village %d" % village.id
	village.center = center
	villages[village.id] = village
	ChronicleManager.log_village_founded(village.name, center)
	return village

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

func deposit(village_id: int, resource: String, amount: int) -> void:
	if not villages.has(village_id):
		return
	if not villages[village_id].stockpile.has(resource):
		villages[village_id].stockpile[resource] = 0
	villages[village_id].stockpile[resource] += amount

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

func assign_job(village_id: int, entity_id: int, job: String, spawn_manager: Node) -> void:
	if not villages.has(village_id):
		return
	var entities: Dictionary = spawn_manager.get_entities()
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
