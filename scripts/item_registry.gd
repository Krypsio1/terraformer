extends Node

var items: Dictionary = {}
var _loaded: bool = false

var _hardcoded_items = {
	"watering_can": WateringCan,
	"wooden_pickaxe": WoodenPickaxe,
	"wooden_axe": WoodenAxe,
	"well": WellItem,
	"stone_ore": StoneOre,
	"basic_wood": BasicWood,
	"organic_matter": OrganicMatter,
	"wild_grass_seed": WildGrassSeed,
	"moss_seed": MossSeed,
	"clover_seed": CloverSeed,
	"wild_flower_seed": WildFlowerSeed
}

func _ready():
	load_all_items()

func load_all_items() -> void:
	if _loaded:
		return
	items.clear()
	var tres_count = _load_items_from_directory("res://assets/items/")
	for item_id in _hardcoded_items:
		if not items.has(item_id):
			items[item_id] = _hardcoded_items[item_id].new()
			print("ItemRegistry: 🔄 Fallback hardcodé pour ", item_id)
	_loaded = true
	print("ItemRegistry: ", items.size(), " items disponibles (", tres_count, " depuis .tres)")

func _load_items_from_directory(path: String) -> int:
	var count = 0
	var dir = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var item = load(path + file_name)
				if item and item is Item and item.id != "":
					items[item.id] = item
					count += 1
			file_name = dir.get_next()
	return count

func get_item(item_id: String) -> Item:
	if not _loaded:
		load_all_items()
	return items.get(item_id, null)

func create_instance(item_id: String):
	var template = get_item(item_id)
	if template == null:
		push_warning("ItemRegistry: Item '%s' introuvable" % item_id)
		return null
	var instance = _hardcoded_items[item_id].new() if _hardcoded_items.has(item_id) else template.duplicate(true)
	if instance is ToolItem:
		if instance.max_durability > 0:
			instance.current_durability = instance.max_durability
		if instance.max_charges > 0:
			instance.current_charges = instance.max_charges
	return instance

func has_item(item_id: String) -> bool:
	if not _loaded:
		load_all_items()
	return items.has(item_id)

func get_all_item_ids() -> Array:
	if not _loaded:
		load_all_items()
	return items.keys()
