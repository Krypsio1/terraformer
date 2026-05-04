extends Node

const TILE_SIZE: int = 32

var occupied_cells: Dictionary = {}

func world_to_grid(world_pos: Vector2) -> Vector2i:
	return Vector2i(floor(world_pos.x / TILE_SIZE), floor(world_pos.y / TILE_SIZE))

func grid_to_world(grid_pos: Vector2i) -> Vector2:
	return Vector2(grid_pos.x * TILE_SIZE + TILE_SIZE / 2.0, grid_pos.y * TILE_SIZE + TILE_SIZE / 2.0)

func is_cell_free(grid_pos: Vector2i) -> bool:
	return not occupied_cells.has(grid_pos)

func occupy_cell(grid_pos: Vector2i, occupant = true) -> void:
	occupied_cells[grid_pos] = occupant

func free_cell(grid_pos: Vector2i) -> void:
	occupied_cells.erase(grid_pos)

func get_occupant(grid_pos: Vector2i):
	return occupied_cells.get(grid_pos, null)

func clear() -> void:
	occupied_cells.clear()
