extends Node2D

@export var tile_size: int = 32
@export var valid_color: Color = Color(0.2, 1.0, 0.2, 0.75)
@export var invalid_color: Color = Color(1.0, 0.2, 0.2, 0.75)

var current_cell: Vector2i = Vector2i.ZERO
var is_valid: bool = true
var _flash_tween: Tween
var _player
var _preview_sprite: Sprite2D

func _ready() -> void:
	z_index = 5
	_preview_sprite = Sprite2D.new()
	_preview_sprite.name = "PreviewSprite"
	_preview_sprite.centered = true
	_preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_sprite.modulate = Color(1.0, 1.0, 1.0, 0.45)
	add_child(_preview_sprite)
	
	_player = get_parent().get_node_or_null("Player")
	if _player and _player.has_signal("tool_equipped"):
		_player.tool_equipped.connect(_on_tool_equipped)

func _process(_delta: float) -> void:
	current_cell = GridManager.world_to_grid(get_global_mouse_position())
	global_position = GridManager.grid_to_world(current_cell)
	_update_validity()
	_update_preview()
	queue_redraw()

func _draw() -> void:
	var rect = Rect2(Vector2(-tile_size / 2.0, -tile_size / 2.0), Vector2(tile_size, tile_size))
	draw_rect(rect, valid_color if is_valid else invalid_color, false, 2.0)

func set_valid(value: bool) -> void:
	is_valid = value
	queue_redraw()

func flash_red() -> void:
	_flash(Color(1.0, 0.1, 0.1, 1.0))

func flash_green() -> void:
	_flash(Color(0.1, 1.0, 0.1, 1.0))

func _flash(color: Color) -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	modulate = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "modulate", Color.WHITE, 0.25)

func _update_validity() -> void:
	var tool = _player.get_equipped_tool() if _player and _player.has_method("get_equipped_tool") else null
	if tool and tool is PlaceableItem and tool.has_method("can_place"):
		is_valid = tool.can_place(_player, current_cell)
	else:
		is_valid = TerrainManager.is_valid_cell(current_cell)

func _update_preview() -> void:
	if not _preview_sprite:
		return
	
	var tool = _player.get_equipped_tool() if _player and _player.has_method("get_equipped_tool") else null
	if tool and tool is PlaceableItem:
		var texture = tool.world_sprite if tool.world_sprite else tool.icon
		_preview_sprite.texture = texture
		_preview_sprite.visible = texture != null
		_preview_sprite.modulate = Color(0.6, 1.0, 0.6, 0.45) if is_valid else Color(1.0, 0.35, 0.35, 0.45)
	else:
		_preview_sprite.visible = false

func _on_tool_equipped(_tool) -> void:
	_update_preview()
