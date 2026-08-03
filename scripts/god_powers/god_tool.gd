class_name GodTool
extends RefCounted

var name: String = "Tool"
var icon: String = ""
var active: bool = false

func apply(world_manager: Node2D, world_x: int, world_y: int, radius: float, strength: float) -> void:
	pass

func get_cursor_text() -> String:
	return name
