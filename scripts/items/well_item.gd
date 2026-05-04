class_name WellItem extends PlaceableItem

func _init():
	id = "well"
	display_name = "Puits"
	description = "Une source d'eau permettant de remplir l'arrosoir."
	stackable = true
	max_stack = 9
	var icon_path = "res://assets/object/puit.png"
	if ResourceLoader.exists(icon_path):
		icon = load(icon_path)
	var scene_path = "res://scenes/objects/well.tscn"
	if ResourceLoader.exists(scene_path):
		world_scene = load(scene_path)
	place_stamina_cost = 8.0
