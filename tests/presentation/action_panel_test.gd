extends SceneTree

const Fixture = preload("res://tests/logic/gameplay_test_fixture.gd")
const QueueDriver = preload("res://tests/logic/queued_action_test_driver.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var field: FieldPrototypePresenter = load("res://field_prototype.tscn").instantiate()
	Fixture.prepare(field, true, false)
	root.add_child(field)
	Fixture.start(field)
	await process_frame
	var panel: ActionBarView = field.action_bar_view
	_check(panel != null, "The field scene wires the action panel")
	if panel != null:
		var artwork := panel.get_node_or_null("Artwork") as TextureRect
		_check(
			artwork != null and artwork.get_global_rect() == panel.get_global_rect(),
			"The panel bounds match the visible artwork"
		)
		_check_updates(field, panel.action_bar_label)
	field.queue_free()
	await process_frame
	for failure: String in _failures:
		printerr("FAIL: " + failure)
	if _failures.is_empty():
		print("ACTION_PANEL_PASS")
	quit(0 if _failures.is_empty() else 1)


func _check_updates(field: FieldPrototypePresenter, label: Label) -> void:
	var farm: FarmingController = field.farming_controller
	var maximum: int = farm.get_max_actions()
	_check(label.text == "Actions left: %d / %d" % [maximum, maximum], "The counter starts full")
	var action := FieldAction.new()
	action.kind = SimulationEnums.FieldActionKind.WATER_SOIL
	action.target = Vector2i.ZERO
	_check(farm.enqueue_action(action) and QueueDriver.finish(field), "One field action completes")
	_check(
		label.text == "Actions left: %d / %d" % [maximum - 1, maximum],
		"A completed action spends one point"
	)
	field._on_undo_pressed()
	_check(label.text == "Actions left: %d / %d" % [maximum, maximum], "Undo refunds the point")
	farm.adjust_actions_remaining(-maximum)
	_check(label.text == "Actions left: 0 / %d" % maximum, "The counter displays zero")
	field._on_next_turn_pressed()
	_check(
		label.text == "Actions left: %d / %d" % [maximum + 1, maximum + 1],
		"End Turn refills the counter to the increased Day 2 allowance"
	)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
