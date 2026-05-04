class_name BasicWood extends Item

func _init():
	id = "basic_wood"
	display_name = "Bois brut"
	description = "Un morceau de bois recupere sur une souche."
	stackable = true
	max_stack = 99
	
	var icon_path = "res://assets/items/basic_wood.png"
	if ResourceLoader.exists(icon_path):
		icon = load(icon_path)
	
	world_sprite = null
