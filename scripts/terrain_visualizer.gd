extends TileMapLayer

const SOURCE_ID := 0
const ATLAS_COORDS := Vector2i.ZERO
const ALT_DEAD := 1
const ALT_DRY := 3
const ALT_MOIST := 4
const ALT_FERTILE := 5
const ALT_THRIVING := 6

@export var update_on_cell_changed: bool = true

func _ready() -> void:
	if update_on_cell_changed and not TerrainManager.cell_changed.is_connected(_on_cell_changed):
		TerrainManager.cell_changed.connect(_on_cell_changed)
	_refresh_all_cells()

func _exit_tree() -> void:
	if TerrainManager.cell_changed.is_connected(_on_cell_changed):
		TerrainManager.cell_changed.disconnect(_on_cell_changed)

func _on_cell_changed(pos: Vector2i, cell) -> void:
	_update_cell_visual(pos, cell)

func _refresh_all_cells() -> void:
	for pos in TerrainManager.get_all_cells().keys():
		_update_cell_visual(pos, TerrainManager.get_cell(pos))

func _update_cell_visual(pos: Vector2i, cell) -> void:
	if tile_set == null or cell == null:
		return
	
	set_cell(pos, SOURCE_ID, ATLAS_COORDS, _get_alternative_for_cell(cell))

func _get_alternative_for_cell(cell) -> int:
	if cell.life >= 0.55:
		return ALT_THRIVING
	if cell.fertility >= 0.25:
		return ALT_FERTILE
	if cell.humidity >= 0.5:
		return ALT_MOIST
	if cell.humidity > 0.05:
		return ALT_DRY
	return ALT_DEAD
