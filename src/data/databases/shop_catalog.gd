class_name ShopCatalog
extends Resource

const ActionKind = SimulationEnums.FieldActionKind

## Catalog entries are shared Resource references. Treat them as read-only during play.
@export var items: Array[ShopItemData] = [
	ShopItemData.new(&"fungicide", "Fungicide", "Treat fungal disease.", 4, ActionKind.APPLY_FUNGICIDE),
	ShopItemData.new(&"bactericide", "Bactericide", "Treat bacterial disease.", 4, ActionKind.APPLY_BACTERICIDE),
	ShopItemData.new(&"protectant", "Protectant Fungicide", "Protect crops against fungal infection.", 6, ActionKind.APPLY_PROTECTANT),
	ShopItemData.new(&"enhancer", "Crop Enhancer", "Help crops resist disease.", 6, ActionKind.APPLY_ENHANCER),
	ShopItemData.new(&"insecticide", "Insecticide", "Treat vector-borne disease.", 4, ActionKind.APPLY_INSECTICIDE),
	ShopItemData.new(&"fertilizer", "Fertilizer", "Add nutrients to the soil.", 15, ActionKind.FERTILIZE),
	ShopItemData.new(&"fence", "Fence", "Place a barrier on the farm.", 10, ActionKind.FENCE),
]


func get_item(item_id: StringName) -> ShopItemData:
	for item: ShopItemData in items:
		if item != null and item.item_id == item_id:
			return item
	return null
