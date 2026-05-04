class_name OrganicMatter extends Item

func _init():
	id = "organic_matter"
	display_name = "Matiere organique"
	description = "Restes de plantes decomposees. Utile pour le compost et la fertilisation."
	stackable = true
	max_stack = 99
	
	var icon_path = "res://assets/plants/seeds/Compost_ready_icon_small_pouc.png"
	if ResourceLoader.exists(icon_path):
		icon = load(icon_path)
	
	world_sprite = null
