class_name StoneOre extends Item

func _init():
	id = "stone_ore"
	display_name = "Pierre brute"
	description = "Un morceau de pierre extrait d'un rocher."
	stackable = true
	max_stack = 99
	var icon_path = "res://assets/items/stone_ore.png"
	if ResourceLoader.exists(icon_path):
		icon = load(icon_path)
	world_sprite = null
