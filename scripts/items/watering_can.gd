class_name WateringCan extends ToolItem

signal water_changed(current: int, maximum: int)

func _init() -> void:
	id = "watering_can"
	display_name = "Arrosoir"
	description = "Remplit l'humidite d'une case a 100%. Se recharge au puits."
	stackable = false
	max_stack = 1
	stamina_cost = 8.0
	cooldown = 0.4
	max_durability = 200
	current_durability = max_durability
	has_charges = true
	max_charges = 10
	current_charges = max_charges
	charge_resource_name = "Eau"
	effects = [
		{"type": EffectType.INTERACT_OBJECT, "target_group": "wells", "stop_on_success": true},
		{"type": EffectType.SET_HUMIDITY, "amount": 1.0, "consumes_charge": true}
	]
	
	var texture_path = "res://assets/items/watering_can.png"
	if ResourceLoader.exists(texture_path):
		icon = load(texture_path)
		world_sprite = icon

func consume_charge(amount: int = 1) -> bool:
	var consumed = super.consume_charge(amount)
	water_changed.emit(current_charges, max_charges)
	return consumed

func refill_charges(amount: int = -1) -> void:
	super.refill_charges(amount)
	water_changed.emit(current_charges, max_charges)

func refill_water() -> void:
	refill_charges()

func get_water_info() -> Dictionary:
	return get_charges_info()
