extends Node

signal cell_changed(pos: Vector2i, cell: TerrainCell)

var width: int = 0
var height: int = 0
var cells: Dictionary = {}

func initialize_map(map_width: int, map_height: int) -> void:
	width = map_width
	height = map_height
	cells.clear()
	for y in range(height):
		for x in range(width):
			cells[Vector2i(x, y)] = TerrainCell.new()

func is_valid_cell(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < width and pos.y < height

func get_cell(pos: Vector2i):
	if not cells.has(pos):
		return null
	return cells[pos]

func get_all_cells() -> Dictionary:
	return cells

func set_humidity(pos: Vector2i, value: float) -> void:
	var cell = get_cell(pos)
	if not cell:
		return
	cell.humidity = clamp(value, 0.0, 1.0)
	cell_changed.emit(pos, cell)

func add_humidity(pos: Vector2i, amount: float) -> void:
	var cell = get_cell(pos)
	if cell:
		set_humidity(pos, cell.humidity + amount)

func set_fertility(pos: Vector2i, value: float) -> void:
	var cell = get_cell(pos)
	if not cell:
		return
	cell.fertility = clamp(value, 0.0, 1.0)
	cell_changed.emit(pos, cell)

func add_fertility(pos: Vector2i, amount: float) -> void:
	var cell = get_cell(pos)
	if cell:
		set_fertility(pos, cell.fertility + amount)

func set_life(pos: Vector2i, value: float) -> void:
	var cell = get_cell(pos)
	if not cell:
		return
	cell.life = clamp(value, 0.0, 1.0)
	cell_changed.emit(pos, cell)

func add_life(pos: Vector2i, amount: float) -> void:
	var cell = get_cell(pos)
	if cell:
		set_life(pos, cell.life + amount)

func set_obstacle(pos: Vector2i, has_obstacle: bool) -> void:
	var cell = get_cell(pos)
	if not cell:
		return
	cell.has_obstacle = has_obstacle
	cell_changed.emit(pos, cell)
