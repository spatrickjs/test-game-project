extends SceneTree
## Checkout coverage for AC-1.1 through AC-1.4 and AC-1.9.

var _failures: PackedStringArray = []
var _points: int = 220
var _debit_calls: int = 0
var _decline_debit: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var catalog := ShopCatalog.new()
	var shop := ShopController.new(catalog, _read_balance, _try_debit)
	var expected_prices: Dictionary[StringName, int] = {
		&"fungicide": 50,
		&"bactericide": 50,
		&"protectant": 60,
		&"enhancer": 65,
		&"insecticide": 50,
		&"fertilizer": 15,
		&"fence": 10,
	}
	_check(catalog.items.size() == expected_prices.size(), "The catalog contains seven entries")
	for item_id: StringName in expected_prices:
		var item: ShopItemData = catalog.get_item(item_id)
		_check(
			item != null and item.unit_price == expected_prices[item_id],
			"Expected price for %s" % item_id
		)
		_check(shop.owned_quantity(item_id) == 0, "New session starts with zero %s" % item_id)
	_check(shop.purchase_total(&"fungicide", 3) == 150, "Quotes multiply unit price by quantity")
	_check(_points == 220 and _debit_calls == 0, "Quoting leaves funds untouched")
	shop.purchase_completed.connect(
		func(item_id: StringName, quantity: int) -> void:
			_check(
				not shop.purchase(item_id, quantity, 100), "AC_1_3: reject a reentrant confirmation"
			),
		Object.CONNECT_ONE_SHOT
	)
	_check(shop.purchase(&"fungicide", 2, 100), "Can buy two fungicide units")
	_check(
		_points == 120 and shop.owned_quantity(&"fungicide") == 2, "Purchase debits and adds stock"
	)
	_check(_debit_calls == 1, "One successful confirmation debits once")

	_check(not shop.purchase(&"fungicide", 3, 150), "Reject unaffordable purchase")
	_check(shop.last_error == "Insufficient harvest points.", "Insufficient funds are explained")
	_check(not shop.purchase(&"fungicide", 1, 4), "Reject stale displayed total")
	_check(not shop.purchase(&"unknown", 1, 1), "Reject unknown item")
	_check(not shop.purchase(&"fungicide", 0, 0), "Reject zero quantity")
	_check(not shop.purchase(&"fence", ShopController.MAX_AMOUNT, 0), "Reject overflowing total")
	_check(
		_points == 120 and shop.owned_quantity(&"fungicide") == 2 and _debit_calls == 1,
		"Rejected requests preserve balance and stock without a debit"
	)

	_decline_debit = true
	_check(not shop.purchase(&"fence", 1, 10), "Reject a debit declined by the provider")
	_check(
		_points == 120 and shop.owned_quantity(&"fence") == 0,
		"Declined debit preserves stock and funds"
	)
	_decline_debit = false
	_points = 40
	_check(shop.purchase(&"fence", 4, 40), "Can spend the full balance on four fences")
	_check(_points == 0 and shop.owned_quantity(&"fence") == 4, "Exact-balance purchase commits")
	var disconnected := ShopController.new(catalog)
	_check(not disconnected.purchase(&"fence", 1, 10), "A missing provider disables checkout")

	if _failures.is_empty():
		print("SHOP_CHECKOUT_PASS")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: %s" % failure)
	quit(1)


func _read_balance() -> int:
	return _points


func _try_debit(amount: int) -> bool:
	_debit_calls += 1
	if _decline_debit or amount > _points:
		return false
	_points -= amount
	return true


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
