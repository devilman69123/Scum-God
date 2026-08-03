extends Node

var dynasties: Dictionary = {}
var next_dynasty_id: int = 0

func create_dynasty(village_id: int, founder_name: String) -> int:
	var surname: String = founder_name.split(" ")[0] if founder_name != "" else "Unknown"
	var dynasty_name: String = "%s Dynasty" % surname
	var dynasty_id := next_dynasty_id
	next_dynasty_id += 1
	dynasties[dynasty_id] = {
		"name": dynasty_name,
		"village_id": village_id,
		"founder_name": founder_name,
	}
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		chronicle.log_dynasty_founded(dynasty_name, founder_name)
	return dynasty_id

func get_dynasty_name(dynasty_id: int) -> String:
	if dynasties.has(dynasty_id):
		return dynasties[dynasty_id].get("name", "")
	return ""

func assign_human(entity: SimEntity, village_manager: VillageManager) -> void:
	if not entity.is_human() or entity.village_id < 0 or village_manager == null:
		return
	if entity.dynasty_id >= 0:
		return
	var majority_id := _majority_dynasty_in_village(entity.village_id, village_manager)
	if majority_id >= 0 and randf() < 0.65:
		entity.dynasty_id = majority_id
	else:
		entity.dynasty_id = create_dynasty(entity.village_id, entity.display_name)

func leader_score(entity: SimEntity, ruling_dynasty_id: int) -> float:
	var score: float = entity.health
	if ruling_dynasty_id >= 0 and entity.dynasty_id == ruling_dynasty_id:
		score += 25.0
	return score

func _majority_dynasty_in_village(village_id: int, village_manager: VillageManager) -> int:
	if not village_manager.villages.has(village_id) or village_manager.spawn_manager == null:
		return -1
	var counts: Dictionary = {}
	for member_id in village_manager.villages[village_id].member_ids:
		if not village_manager.spawn_manager.get_entities().has(member_id):
			continue
		var member: SimEntity = village_manager.spawn_manager.get_entities()[member_id]
		if member.is_human() and member.alive and member.dynasty_id >= 0:
			counts[member.dynasty_id] = int(counts.get(member.dynasty_id, 0)) + 1
	var best_id := -1
	var best_count := 0
	for dynasty_id in counts:
		if counts[dynasty_id] > best_count:
			best_count = counts[dynasty_id]
			best_id = dynasty_id
	return best_id

func serialize() -> Dictionary:
	return {
		"next_dynasty_id": next_dynasty_id,
		"dynasties": dynasties.duplicate(true),
	}

func deserialize(data: Dictionary) -> void:
	next_dynasty_id = data.get("next_dynasty_id", 0)
	dynasties = data.get("dynasties", {}).duplicate(true)
