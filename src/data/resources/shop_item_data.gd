class_name ShopItemData
extends Resource

@export var item_id: StringName
@export var display_name: String
@export_multiline var purpose: String
@export var unit_price: int = 1
@export var action_kind: SimulationEnums.FieldActionKind


func _init(
	id: StringName = &"",
	label: String = "",
	description: String = "",
	price: int = 1,
	kind: SimulationEnums.FieldActionKind = SimulationEnums.FieldActionKind.REMOVE_CROP,
) -> void:
	item_id = id
	display_name = label
	purpose = description
	unit_price = price
	action_kind = kind
