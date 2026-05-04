extends TileMapLayer

@export var world_width: int = 120
@export var world_height: int = 80

func _ready() -> void:
	generate_ground()

func generate_ground() -> void:
	clear()
	if tile_set == null:
		return
	for y in range(world_height):
		for x in range(world_width):
			set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
