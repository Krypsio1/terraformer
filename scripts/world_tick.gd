extends Node

signal tick_completed

@export var tick_interval: float = 1.0
@export var fertility_spread_threshold: float = 0.5
@export var fertility_spread_amount: float = 0.25
@export var life_spread_rate: float = 0.005
@export var debug_print_every_ticks: int = 10

var _timer: Timer
var _tick_count: int = 0

func _ready() -> void:
	if not TerrainManager.cell_changed.is_connected(_on_terrain_cell_changed):
		TerrainManager.cell_changed.connect(_on_terrain_cell_changed)
	_timer = Timer.new()
	_timer.wait_time = tick_interval
	_timer.one_shot = false
	_timer.timeout.connect(_on_tick)
	add_child(_timer)
	_timer.start()

func _exit_tree() -> void:
	if TerrainManager.cell_changed.is_connected(_on_terrain_cell_changed):
		TerrainManager.cell_changed.disconnect(_on_terrain_cell_changed)

func _on_tick() -> void:
	_tick_count += 1
	_spread_fertility()
	_spread_life()
	tick_completed.emit()
	if debug_print_every_ticks > 0 and _tick_count % debug_print_every_ticks == 0:
		_print_stats()

func _spread_fertility() -> void:
	var cells = TerrainManager.get_all_cells()
	var pending: Dictionary = {}
	
	for pos in cells.keys():
		_collect_fertility_spread_from(pos, pending)
	
	for pos in pending.keys():
		TerrainManager.set_fertility(pos, pending[pos])

func _on_terrain_cell_changed(pos: Vector2i, cell) -> void:
	if cell == null or cell.fertility < fertility_spread_threshold:
		return
	var pending: Dictionary = {}
	_collect_fertility_spread_from(pos, pending)
	for target_pos in pending.keys():
		TerrainManager.set_fertility(target_pos, pending[target_pos])

func _collect_fertility_spread_from(pos: Vector2i, pending: Dictionary) -> void:
	var source = TerrainManager.get_cell(pos)
	if source == null or source.fertility < fertility_spread_threshold:
		return
	
	for neighbor_pos in _get_neighbors_8(pos):
		var neighbor = TerrainManager.get_cell(neighbor_pos)
		if neighbor == null:
			continue
		if neighbor.fertility >= fertility_spread_threshold:
			continue
		
		if neighbor.fertility < fertility_spread_amount:
			pending[neighbor_pos] = max(pending.get(neighbor_pos, neighbor.fertility), fertility_spread_amount)

func _spread_life() -> void:
	var cells = TerrainManager.get_all_cells()
	var pending: Dictionary = {}
	
	for pos in cells.keys():
		var source = cells[pos]
		if source.life <= 0.01:
			continue
		
		for neighbor_pos in _get_neighbors_4(pos):
			var neighbor = TerrainManager.get_cell(neighbor_pos)
			if neighbor == null:
				continue
			if neighbor.humidity < 0.3 or neighbor.fertility < 0.3:
				continue
			if source.life - neighbor.life <= 0.05:
				continue
			
			var new_life = min(1.0, neighbor.life + life_spread_rate)
			pending[neighbor_pos] = max(pending.get(neighbor_pos, neighbor.life), new_life)
	
	for pos in pending.keys():
		TerrainManager.set_life(pos, pending[pos])

func _get_neighbors_4(pos: Vector2i) -> Array[Vector2i]:
	return [
		pos + Vector2i(1, 0),
		pos + Vector2i(-1, 0),
		pos + Vector2i(0, 1),
		pos + Vector2i(0, -1)
	]

func _get_neighbors_8(pos: Vector2i) -> Array[Vector2i]:
	return [
		pos + Vector2i(1, 0),
		pos + Vector2i(-1, 0),
		pos + Vector2i(0, 1),
		pos + Vector2i(0, -1),
		pos + Vector2i(1, 1),
		pos + Vector2i(1, -1),
		pos + Vector2i(-1, 1),
		pos + Vector2i(-1, -1)
	]

func _print_stats() -> void:
	var cells = TerrainManager.get_all_cells()
	if cells.is_empty():
		return
	
	var total_humidity := 0.0
	var alive := 0
	var dead := 0
	var fertile := 0
	
	for cell in cells.values():
		total_humidity += cell.humidity
		if cell.life >= 0.6:
			alive += 1
		elif cell.fertility >= 0.5:
			fertile += 1
		else:
			dead += 1
	
	var avg_humidity = total_humidity / float(cells.size())
	print("WorldTick: Avg H %.1f%% | Alive: %d | Fertile: %d | Dead: %d" % [avg_humidity * 100.0, alive, fertile, dead])
