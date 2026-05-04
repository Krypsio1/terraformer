class_name WoodenAxe extends ToolItem

func _init() -> void:
	id = "wooden_axe"
	display_name = "Hache en bois"
	description = "Permet de casser les souches et recuperer du bois."
	stackable = false
	max_stack = 1
	stamina_cost = 8.0
	cooldown = 0.45
	max_durability = 45
	current_durability = max_durability
	has_charges = false
	effects = [{"type": EffectType.DAMAGE_OBSTACLE, "target_group": "stumps"}]
	
	var texture_path = "res://assets/items/wooden_axe.png"
	if ResourceLoader.exists(texture_path):
		icon = load(texture_path)
		world_sprite = icon

func can_use(player, target_cell: Vector2i) -> bool:
	if not super.can_use(player, target_cell):
		return false
	return player and player.has_method("get_stump_at_cell") and player.get_stump_at_cell(target_cell) != null
