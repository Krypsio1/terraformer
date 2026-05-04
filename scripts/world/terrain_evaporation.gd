extends Node

@export var humidity_evaporation_per_hour: float = 0.02

func _ready() -> void:
	GameTime.hour_passed.connect(_on_hour_passed)

func _exit_tree() -> void:
	if GameTime.hour_passed.is_connected(_on_hour_passed):
		GameTime.hour_passed.disconnect(_on_hour_passed)

func _on_hour_passed(_hour: int) -> void:
	var cells = TerrainManager.get_all_cells()
	for cell_pos in cells.keys():
		if _has_plant_on(cell_pos):
			continue
		
		var cell = cells[cell_pos]
		if cell.humidity > 0.0:
			TerrainManager.set_humidity(
				cell_pos,
				max(0.0, cell.humidity - humidity_evaporation_per_hour)
			)

func _has_plant_on(grid_pos: Vector2i) -> bool:
	for plant in get_tree().get_nodes_in_group("plants"):
		if not is_instance_valid(plant):
			continue
		if plant.get("grid_pos") == grid_pos:
			return true
	return false
