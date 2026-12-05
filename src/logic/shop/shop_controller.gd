class_name ShopController
extends RefCounted
## Create one per field session. Currency is supplied by the caller.

signal purchase_completed(item_id: StringName, quantity: int)

const MAX_AMOUNT: int = 9223372036854775807

var last_error: String = ""

var _catalog: ShopCatalog
var _read_balance: Callable
var _try_debit: Callable
var _owned: Dictionary[StringName, int] = {}
var _purchasing: bool = false


## The balance reader returns current spendable points. The debit must be synchronous
## and return false without mutation if the amount cannot be paid.
func _init(
	catalog: ShopCatalog, read_balance: Callable = Callable(), try_debit: Callable = Callable()
) -> void:
	_catalog = catalog
	_read_balance = read_balance
	_try_debit = try_debit


func balance() -> int:
	if not _read_balance.is_valid():
		return -1
	return _read_balance.call()


func owned_quantity(item_id: StringName) -> int:
	return _owned.get(item_id, 0)


func item_for_action(kind: SimulationEnums.FieldActionKind) -> ShopItemData:
	for item: ShopItemData in _catalog.items:
		if item != null and item.action_kind == kind:
			return item
	return null


## Called by the field controller after an action commits or is reversed.
func consume_unit(item_id: StringName) -> void:
	assert(owned_quantity(item_id) > 0)
	_owned[item_id] = owned_quantity(item_id) - 1


func restore_unit(item_id: StringName) -> void:
	assert(owned_quantity(item_id) < MAX_AMOUNT)
	_owned[item_id] = owned_quantity(item_id) + 1


func clear_bag() -> void:
	_owned.clear()


## Returns -1 for an invalid or unrepresentable quote.
func purchase_total(item_id: StringName, quantity: int) -> int:
	var item: ShopItemData = _catalog.get_item(item_id)
	if item == null or item_id.is_empty() or item.unit_price <= 0 or quantity <= 0:
		return -1
	@warning_ignore("integer_division")
	var max_quantity: int = MAX_AMOUNT / item.unit_price
	if quantity > max_quantity:
		return -1
	return quantity * item.unit_price


func purchase(item_id: StringName, quantity: int, displayed_total: int) -> bool:
	if _purchasing:
		return false
	last_error = ""
	var total: int = purchase_total(item_id, quantity)
	if total < 0:
		last_error = "Invalid item or quantity."
		return false
	if displayed_total != total:
		last_error = "The purchase total changed. Review the new total and try again."
		return false
	var current_quantity: int = owned_quantity(item_id)
	if quantity > MAX_AMOUNT - current_quantity:
		last_error = "This quantity cannot be added to the Tools Bag."
		return false
	var available: int = balance()
	if available < 0 or not _try_debit.is_valid():
		last_error = "Checkout is unavailable."
		return false
	if available < total:
		last_error = "Insufficient harvest points."
		return false
	_purchasing = true
	if not _try_debit.call(total):
		_purchasing = false
		last_error = "The debit was declined. Check your harvest points and try again."
		return false
	_owned[item_id] = current_quantity + quantity
	purchase_completed.emit(item_id, quantity)
	_purchasing = false
	return true  # gdlint: ignore=max-returns
