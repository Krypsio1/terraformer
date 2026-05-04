extends CanvasLayer

@onready var info_label: RichTextLabel = get_node_or_null("Panel/MarginContainer/VBoxContainer/InfoLabel")

var _current_cell: Vector2i = Vector2i(999999, 999999)

func _ready() -> void:
	var panel: Control = get_node_or_null("Panel")
	if panel:
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not TerrainManager.cell_changed.is_connected(_on_cell_changed):
		TerrainManager.cell_changed.connect(_on_cell_changed)

func _exit_tree() -> void:
	if TerrainManager.cell_changed.is_connected(_on_cell_changed):
		TerrainManager.cell_changed.disconnect(_on_cell_changed)

func _process(_delta: float) -> void:
	_current_cell = GridManager.world_to_grid(_get_mouse_world_position())
	_refresh_current_cell()

func _on_cell_changed(pos: Vector2i, _cell) -> void:
	if pos == _current_cell:
		_refresh_current_cell()

func _refresh_current_cell() -> void:
	var cell = TerrainManager.get_cell(_current_cell)
	if cell == null:
		clear_info()
	else:
		update_cell_info(_current_cell, cell)

func update_cell_info(pos: Vector2i, cell) -> void:
	if not info_label or not cell:
		return
	
	info_label.text = "[b]Position:[/b] (%d, %d)\n[b]Etat:[/b] %s\n\nHumidite: %d%%\nFertilite: %d%%\nVie: %d%%" % [
		pos.x,
		pos.y,
		cell.get_state_label().to_upper(),
		roundi(cell.humidity * 100.0),
		roundi(cell.fertility * 100.0),
		roundi(cell.life * 100.0)
	]

func clear_info() -> void:
	if info_label:
		info_label.text = "Survolez une case"

func _get_mouse_world_position() -> Vector2:
	var camera = get_viewport().get_camera_2d()
	if camera:
		return camera.get_global_mouse_position()
	return get_viewport().get_mouse_position()
