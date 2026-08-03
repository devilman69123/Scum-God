class_name TerraformTool
extends GodTool

enum Mode { RAISE, LOWER, MOISTURE, TEMPERATURE }

var mode: Mode = Mode.RAISE

func _init(tool_mode: Mode = Mode.RAISE) -> void:
	mode = tool_mode
	match mode:
		Mode.RAISE:
			name = "Raise Land"
		Mode.LOWER:
			name = "Lower Land"
		Mode.MOISTURE:
			name = "Add Moisture"
		Mode.TEMPERATURE:
			name = "Add Heat"

func apply(world_manager: Node2D, world_x: int, world_y: int, radius: float, strength: float) -> void:
	match mode:
		Mode.RAISE:
			world_manager.apply_brush(world_x, world_y, radius, strength, world_manager.raise_land)
		Mode.LOWER:
			world_manager.apply_brush(world_x, world_y, radius, strength, world_manager.lower_land)
		Mode.MOISTURE:
			world_manager.apply_brush(world_x, world_y, radius, strength, world_manager.add_moisture)
		Mode.TEMPERATURE:
			world_manager.apply_brush(world_x, world_y, radius, strength, world_manager.add_temperature)
