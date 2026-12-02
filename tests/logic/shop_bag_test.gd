extends SceneTree
## AC-1.6 through AC-1.8. Check the field queue and Tools Bag together.

const Fixture = preload("res://tests/logic/gameplay_test_fixture.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var field: FieldPrototypePresenter = load("res://field_prototype.tscn").instantiate()
	Fixture.prepare(field, true, false)
	root.add_child(field)
	Fixture.start(field)
	field.world_view.farmer_agent.set_process(false)
	var farming: FarmingController = field.farming_controller
	var shop: ShopController = farming.shop_controller
	_check(field._bag_buttons.size() == 7, "Bag contains all seven item buttons")
	for button: Button in field._bag_buttons.values():
		_check(button.disabled, "Empty items are disabled")
	var fence := FieldAction.new()
	fence.kind = SimulationEnums.FieldActionKind.FENCE
	_check(not farming.enqueue_action(fence), "Cannot queue an unowned item")
	_check(shop.purchase(&"fence", 1, 2) and not field.fence_button.disabled, "Purchase enables original Fence button")
	_check(farming.enqueue_action(fence), "Queue the owned fence")
	_check(shop.owned_quantity(&"fence") == 1, "Queuing preserves the owned count")
	var second_fence: FieldAction = fence.copy()
	second_fence.target = Vector2i(1, 0)
	_check(not farming.enqueue_action(second_fence), "One unit cannot reserve two distinct plots")
	_check(farming.undo_action() and shop.owned_quantity(&"fence") == 1, "Undo of a pending action releases the reservation")
	_check(farming.enqueue_action(second_fence), "Released unit can be queued again")
	var queued: FieldAction = farming.get_current_action()
	if queued != null:
		_check(farming.arrive_at_action(queued.id, queued.target), "Fence applies on arrival")
	_check(shop.owned_quantity(&"fence") == 0 and field.fence_button.disabled, "Successful placement consumes the last unit")
	_check(farming.undo_action(), "Completed fence placement can be undone")
	_check(shop.owned_quantity(&"fence") == 1 and not field.fence_button.disabled, "Undo restores the unit and re-enables the button")
	fence.target = Vector2i(-1, 0)
	_check(not farming.enqueue_action(fence) and shop.owned_quantity(&"fence") == 1, "Invalid placement preserves stock")
	field.queue_free()
	await process_frame
	if _failures.is_empty():
		print("SHOP_BAG_PASS")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: %s" % failure)
	quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
