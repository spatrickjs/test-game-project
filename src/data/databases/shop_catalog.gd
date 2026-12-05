class_name ShopCatalog
extends Resource

const ACTION_KIND = SimulationEnums.FieldActionKind

## Catalog entries are shared Resource references. Treat them as read-only during play.
@export var items: Array[ShopItemData] = [
	ShopItemData.new(
		&"fungicide",
		"Fungicide",
		"Use on infected crops to help them recover faster.",
		50,
		ACTION_KIND.APPLY_FUNGICIDE
	),
	ShopItemData.new(
		&"bactericide",
		"Bactericide",
		"Use on infected crops to help them recover faster.",
		50,
		ACTION_KIND.APPLY_BACTERICIDE
	),
	ShopItemData.new(
		&"protectant",
		"Protectant Fungicide",
		"Use before fungal infection. Makes healthy crops less likely to get infected.",
		60,
		ACTION_KIND.APPLY_PROTECTANT
	),
	ShopItemData.new(
		&"enhancer",
		"Crop Enhancer",
		"Use on healthy or sick crops. Helps crops withstand disease and reduces damage.",
		65,
		ACTION_KIND.APPLY_ENHANCER
	),
	ShopItemData.new(
		&"insecticide",
		"Insecticide",
		"Use on infected crops to temporarily suppress the insects that spread the disease.",
		50,
		ACTION_KIND.APPLY_INSECTICIDE
	),
	ShopItemData.new(
		&"fertilizer", "Fertilizer", "Add nutrients to the soil.", 15, ACTION_KIND.FERTILIZE
	),
	ShopItemData.new(&"fence", "Fence", "Place a barrier on the farm.", 10, ACTION_KIND.FENCE),
]


func get_item(item_id: StringName) -> ShopItemData:
	for item: ShopItemData in items:
		if item != null and item.item_id == item_id:
			return item
	return null
