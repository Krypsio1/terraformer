class_name Inventory extends Resource

signal inventory_changed(slot_index: int)
signal slot_changed(slot_index: int)

@export var size: int = 30
var slots: Array = []

func initialize() -> void:
	slots.clear()
	for i in range(size):
		slots.append(null)
	inventory_changed.emit(-1)

func add_item(item: Item, quantity: int = 1) -> int:
	if item == null or quantity <= 0:
		return 0
	if slots.size() != size:
		initialize()
	
	var remaining = quantity
	if item.stackable:
		for i in range(size):
			var slot = slots[i]
			if slot != null and slot["item"].id == item.id:
				var space = slot["item"].max_stack - slot["quantity"]
				if space <= 0:
					continue
				var added = min(space, remaining)
				slot["quantity"] += added
				remaining -= added
				_emit_slot_changed(i)
				if remaining <= 0:
					return quantity
	
	while remaining > 0:
		var empty_index = _find_empty_slot()
		if empty_index == -1:
			return quantity - remaining
		
		var item_instance = item.duplicate(true) if remaining != quantity else item
		var stack_amount = min(remaining, item.max_stack if item.stackable else 1)
		slots[empty_index] = {"item": item_instance, "quantity": stack_amount}
		remaining -= stack_amount
		_emit_slot_changed(empty_index)
	
	return quantity

func remove_item(slot_index: int, quantity: int = 1) -> bool:
	if slot_index < 0 or slot_index >= size or slots[slot_index] == null:
		return false
	
	slots[slot_index]["quantity"] -= quantity
	if slots[slot_index]["quantity"] <= 0:
		slots[slot_index] = null
	_emit_slot_changed(slot_index)
	return true

func remove_item_by_id(item_id: String, quantity: int = 1) -> bool:
	if count_item(item_id) < quantity:
		return false
	
	var remaining = quantity
	for i in range(size):
		var slot = slots[i]
		if slot == null or slot["item"].id != item_id:
			continue
		
		var removed = min(slot["quantity"], remaining)
		slot["quantity"] -= removed
		remaining -= removed
		if slot["quantity"] <= 0:
			slots[i] = null
		_emit_slot_changed(i)
		if remaining <= 0:
			return true
	
	return true

func count_item(item_id: String) -> int:
	var total := 0
	for slot in slots:
		if slot != null and slot["item"].id == item_id:
			total += slot["quantity"]
	return total

func get_slot(index: int):
	if index < 0 or index >= size:
		return null
	return slots[index]

func is_full() -> bool:
	return _find_empty_slot() == -1

func _find_empty_slot() -> int:
	for i in range(size):
		if slots[i] == null:
			return i
	return -1

func _emit_slot_changed(slot_index: int) -> void:
	slot_changed.emit(slot_index)
	inventory_changed.emit(slot_index)
