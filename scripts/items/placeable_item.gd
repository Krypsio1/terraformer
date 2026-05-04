class_name PlaceableItem extends ToolItem

@export var world_scene: PackedScene
@export var place_stamina_cost: float = 3.0

func can_place(player, target_cell: Vector2i) -> bool:
	if world_scene == null:
		return false
	if not GridManager.is_cell_free(target_cell):
		return false
	var cell = TerrainManager.get_cell(target_cell)
	if cell and cell.has_obstacle:
		return false
	if player and player.stamina < place_stamina_cost:
		return false
	return true

func place(player, target_cell: Vector2i) -> void:
	if world_scene == null:
		push_error("PlaceableItem %s has no world_scene" % id)
		return
	var instance = world_scene.instantiate()
	var world_pos = GridManager.grid_to_world(target_cell)
	instance.global_position = world_pos
	var world = player.get_parent()
	var props_container = world.get_node_or_null("PropsContainer")
	if props_container:
		props_container.add_child(instance)
	else:
		world.add_child(instance)
	GridManager.occupy_cell(target_cell, instance)
	TerrainManager.set_obstacle(target_cell, true)
	if player and player.has_method("use_stamina"):
		player.use_stamina(place_stamina_cost)

func can_use(player, target_cell: Vector2i) -> bool:
	return can_place(player, target_cell)

func use(player, target_cell: Vector2i) -> void:
	if can_place(player, target_cell):
		place(player, target_cell)
