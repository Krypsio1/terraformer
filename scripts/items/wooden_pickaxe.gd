class_name WoodenPickaxe extends ToolItem

func _init() -> void:
	id = "wooden_pickaxe"
	display_name = "Pioche en bois"
	description = "Permet de casser les rochers."
	stackable = false
	max_stack = 1
	stamina_cost = 12.0
	cooldown = 0.5
	max_durability = 50
	current_durability = max_durability
	has_charges = false
	effects = [{"type": EffectType.DAMAGE_OBSTACLE, "target_group": "rocks"}]
	
	var texture_path = "res://assets/items/wooden_pickaxe.png"
	if ResourceLoader.exists(texture_path):
		icon = load(texture_path)
		world_sprite = icon

func can_use(player, target_cell: Vector2i) -> bool:
	if not super.can_use(player, target_cell):
		return false
	return player and player.has_method("get_rock_at_cell") and player.get_rock_at_cell(target_cell) != null
