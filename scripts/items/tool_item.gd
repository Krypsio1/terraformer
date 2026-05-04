class_name ToolItem extends Item

@export var stamina_cost: float = 0.0
@export var cooldown: float = 0.0
@export var max_durability: int = 100
@export var has_charges: bool = false
@export var max_charges: int = 0
@export var charge_resource_name: String = "Charges"
@export var effects: Array[Dictionary] = []

var current_durability: int = 100
var current_charges: int = 0

signal durability_changed(current: int, maximum: int)
signal charges_changed(current: int, maximum: int)
signal tool_broken

enum EffectType {
	ADD_HUMIDITY,
	SET_HUMIDITY,
	ADD_FERTILITY,
	ADD_LIFE,
	DAMAGE_OBSTACLE,
	INTERACT_OBJECT,
}

func _init() -> void:
	current_durability = max_durability
	if has_charges:
		current_charges = max_charges

func can_use(player, target_cell: Vector2i) -> bool:
	if current_durability <= 0:
		return false
	if player and player.stamina < stamina_cost:
		return false
	if player and player.tool_cooldown_timer > 0:
		return false
	if has_charges and current_charges <= 0 and not _can_interact_with_target(player, target_cell):
		return false
	return true

func use(player, target_cell: Vector2i) -> void:
	var stamina_spent := false
	for effect in effects:
		var success = _perform_effect(effect, player, target_cell)
		if success and effect.get("stop_on_success", false):
			break
		if success and effect.get("type", -1) != EffectType.INTERACT_OBJECT and not stamina_spent:
			if player and player.has_method("use_stamina"):
				player.use_stamina(stamina_cost)
			stamina_spent = true
	consume_durability(1)

func _perform_effect(effect: Dictionary, player, target_cell: Vector2i) -> bool:
	match effect.get("type", -1):
		EffectType.ADD_HUMIDITY:
			TerrainManager.add_humidity(target_cell, effect.get("amount", 0.0))
			if effect.get("consumes_charge", false):
				consume_charge()
			return true
		EffectType.SET_HUMIDITY:
			TerrainManager.set_humidity(target_cell, effect.get("amount", 1.0))
			if effect.get("consumes_charge", false):
				consume_charge()
			return true
		EffectType.ADD_FERTILITY:
			TerrainManager.add_fertility(target_cell, effect.get("amount", 0.0))
			return true
		EffectType.ADD_LIFE:
			TerrainManager.add_life(target_cell, effect.get("amount", 0.0))
			return true
		EffectType.DAMAGE_OBSTACLE:
			var obj = _find_object_at_cell(player, target_cell, effect.get("target_group", ""))
			if obj and obj.has_method("take_hit"):
				obj.take_hit(player)
				return true
			return false
		EffectType.INTERACT_OBJECT:
			var obj = _find_object_at_cell(player, target_cell, effect.get("target_group", ""))
			if obj and obj.has_method("interact"):
				obj.interact(player)
				return true
			return false
	return false

func _find_object_at_cell(player, target_cell: Vector2i, group: String):
	if not player:
		return null
	for obj in player.get_tree().get_nodes_in_group(group):
		if obj.has_method("_get_grid_position") and obj._get_grid_position() == target_cell:
			return obj
		if GridManager.world_to_grid(obj.global_position) == target_cell:
			return obj
	return null

func _can_interact_with_target(player, target_cell: Vector2i) -> bool:
	for effect in effects:
		if effect.get("type", -1) != EffectType.INTERACT_OBJECT:
			continue
		if _find_object_at_cell(player, target_cell, effect.get("target_group", "")) != null:
			return true
	return false

func consume_durability(amount: int = 1) -> void:
	if max_durability <= 0:
		return
	current_durability = max(0, current_durability - amount)
	durability_changed.emit(current_durability, max_durability)
	if current_durability <= 0:
		tool_broken.emit()

func reduce_durability(amount: int = 1) -> void:
	consume_durability(amount)

func consume_charge(amount: int = 1) -> bool:
	if not has_charges:
		return true
	if current_charges < amount:
		return false
	current_charges = max(0, current_charges - amount)
	charges_changed.emit(current_charges, max_charges)
	return true

func refill_charges(_amount: int = -1) -> void:
	if not has_charges:
		return
	current_charges = max_charges
	charges_changed.emit(current_charges, max_charges)

func get_charges_info() -> Dictionary:
	return {"current": current_charges, "max": max_charges}
