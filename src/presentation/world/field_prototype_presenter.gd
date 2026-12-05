class_name FieldPrototypePresenter
extends Node
## Composition root: wires intents to Logic and displays detached state.
## Assign every reference below in the Inspector; no node paths are hardcoded.

enum ToolMode {
	INSPECT,
	PLANT,
	TOOL_REMOVE,
	TOOL_TRANSFER,
	TOOL_HARVEST,
	TOOL_WATER,
	TOOL_FERTILIZE,
	TOOL_WATER_BUCKET,
	TOOL_FUNGICIDE,
	TOOL_BACTERICIDE,
	TOOL_PROTECTANT,
	TOOL_ENHANCER,
	TOOL_FENCE,
	TOOL_HOE,
	TOOL_INSECTICIDE
}

const FieldAudio = preload("res://src/presentation/audio/field_audio.gd")
const BAG_ITEM_IDS: Dictionary[ToolMode, StringName] = {
	ToolMode.TOOL_FUNGICIDE: &"fungicide",
	ToolMode.TOOL_BACTERICIDE: &"bactericide",
	ToolMode.TOOL_PROTECTANT: &"protectant",
	ToolMode.TOOL_ENHANCER: &"enhancer",
	ToolMode.TOOL_INSECTICIDE: &"insecticide",
	ToolMode.TOOL_FERTILIZE: &"fertilizer",
	ToolMode.TOOL_FENCE: &"fence",
}

@export_group("Scene Components")
@export var farming_controller: FarmingController
@export var turn_controller: TurnController
@export var world_view: FieldWorldView
@export var tile_inspector: TileInspectorView

@export_group("HUD")
@export var hud_panel: PanelContainer
@export var turn_label: Label
@export var selected_crop_label: Label
@export var status_label: Label
@export var action_bar_view: ActionBarView
@export var sugarcane_button: Button
@export var rice_button: Button
@export var corn_button: Button
@export var next_turn_button: Button
@export var undo_button: Button
@export var algorithm_selector: OptionButton
@export var remove_button: Button
@export var transfer_button: Button
@export var camera_zoom_button: Button
@export var harvest_button: Button
@export var water_button: Button
@export var fertilize_button: Button
@export var fence_button: Button
@export var hoe_button: Button

@export_group("Pause")
@export var pause_button: Button
@export var pause_menu: PauseMenuView

@export_group("Logic")
@export var soil_tool_controller: SoilToolController
@export var water_bucket_button: Button
@export var game_state_manager: GameStateManager
@export_group("Treatments")
@export var treatment_controller: TreatmentController
@export var treatment_panel: TreatmentPanel
@export var fungicide_button: Button
@export var bactericide_button: Button
@export var protectant_button: Button
@export var enhancer_button: Button
@export var insecticide_button: Button

@export_group("Vignette")
## Screen-edge opacity. Zero disables the effect; preview by running the scene.
@export_range(0.0, 1.0, 0.01) var vignette_strength: float = 0.35:
	set(value):
		vignette_strength = value
		_update_vignette()
## Size of the clear center in normalized viewport coordinates.
@export_range(0.0, 1.5, 0.01) var vignette_radius: float = 0.55:
	set(value):
		vignette_radius = value
		_update_vignette()
@export_range(0.01, 1.0, 0.01) var vignette_softness: float = 0.65:
	set(value):
		vignette_softness = value
		_update_vignette()
@export var vignette_tint: Color = Color.BLACK:
	set(value):
		vignette_tint = value
		_update_vignette()
@export var vignette_center: Vector2 = Vector2(0.5, 0.5):
	set(value):
		vignette_center = value
		_update_vignette()
@export_group("")
@export var playtest_disease_id: SimulationEnums.DiseaseId = SimulationEnums.DiseaseId.RICE_BLAST
@export var _seed_drawer: SeedDrawer
@export var _bag_drawer: SeedDrawer
@export_group("Encyclopedia")
@export var _book_button: Button
@export var encyclopedia: EncyclopediaBook
@export_group("Cleaning Station")
@export var cleaning_station_standing_point: Marker2D
@export_group("")
@export var shop_catalog: ShopCatalog = ShopCatalog.new()
@export var shop_panel: ShopPanel

var _calendar_flip: Tween
var _vignette: CanvasLayer
var _tool_mode: ToolMode = ToolMode.INSPECT
var _transfer_source: Vector2i = Vector2i(-1, -1)
var _selected_crop: SimulationEnums.CropType = SimulationEnums.CropType.SUGARCANE
var _running: bool = false
var _planting_enabled: bool = false
var _inspected_coordinates: Vector2i = Vector2i(-1, -1)
var _start_overlay: CanvasLayer
var _end_overlay: CanvasLayer
var _end_overlay_title: Label
var _end_overlay_details: Label
var _end_overlay_score: Label
var _end_overlay_breakdown: Label
var _end_overlay_button: Button
var _score_label: Label
var _water_splash: CPUParticles2D
var _fertilizer_burst: CPUParticles2D

var _held_tool_button: Button
var _held_tool_pointer: int = -1
var _held_tool_origin: Vector2
var _held_tool_dragging: bool = false
var _station_visit_id: int = -1
var _walking_to_station: bool = false
var _station_stop: Vector2i
var _station_panel: CleaningStationPanel
var _bag_buttons: Dictionary[ToolMode, Button] = {}
var _bag_counts: Dictionary[ToolMode, Label] = {}
var _controls_enabled: bool = false

var _audio: FieldAudio
var _turn_recovery_rendered: bool = false
@onready var _shop_button: Button = get_node_or_null("HUD/ShopButton") as Button


func _ready() -> void:
	_vignette = preload("res://src/presentation/world/vignette_overlay.gd").new()
	add_child(_vignette)
	_update_vignette()
	var errors: PackedStringArray = _validate_references()
	if not errors.is_empty():
		_show_failure("\n".join(errors))
		return
	_audio = FieldAudio.new()
	add_child(_audio)
	if game_state_manager == null:
		game_state_manager = GameStateManager.new()
		add_child(game_state_manager)
	if farming_controller.shop_controller == null:
		var shop := ShopController.new(
			shop_catalog,
			game_state_manager.spendable_harvest_points,
			game_state_manager.try_debit_harvest_points
		)
		farming_controller.shop_controller = shop
		_connect_once(
			shop.purchase_completed, game_state_manager.publish_harvest_points_spent.unbind(2)
		)
	_setup_bag_items()
	_set_controls_enabled(false)
	var crop_buttons: Array[Button] = [sugarcane_button, rice_button, corn_button]
	if _seed_drawer != null:
		_seed_drawer.setup(world_view)
	if _bag_drawer != null:
		_bag_drawer.setup(world_view)
		if _seed_drawer != null:
			_seed_drawer.opened.connect(_bag_drawer.close_immediately)
			_bag_drawer.opened.connect(_seed_drawer.close_immediately)
	var crop_button_background := StyleBoxEmpty.new()
	for button: Button in crop_buttons:
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			button.add_theme_stylebox_override(state, crop_button_background)
		button.toggle_mode = true
		button.button_group = null
		button.set_pressed_no_signal(false)
	for button: Button in [
		remove_button,
		transfer_button,
		harvest_button,
		water_button,
		fertilize_button,
		water_bucket_button,
		fence_button,
		hoe_button
	]:
		if button != null:
			button.toggle_mode = true
			button.set_pressed_no_signal(false)
	_connect_signals()
	if _book_button != null and encyclopedia != null:
		encyclopedia.configure(turn_controller.disease_database)
		_connect_once(_book_button.pressed, _open_encyclopedia)
		_connect_once(encyclopedia.closed, _close_encyclopedia)
	errors = world_view.validate_configuration()
	if not errors.is_empty():
		_show_failure("\n".join(errors))
		return
	# Game loop setup.
	turn_controller.game_state_manager = game_state_manager
	farming_controller.game_state_manager = game_state_manager
	if treatment_controller == null:
		treatment_controller = TreatmentController.new()
		treatment_controller.treatment_config = preload(
			"res://src/data/treatments/treatment_config.tres"
		)
	treatment_controller.disease_database = turn_controller.disease_database
	farming_controller.treatment_controller = treatment_controller
	_setup_shop()
	_create_overlays()
	_score_label = hud_panel.get_node_or_null("Margin/Controls/ScoreLabel") as Label
	_update_score_display()
	_connect_game_signals()
	if next_turn_button.icon == null:
		next_turn_button.text = "End Turn"
	next_turn_button.tooltip_text = "End Turn"
	# All listeners are connected before Logic emits its initialization signal.
	if not farming_controller.initialize_field():
		_show_failure(farming_controller.last_error)


func _update_vignette() -> void:
	if is_instance_valid(_vignette):
		_vignette.configure(
			vignette_strength, vignette_radius, vignette_softness, vignette_tint, vignette_center
		)


func _setup_shop() -> void:
	if _shop_button == null or shop_panel == null:
		return
	var errors: PackedStringArray = shop_panel.validate_configuration()
	if not errors.is_empty():
		_shop_button.tooltip_text = "Shop unavailable"
		push_error("\n".join(errors))
		return
	var crop_art: Dictionary[SimulationEnums.CropType, Texture2D] = {
		SimulationEnums.CropType.SUGARCANE: sugarcane_button.icon,
		SimulationEnums.CropType.RICE: rice_button.icon,
		SimulationEnums.CropType.CORN: corn_button.icon,
	}
	shop_panel.configure(
		shop_catalog,
		farming_controller.shop_controller,
		treatment_controller,
		farming_controller.crop_database,
		crop_art
	)
	var no_focus_border := StyleBoxEmpty.new()
	_shop_button.add_theme_stylebox_override("focus", no_focus_border)
	shop_panel.close_button.add_theme_stylebox_override("focus", no_focus_border)
	world_view.register_ui_input_root(shop_panel)
	_connect_once(_shop_button.pressed, _open_shop)
	_connect_once(shop_panel.close_requested, _close_shop)


func _open_shop() -> void:
	if not _controls_enabled or get_tree().paused or shop_panel.visible:
		return
	_cancel_toolbar_drag()
	if _seed_drawer != null:
		_seed_drawer.close_immediately()
	if _bag_drawer != null:
		_bag_drawer.close_immediately()
	world_view.set_interaction_enabled(false)
	shop_panel.open()


func _close_shop() -> void:
	if shop_panel == null or not shop_panel.visible:
		return
	shop_panel.hide()
	if _controls_enabled:
		world_view.set_interaction_enabled(true)
		_shop_button.grab_focus()


func _setup_bag_items() -> void:
	if _bag_drawer == null or fertilize_button == null or fence_button == null:
		return
	var tray: HBoxContainer = fertilize_button.get_parent() as HBoxContainer
	fungicide_button = _bag_treatment_button(tray, fungicide_button, &"fungicide")
	bactericide_button = _bag_treatment_button(tray, bactericide_button, &"bactericide")
	protectant_button = _bag_treatment_button(tray, protectant_button, &"protectant")
	enhancer_button = _bag_treatment_button(tray, enhancer_button, &"enhancer")
	insecticide_button = _bag_treatment_button(tray, insecticide_button, &"insecticide")
	_bag_buttons = {
		ToolMode.TOOL_FUNGICIDE: fungicide_button,
		ToolMode.TOOL_BACTERICIDE: bactericide_button,
		ToolMode.TOOL_PROTECTANT: protectant_button,
		ToolMode.TOOL_ENHANCER: enhancer_button,
		ToolMode.TOOL_INSECTICIDE: insecticide_button,
		ToolMode.TOOL_FERTILIZE: fertilize_button,
		ToolMode.TOOL_FENCE: fence_button,
	}
	for mode: ToolMode in _bag_buttons:
		var button: Button = _bag_buttons[mode]
		button.toggle_mode = true
		var count := Label.new()
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count.add_theme_constant_override("outline_size", 4)
		button.add_child(count)
		count.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		count.offset_right = -4
		_bag_counts[mode] = count
	_bag_drawer.add_horizontal_scroll(tray)
	_connect_once(farming_controller.shop_controller.purchase_completed, _on_bag_purchase)


func _bag_treatment_button(tray: Node, existing: Button, item_id: StringName) -> Button:
	var button: Button = existing
	if button == null:
		button = Button.new()
		button.name = "%sButton" % String(item_id).capitalize()
		button.mouse_force_pass_scroll_events = false
		tray.add_child(button)
		var feedback := preload("res://src/presentation/ui/button_feedback.gd").new()
		feedback.button = button
		button.add_child(feedback)
	var item: ShopItemData = shop_catalog.get_item(item_id)
	var display_name: String = item.display_name if item != null else String(item_id).capitalize()
	button.custom_minimum_size = fertilize_button.custom_minimum_size
	button.tooltip_text = display_name
	button.accessibility_name = display_name
	button.text = ""
	button.icon = ShopPanel.ITEM_ICONS.get(item_id)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.flat = true
	return button


func _on_bag_purchase(_item_id: StringName, _quantity: int) -> void:
	_refresh_bag_items()
	_refresh_tool_targets()
	_refresh_undo_button()


func _refresh_bag_items() -> void:
	for mode: ToolMode in _bag_buttons:
		var count: int = farming_controller.shop_controller.owned_quantity(BAG_ITEM_IDS[mode])
		var button: Button = _bag_buttons[mode]
		button.disabled = not _controls_enabled or count == 0
		_bag_counts[mode].text = str(count)
	if _controls_enabled and _bag_buttons.has(_tool_mode) and _bag_buttons[_tool_mode].disabled:
		_enter_inspect_mode()


func _connect_once(source: Signal, callback: Callable) -> void:
	if not source.is_connected(callback):
		source.connect(callback)


func _connect_signals() -> void:
	for button: Button in [
		next_turn_button,
		undo_button,
		remove_button,
		hoe_button,
		sugarcane_button,
		rice_button,
		corn_button
	]:
		if button != null:
			world_view.register_ui_input_root(button)
	if water_bucket_button != null:
		world_view.register_ui_input_root(water_bucket_button)
		_connect_once(water_bucket_button.pressed, _on_water_bucket_pressed)
	if fence_button != null:
		world_view.register_ui_input_root(fence_button)
		_connect_once(fence_button.pressed, _on_fence_pressed)
	if world_view.farmer_agent != null:
		_connect_once(world_view.farmer_agent.arrived, _on_farmer_arrived)
	_connect_once(world_view.cleaning_station_tapped, _on_cleaning_station_tapped)
	_connect_once(world_view.cells_selected, _on_cells_selected)
	_connect_once(farming_controller.action_queue_changed, _on_action_queue_changed)
	_connect_once(farming_controller.action_finished, _on_action_finished)
	_connect_once(farming_controller.queued_harvest_completed, _on_queued_harvest_completed)
	if water_button != null:
		world_view.register_ui_input_root(water_button)
		_connect_once(water_button.pressed, _on_water_pressed)
	if fertilize_button != null:
		world_view.register_ui_input_root(fertilize_button)
		_connect_once(fertilize_button.pressed, _on_fertilize_pressed)
	if harvest_button != null:
		world_view.register_ui_input_root(harvest_button)
		_connect_once(harvest_button.pressed, _on_harvest_pressed)
	world_view.register_ui_input_root(hud_panel)
	for button: Button in [_book_button, _shop_button]:
		if button != null:
			world_view.register_ui_input_root(button)
	world_view.register_ui_input_root(tile_inspector)
	if camera_zoom_button != null:
		world_view.register_ui_input_root(camera_zoom_button)
		_connect_once(camera_zoom_button.pressed, world_view.toggle_inspection_zoom)
		_connect_once(world_view.camera_view_changed, _refresh_camera_button)

	if pause_button != null:
		world_view.register_ui_input_root(pause_button)
		_connect_once(pause_button.pressed, _on_pause_requested)
	if pause_menu != null:
		_connect_once(pause_menu.continue_pressed, _on_continue_requested)
		_connect_once(pause_menu.exit_to_menu_pressed, _on_exit_to_menu_requested)

	if remove_button != null:
		_connect_once(remove_button.pressed, _on_remove_pressed)
	if hoe_button != null:
		_connect_once(hoe_button.pressed, _on_hoe_pressed)
	if transfer_button != null:
		_connect_once(transfer_button.pressed, _on_transfer_pressed)
	if fungicide_button != null:
		world_view.register_ui_input_root(fungicide_button)
		_connect_once(fungicide_button.pressed, _on_fungicide_pressed)
	if bactericide_button != null:
		world_view.register_ui_input_root(bactericide_button)
		_connect_once(bactericide_button.pressed, _on_bactericide_pressed)
	if protectant_button != null:
		world_view.register_ui_input_root(protectant_button)
		_connect_once(protectant_button.pressed, _on_protectant_pressed)
	if enhancer_button != null:
		world_view.register_ui_input_root(enhancer_button)
		_connect_once(enhancer_button.pressed, _on_enhancer_pressed)
	if insecticide_button != null:
		world_view.register_ui_input_root(insecticide_button)
		_connect_once(
			insecticide_button.pressed, _select_management_tool.bind(ToolMode.TOOL_INSECTICIDE)
		)
	_connect_once(sugarcane_button.pressed, _on_sugarcane_pressed)
	_connect_once(rice_button.pressed, _on_rice_pressed)
	_connect_once(corn_button.pressed, _on_corn_pressed)
	_connect_once(next_turn_button.pressed, _on_next_turn_pressed)
	_connect_once(undo_button.pressed, _on_undo_pressed)
	_connect_once(farming_controller.max_actions_changed, _on_max_actions_changed)
	_connect_once(farming_controller.treatment_reversed, _refresh_treatment_panel)
	_connect_once(world_view.cell_clicked, _on_cell_clicked)
	_connect_once(world_view.crop_recovery_rendered, _on_crop_recovery_rendered)
	_connect_once(farming_controller.field_initialized, _on_field_initialized)
	_connect_once(farming_controller.cell_changed, _on_cell_changed)
	_connect_once(farming_controller.planting_rejected, _on_planting_rejected)
	_connect_once(farming_controller.actions_remaining_changed, _on_actions_remaining_changed)
	_connect_once(turn_controller.turn_completed, _on_turn_completed)
	_connect_once(get_viewport().size_changed, _on_viewport_resized)
	_connect_once(tile_inspector.close_requested, _on_inspector_closed)
	_connect_once(tile_inspector.seed_infection_requested, _on_seed_infection_requested)
	if algorithm_selector != null:
		_connect_once(algorithm_selector.item_selected, _on_algorithm_selected)


func _on_viewport_resized() -> void:
	world_view.frame_field.call_deferred()


func _validate_references() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	if farming_controller == null:
		errors.append("Presenter: assign farming_controller.")
	if turn_controller == null:
		errors.append("Presenter: assign turn_controller.")
	elif turn_controller.farming_controller != farming_controller:
		errors.append("TurnController: assign the same FarmingController as Presenter.")
	if world_view == null:
		errors.append("Presenter: assign world_view.")
	elif (
		(world_view.cleaning_station_tap_shape == null) != (cleaning_station_standing_point == null)
	):
		errors.append("Cleaning station: assign both the tap shape and the standing point.")
	elif cleaning_station_standing_point != null and world_view.farmer_agent == null:
		errors.append("Cleaning station: assign FarmerAgent.")
	if tile_inspector == null:
		errors.append("Presenter: assign tile_inspector.")
	else:
		errors.append_array(tile_inspector.validate_configuration())
	if (
		hud_panel == null
		or turn_label == null
		or selected_crop_label == null
		or status_label == null
	):
		errors.append("Presenter: assign hud_panel and all three labels.")
	if action_bar_view != null:
		errors.append_array(action_bar_view.validate_configuration())
	if (
		sugarcane_button == null
		or rice_button == null
		or corn_button == null
		or next_turn_button == null
		or undo_button == null
	):
		errors.append("Presenter: assign all four buttons.")
	return errors


func _on_field_initialized() -> void:
	if _walking_to_station:
		_walking_to_station = false
		world_view.farmer_agent.stop()
	turn_controller.reset_clock()
	var snapshot: FieldGridState = farming_controller.get_grid_snapshot()
	if not world_view.render_field(snapshot, farming_controller.crop_database):
		_show_failure(world_view.last_error)
		return
	_running = true
	_refresh_farmer_carriage()
	if world_view.farmer_agent != null:
		world_view.farmer_agent.global_position = world_view.standing_point(
			Vector2i.ZERO,
			world_view.terrain_layer.to_global(
				world_view.terrain_layer.map_to_local(Vector2i(-1, 0))
			)
		)
	_enter_inspect_mode()
	turn_label.text = "0"
	if action_bar_view != null:
		action_bar_view.set_counts(
			farming_controller.get_actions_remaining(), farming_controller.get_max_actions()
		)
	_sync_algorithm_selector()
	_update_score_display()
	# Run again after the scene's first layout pass.
	world_view.frame_field.call_deferred()
	# Gate controls by game state: show start screen on first init, enable on restart.
	if game_state_manager.current_state == GameStateManager.State.MENU:
		_start_overlay.visible = true
	elif game_state_manager.is_playing():
		_set_controls_enabled(true)


func _set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled and shop_panel != null and shop_panel.visible:
		_close_shop()
	for button: Button in [_book_button, _shop_button]:
		if button != null:
			button.visible = enabled
	if _seed_drawer != null:
		_seed_drawer.visible = enabled
	if _bag_drawer != null:
		_bag_drawer.visible = enabled
	if not enabled:
		world_view.set_cleaning_station_alert(false)
		_reset_drawer_pointers()
		_cancel_toolbar_drag()
	for button: Button in [
		remove_button,
		transfer_button,
		harvest_button,
		water_button,
		fertilize_button,
		pause_button,
		water_bucket_button,
		fungicide_button,
		bactericide_button,
		protectant_button,
		enhancer_button,
		fence_button,
		hoe_button
	]:
		if button != null:
			button.disabled = not enabled
	_refresh_bag_items()
	next_turn_button.disabled = (
		not enabled or _walking_to_station or farming_controller.has_pending_actions()
	)
	_refresh_undo_button()
	var catalog: CropDatabase = farming_controller.crop_database
	sugarcane_button.disabled = (
		not enabled or catalog == null or not catalog.has_crop(SimulationEnums.CropType.SUGARCANE)
	)
	rice_button.disabled = (
		not enabled or catalog == null or not catalog.has_crop(SimulationEnums.CropType.RICE)
	)
	corn_button.disabled = (
		not enabled or catalog == null or not catalog.has_crop(SimulationEnums.CropType.CORN)
	)


func _select_crop(crop_type: SimulationEnums.CropType, toggle: bool = true) -> void:
	if not _running or not game_state_manager.is_playing():
		return
	var crop: CropData = farming_controller.crop_database.get_crop(crop_type)
	if crop == null:
		return
	if _planting_enabled and _selected_crop == crop_type:
		if toggle:
			_enter_inspect_mode()
		return
	_planting_enabled = true
	_tool_mode = ToolMode.PLANT
	_transfer_source = Vector2i(-1, -1)
	_selected_crop = crop_type
	_inspected_coordinates = Vector2i(-1, -1)
	tile_inspector.clear_display()
	_update_crop_buttons()
	selected_crop_label.text = "Plant: %s" % crop.display_name
	status_label.text = (
		"Drag a seed onto an eligible plot, or tap eligible plots to plant. Tap the seed "
		+ "again to cancel."
	)


func _enter_inspect_mode() -> void:
	_tool_mode = ToolMode.INSPECT
	_transfer_source = Vector2i(-1, -1)
	_planting_enabled = false
	_inspected_coordinates = Vector2i(-1, -1)
	tile_inspector.clear_display()
	_update_crop_buttons()
	selected_crop_label.text = "Mode: Inspect"
	status_label.text = "Click a tile to inspect it, or select a crop to plant."


func _update_crop_buttons() -> void:
	_refresh_tool_targets(true)
	if water_bucket_button != null:
		water_bucket_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_WATER_BUCKET)
	if fence_button != null:
		fence_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_FENCE)
	if water_button != null:
		water_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_WATER)
	if fertilize_button != null:
		fertilize_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_FERTILIZE)
	if harvest_button != null:
		harvest_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_HARVEST)
	if hoe_button != null:
		hoe_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_HOE)
	if remove_button != null:
		remove_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_REMOVE)
	if transfer_button != null:
		transfer_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_TRANSFER)
	if fungicide_button != null:
		fungicide_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_FUNGICIDE)
	if bactericide_button != null:
		bactericide_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_BACTERICIDE)
	if protectant_button != null:
		protectant_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_PROTECTANT)
	if enhancer_button != null:
		enhancer_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_ENHANCER)
	if insecticide_button != null:
		insecticide_button.set_pressed_no_signal(_tool_mode == ToolMode.TOOL_INSECTICIDE)
	sugarcane_button.set_pressed_no_signal(
		_planting_enabled and _selected_crop == SimulationEnums.CropType.SUGARCANE
	)
	rice_button.set_pressed_no_signal(
		_planting_enabled and _selected_crop == SimulationEnums.CropType.RICE
	)
	corn_button.set_pressed_no_signal(
		_planting_enabled and _selected_crop == SimulationEnums.CropType.CORN
	)


func _process(_delta: float) -> void:
	if tile_inspector != null and tile_inspector.visible and _inspected_coordinates.x >= 0:
		_position_inspector()


func _position_inspector() -> void:
	if world_view == null or world_view.terrain_layer == null:
		return
	var terrain: TileMapLayer = world_view.terrain_layer
	var canvas_inverse: Transform2D = tile_inspector.get_canvas_transform().affine_inverse()
	var tile_transform: Transform2D = canvas_inverse * terrain.get_global_transform_with_canvas()
	var target: Vector2 = tile_transform * terrain.map_to_local(_inspected_coordinates)
	var tile_half_width: float = 0.0
	if terrain.tile_set != null:
		var half_size: Vector2 = Vector2(terrain.tile_set.tile_size) * 0.5
		tile_half_width = (
			absf(tile_transform.x.x) * half_size.x + absf(tile_transform.y.x) * half_size.y
		)
	var obstacles: Array[Rect2] = []
	for control: Control in [
		hud_panel,
		action_bar_view,
		pause_button,
		next_turn_button,
		undo_button,
		sugarcane_button,
		rice_button,
		corn_button,
		remove_button,
		transfer_button,
		harvest_button,
		water_button,
		fertilize_button,
		fence_button,
		hoe_button,
		water_bucket_button
	]:
		if control != null and control.is_visible_in_tree():
			obstacles.append(
				(
					canvas_inverse
					* (
						control.get_global_transform_with_canvas()
						* Rect2(Vector2.ZERO, control.size)
					)
				)
			)
	tile_inspector.place_near_tile(target, obstacles, tile_half_width)


func _refresh_inspected_cell(snapshot: FieldGridState = null) -> void:
	if _planting_enabled or _inspected_coordinates.x < 0:
		return
	if snapshot == null:
		snapshot = farming_controller.get_grid_snapshot()
	if snapshot == null:
		_on_inspector_closed()
		return
	var cell: FieldCellState = snapshot.get_cell(_inspected_coordinates)
	if cell == null:
		_on_inspector_closed()
		return
	var crop: CropData = null
	if cell.has_crop:
		crop = farming_controller.crop_database.get_crop(cell.crop_type)
	tile_inspector.display_cell(cell, crop)
	_position_inspector()
	var disease: DiseaseData = (
		turn_controller.disease_database.get_disease(playtest_disease_id)
		if turn_controller.disease_database != null
		else null
	)
	tile_inspector.set_seed_available(
		(
			cell.has_crop
			and disease != null
			and cell.crop_type == disease.target_crop
			and not cell.has_active_disease
			and cell.susceptible_fraction == 1.0
		)
	)


func _on_inspector_closed() -> void:
	_inspected_coordinates = Vector2i(-1, -1)
	tile_inspector.clear_display()
	if not _planting_enabled:
		status_label.text = "Click another tile to inspect it."


func _on_seed_infection_requested() -> void:
	if (
		not _running
		or not game_state_manager.is_playing()
		or _planting_enabled
		or _inspected_coordinates.x < 0
	):
		return
	if farming_controller.seed_infection(
		_inspected_coordinates,
		playtest_disease_id,
		turn_controller.disease_database,
		turn_controller.simulation_controller
	):
		status_label.text = "Patient zero seeded. Next Turn advances disease spread."
	else:
		status_label.text = farming_controller.last_error


func _on_algorithm_selected(index: int) -> void:
	if not _running:
		return
	# Baked order: default, SIR, SEIR, CA. No runtime item creation.
	if not turn_controller.try_set_algorithm_override(index - 1):
		status_label.text = turn_controller.last_error
	else:
		status_label.text = "Algorithm selected: " + algorithm_selector.get_item_text(index)
	_sync_algorithm_selector()
	_refresh_inspected_cell()


func _sync_algorithm_selector() -> void:
	if algorithm_selector != null:
		algorithm_selector.select(turn_controller.simulation_controller.algorithm_override + 1)


func _on_sugarcane_pressed() -> void:
	_select_crop(SimulationEnums.CropType.SUGARCANE)


func _on_rice_pressed() -> void:
	_select_crop(SimulationEnums.CropType.RICE)


func _on_corn_pressed() -> void:
	_select_crop(SimulationEnums.CropType.CORN)


func _on_cell_clicked(coordinates: Vector2i) -> void:
	if not _running or not game_state_manager.is_playing():
		return
	if _tool_mode == ToolMode.TOOL_TRANSFER:
		_handle_transfer_click(coordinates)
		return
	if _tool_mode != ToolMode.INSPECT:
		var queued: bool = _queue_at(coordinates)
		_audio.play_cue(FieldAudio.QUEUE if queued else FieldAudio.REJECT)
		if queued:
			_enter_inspect_mode()
			status_label.text = "Action queued. The farmer is on the way."
	else:
		_inspected_coordinates = coordinates
		_refresh_inspected_cell()


func _on_cell_changed(coordinates: Vector2i) -> void:
	var snapshot: FieldGridState = farming_controller.get_grid_snapshot()
	world_view.render_grid(snapshot)
	world_view.refresh_crops(snapshot, farming_controller.crop_database)
	_refresh_tool_targets()
	if coordinates == _inspected_coordinates:
		_refresh_inspected_cell()
	if _planting_enabled:
		status_label.text = (
			"Planted at (%d, %d). Next Turn advances growth." % [coordinates.x, coordinates.y]
		)


func _on_planting_rejected(_coordinates: Vector2i, reason: String) -> void:
	status_label.text = reason
	_audio.play_cue(FieldAudio.REJECT)


func _on_next_turn_pressed() -> void:
	if (
		_running
		and not _walking_to_station
		and game_state_manager.is_playing()
		and not turn_controller.advance_turn()
	):
		status_label.text = turn_controller.last_error
		_audio.play_cue(FieldAudio.REJECT)


func _on_turn_completed(turn_index: int) -> void:
	_refresh_undo_button()
	_transfer_source = Vector2i(-1, -1)
	var snapshot := farming_controller.get_grid_snapshot()
	_turn_recovery_rendered = false
	world_view.refresh_after_turn(snapshot, farming_controller.crop_database)
	if game_state_manager.is_playing():
		_audio.play_turn(farming_controller.last_turn_introduction != null, _turn_recovery_rendered)
	_refresh_tool_targets(false, snapshot)
	_refresh_inspected_cell(snapshot)
	_flip_calendar(turn_index)
	if treatment_panel != null and treatment_controller != null:
		treatment_panel.refresh(turn_index)
	status_label.text = "Month %d began. Crops have grown." % turn_index
	if _tool_mode == ToolMode.TOOL_TRANSFER:
		status_label.text = "Month %d began. Choose a crop to move." % turn_index
	elif _tool_mode == ToolMode.TOOL_REMOVE:
		status_label.text = "Month %d began. Choose a crop to remove." % turn_index


func _on_crop_recovery_rendered() -> void:
	_turn_recovery_rendered = true


func _flip_calendar(month: int) -> void:
	var calendar: Control = turn_label.get_parent() as Control
	if calendar == null:
		turn_label.text = str(month)
		return
	if _calendar_flip != null:
		_calendar_flip.kill()
	calendar.pivot_offset = Vector2(calendar.size.x * 0.5, 0.0)
	calendar.scale.y = 1.0
	_calendar_flip = create_tween()
	_calendar_flip.tween_property(calendar, "scale:y", 0.12, 0.09).set_ease(Tween.EASE_IN)
	_calendar_flip.tween_callback(turn_label.set_text.bind(str(month)))
	_calendar_flip.tween_property(calendar, "scale:y", 1.0, 0.16).set_ease(Tween.EASE_OUT)


func _on_water_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_WATER)


func _on_water_bucket_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_WATER_BUCKET)


func _on_fence_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_FENCE)


func _on_fertilize_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_FERTILIZE)


func _on_harvest_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_HARVEST)


func _on_remove_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_REMOVE)


func _on_hoe_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_HOE)


func _on_transfer_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_TRANSFER)


func _on_fungicide_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_FUNGICIDE)


func _on_bactericide_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_BACTERICIDE)


func _on_protectant_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_PROTECTANT)


func _on_enhancer_pressed() -> void:
	_select_management_tool(ToolMode.TOOL_ENHANCER)


func _select_management_tool(mode: ToolMode) -> void:
	if not _running or not game_state_manager.is_playing():
		return
	if _bag_buttons.has(mode) and _bag_buttons[mode].disabled:
		return
	if _tool_mode == mode:
		_enter_inspect_mode()
		return
	_planting_enabled = false
	_tool_mode = mode
	_transfer_source = Vector2i(-1, -1)
	_inspected_coordinates = Vector2i(-1, -1)
	tile_inspector.clear_display()
	_update_crop_buttons()
	if mode == ToolMode.TOOL_FENCE:
		selected_crop_label.text = "Tool: Fence"
		status_label.text = "Click or drag over tiles to fence them."
		return
	if mode == ToolMode.TOOL_WATER_BUCKET:
		selected_crop_label.text = "Tool: Water Bucket"
		status_label.text = "Tap an empty dry plot, or drag the bucket onto it to make a paddy."
		return
	if BAG_ITEM_IDS.has(mode) and mode != ToolMode.TOOL_FERTILIZE:
		var item: ShopItemData = shop_catalog.get_item(BAG_ITEM_IDS[mode])
		var tname: String = (
			item.display_name if item != null else String(BAG_ITEM_IDS[mode]).capitalize()
		)
		selected_crop_label.text = "Tool: %s" % tname
		status_label.text = "Choose a highlighted tile to apply %s." % tname.to_lower()
		return
	if mode in [ToolMode.TOOL_WATER, ToolMode.TOOL_FERTILIZE]:
		selected_crop_label.text = (
			"Tool: Water" if mode == ToolMode.TOOL_WATER else "Tool: Fertilize"
		)
		status_label.text = (
			"Tap a soil tile, or drag the watering can onto it."
			if mode == ToolMode.TOOL_WATER
			else "Click a soil tile to apply the selected tool."
		)
		return
	if mode == ToolMode.TOOL_HARVEST:
		selected_crop_label.text = "Tool: Harvest"
		status_label.text = "Click a mature crop to collect its yield quality."
		return
	if mode == ToolMode.TOOL_HOE:
		selected_crop_label.text = "Tool: Hoe"
		status_label.text = "Tap empty grass, or drag the hoe onto it to till."
		return  # gdlint: ignore=max-returns
	selected_crop_label.text = "Tool: Shovel" if mode == ToolMode.TOOL_REMOVE else "Tool: Move"
	status_label.text = (
		"Tap a crop or fence, or drag the shovel onto it to remove it."
		if mode == ToolMode.TOOL_REMOVE
		else "Click a crop, then an empty compatible tile."
	)


func _handle_transfer_click(coordinates: Vector2i) -> void:
	if _transfer_source.x < 0:
		var snapshot: FieldGridState = farming_controller.get_grid_snapshot()
		var cell: FieldCellState = snapshot.get_cell(coordinates)
		if cell == null or not cell.has_crop:
			status_label.text = "Choose a crop to move first."
			_audio.play_cue(FieldAudio.REJECT)
			return
		_transfer_source = coordinates
		_refresh_tool_targets(true)
		status_label.text = (
			"Moving (%d, %d): choose an empty compatible tile. Click source to cancel."
			% [coordinates.x, coordinates.y]
		)
		return
	if coordinates == _transfer_source:
		_transfer_source = Vector2i(-1, -1)
		_refresh_tool_targets(true)
		status_label.text = "Move cancelled. Choose another crop."
		return
	var queued: bool = _queue_at(coordinates)
	_audio.play_cue(FieldAudio.QUEUE if queued else FieldAudio.REJECT)
	if queued:
		_enter_inspect_mode()
		status_label.text = "Move queued. The farmer will visit both plots."
	else:
		status_label.text = (
			farming_controller.last_error
			+ " Choose another destination or click the source to cancel."
		)


func _input(event: InputEvent) -> void:
	if not _running or not game_state_manager.is_playing():
		return
	if shop_panel != null and shop_panel.visible:
		if (
			event is InputEventKey
			and event.pressed
			and not event.echo
			and event.keycode == KEY_ESCAPE
		):
			_close_shop()
			get_viewport().set_input_as_handled()
		return
	# Undo is a native Button. Give it priority over the drawer and drag
	# hit tests when its inspector-authored rectangle overlaps another tool.
	if _held_tool_button == null and undo_button.is_visible_in_tree():
		if event is InputEventMouseButton or event is InputEventScreenTouch:
			var position: Vector2 = event.position
			var local: Vector2 = (
				undo_button.get_global_transform_with_canvas().affine_inverse() * position
			)
			if Rect2(Vector2.ZERO, undo_button.size).has_point(local):
				return
	if _seed_drawer != null and _seed_drawer.handle_pointer(event, _planting_enabled):
		get_viewport().set_input_as_handled()
		return
	if _bag_drawer != null:
		var bag_tool_selected: bool = (
			BAG_ITEM_IDS.has(_tool_mode) or _tool_mode == ToolMode.TOOL_TRANSFER
		)
		if _bag_drawer.handle_pointer(event, bag_tool_selected):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventScreenTouch and event.device != InputEvent.DEVICE_ID_EMULATION:
		var touch := event as InputEventScreenTouch
		_handle_toolbar_pointer(touch.position, touch.index, touch.pressed, touch.canceled)
	elif event is InputEventScreenDrag and event.device != InputEvent.DEVICE_ID_EMULATION:
		var drag := event as InputEventScreenDrag
		if _held_tool_button != null:
			if drag.index == _held_tool_pointer:
				_move_toolbar_drag(drag.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.device == InputEvent.DEVICE_ID_EMULATION:
			if _held_tool_button != null or _toolbar_button_at(mouse.position) != null:
				get_viewport().set_input_as_handled()
		else:
			_handle_toolbar_pointer(mouse.position, -1, mouse.pressed)
	elif event is InputEventMouseMotion and _held_tool_button != null:
		if _held_tool_pointer == -1 and event.device != InputEvent.DEVICE_ID_EMULATION:
			_move_toolbar_drag((event as InputEventMouseMotion).position)
		get_viewport().set_input_as_handled()


func _handle_toolbar_pointer(
	position: Vector2, pointer: int, pressed: bool, canceled: bool = false
) -> void:
	if _held_tool_button != null:
		get_viewport().set_input_as_handled()
		if pointer != _held_tool_pointer or pressed:
			return
		var button: Button = _held_tool_button
		if canceled or button.disabled or not button.is_visible_in_tree():
			_cancel_toolbar_drag()
			return
		_move_toolbar_drag(position)
		if _held_tool_dragging:
			world_view.drop_toolbar_tool(position)
		elif _toolbar_button_at(position) == button:
			button.pressed.emit()
		_cancel_toolbar_drag()
	elif pressed and not canceled:
		var button: Button = _toolbar_button_at(position)
		if button == null:
			return
		_held_tool_button = button
		_held_tool_pointer = pointer
		_held_tool_origin = position
		world_view.begin_toolbar_drag()
		button.button_down.emit()
		get_viewport().set_input_as_handled()


func _toolbar_button_at(position: Vector2) -> Button:
	for button: Button in [
		hoe_button,
		remove_button,
		water_button,
		water_bucket_button,
		sugarcane_button,
		rice_button,
		corn_button
	]:
		if button == null or button.disabled or not button.is_visible_in_tree():
			continue
		var local: Vector2 = button.get_global_transform_with_canvas().affine_inverse() * position
		if Rect2(Vector2.ZERO, button.size).has_point(local):
			return button
	return null


func _move_toolbar_drag(position: Vector2) -> void:
	if not _held_tool_dragging:
		if position.distance_to(_held_tool_origin) <= world_view.tap_drag_threshold:
			return
		_held_tool_dragging = true
		var mode := ToolMode.TOOL_HOE
		if _held_tool_button == sugarcane_button:
			_select_crop(SimulationEnums.CropType.SUGARCANE, false)
			mode = ToolMode.PLANT
		elif _held_tool_button == rice_button:
			_select_crop(SimulationEnums.CropType.RICE, false)
			mode = ToolMode.PLANT
		elif _held_tool_button == corn_button:
			_select_crop(SimulationEnums.CropType.CORN, false)
			mode = ToolMode.PLANT
		elif _held_tool_button == remove_button:
			mode = ToolMode.TOOL_REMOVE
		elif _held_tool_button == water_button:
			mode = ToolMode.TOOL_WATER
		elif _held_tool_button == water_bucket_button:
			mode = ToolMode.TOOL_WATER_BUCKET
		if mode != ToolMode.PLANT and _tool_mode != mode:
			_select_management_tool(mode)
	world_view.preview_toolbar_tool(position)


func _cancel_toolbar_drag() -> void:
	if _held_tool_button == null:
		return
	_held_tool_button.button_up.emit()
	_held_tool_button = null
	_held_tool_dragging = false
	world_view.cancel_toolbar_drag()


func _reset_drawer_pointers() -> void:
	if _seed_drawer != null:
		_seed_drawer.reset_pointer()
	if _bag_drawer != null:
		_bag_drawer.reset_pointer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_drawer_pointers()
		_cancel_toolbar_drag()


func _unhandled_key_input(event: InputEvent) -> void:
	# The pause menu (process_mode ALWAYS) handles Escape while paused; this
	# presenter is pausable and does not receive input once the tree is paused.
	if not _running or get_tree().paused or not (event is InputEventKey):
		return
	var key: InputEventKey = event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		_open_pause_menu()
		get_viewport().set_input_as_handled()


func _show_failure(message: String) -> void:
	_running = false
	_controls_enabled = false
	_refresh_bag_items()
	for button: Button in [
		remove_button,
		transfer_button,
		harvest_button,
		water_button,
		fertilize_button,
		pause_button,
		water_bucket_button,
		fungicide_button,
		bactericide_button,
		protectant_button,
		enhancer_button,
		fence_button,
		hoe_button
	]:
		if button != null:
			button.disabled = true
	if tile_inspector != null:
		tile_inspector.clear_display()
	if world_view != null:
		world_view.set_interaction_enabled(false)
	if next_turn_button != null:
		next_turn_button.disabled = true
	_refresh_undo_button()
	if sugarcane_button != null:
		sugarcane_button.disabled = true
	if rice_button != null:
		rice_button.disabled = true
	if corn_button != null:
		corn_button.disabled = true
	if status_label != null:
		status_label.text = message
	push_error(message)


func _refresh_camera_button() -> void:
	if camera_zoom_button != null:
		camera_zoom_button.text = (
			"Reset view" if world_view.camera.zoom.x > world_view.min_zoom + 0.00001 else "Zoom in"
		)


func _open_encyclopedia() -> void:
	if not _running or not game_state_manager.is_playing() or get_tree().paused:
		return
	var errors: PackedStringArray = encyclopedia.validate_configuration()
	if not errors.is_empty():
		status_label.text = "\n".join(errors)
		return
	_cancel_toolbar_drag()
	_reset_drawer_pointers()
	get_tree().paused = true
	encyclopedia.open(farming_controller.get_discovered_diseases())


func _close_encyclopedia() -> void:
	get_tree().paused = false
	_book_button.grab_focus()


func _on_cleaning_station_tapped() -> void:
	if (
		cleaning_station_standing_point == null
		or not _running
		or not game_state_manager.is_playing()
		or _walking_to_station
		or get_tree().paused
	):
		return
	if not farming_controller.is_carrying_disease():
		return
	if farming_controller.has_pending_actions():
		status_label.text = "Wait for the farmer to finish queued work."
		return
	_cancel_toolbar_drag()
	_reset_drawer_pointers()
	_enter_inspect_mode()
	var destination: Vector2 = cleaning_station_standing_point.global_position
	var terrain: TileMapLayer = world_view.terrain_layer
	_station_stop = terrain.local_to_map(terrain.to_local(destination))
	_station_visit_id -= 1
	_walking_to_station = true
	next_turn_button.disabled = true
	_refresh_undo_button()
	status_label.text = "Farmer is walking to the cleaning station."
	world_view.farmer_agent.walk_to(_station_visit_id, _station_stop, destination)


func _open_cleaning_station() -> void:
	_cancel_toolbar_drag()
	_reset_drawer_pointers()
	if _station_panel == null:
		_station_panel = CleaningStationPanel.new()
		add_child(_station_panel)
		_connect_once(_station_panel.closed, _close_cleaning_station)
		_connect_once(_station_panel.item_cleaned, _on_station_item_cleaned)
	var clean_items: Array[FarmingController.CleaningItem] = []
	for item: FarmingController.CleaningItem in CleaningStationPanel.ITEMS:
		if farming_controller.is_equipment_clean(item):
			clean_items.append(item)
	get_tree().paused = true
	_station_panel.open(clean_items)


func _close_cleaning_station() -> void:
	get_tree().paused = false


func _on_station_item_cleaned(item: FarmingController.CleaningItem) -> void:
	if farming_controller.complete_equipment_cleaning(item):
		_refresh_farmer_carriage()


func _refresh_farmer_carriage() -> void:
	var carrying_disease: bool = farming_controller.is_carrying_disease()
	if world_view.farmer_agent != null:
		world_view.farmer_agent.set_carrying_disease(carrying_disease)
	world_view.set_cleaning_station_alert(carrying_disease and game_state_manager.is_playing())


# --- Pause menu ---------------------------------------------------------------


func _open_pause_menu() -> void:
	if pause_menu == null or get_tree().paused:
		return
	_cancel_toolbar_drag()
	_reset_drawer_pointers()
	pause_menu.show_menu()
	get_tree().paused = true


func _on_pause_requested() -> void:
	if not _running or get_tree().paused:
		return
	_open_pause_menu()


func _on_continue_requested() -> void:
	if pause_menu == null:
		return
	pause_menu.hide_menu()
	get_tree().paused = false


func _on_exit_to_menu_requested() -> void:
	# Unpause before leaving so the destination scene starts in a normal state.
	get_tree().paused = false
	get_tree().change_scene_to_file("res://src/presentation/menu/main_menu.tscn")


func _make_action(coordinates: Vector2i, known_cell: FieldCellState = null) -> FieldAction:
	var action: FieldAction = FieldAction.new()
	action.target = coordinates
	action.crop_type = _selected_crop
	action.source = _transfer_source
	match _tool_mode:
		ToolMode.TOOL_HOE:
			action.kind = SimulationEnums.FieldActionKind.DIG_GRASS
		ToolMode.TOOL_REMOVE:
			var cell: FieldCellState = (
				known_cell
				if known_cell != null
				else farming_controller.get_grid_snapshot().get_cell(coordinates)
			)
			if cell != null and cell.has_fence:
				action.kind = SimulationEnums.FieldActionKind.REMOVE_FENCE
			else:
				action.kind = SimulationEnums.FieldActionKind.REMOVE_CROP
		ToolMode.TOOL_FENCE:
			action.kind = SimulationEnums.FieldActionKind.FENCE
		ToolMode.TOOL_WATER_BUCKET:
			action.kind = SimulationEnums.FieldActionKind.MAKE_PADDY
		ToolMode.TOOL_TRANSFER:
			action.kind = SimulationEnums.FieldActionKind.MOVE_CROP
		ToolMode.TOOL_HARVEST:
			action.kind = SimulationEnums.FieldActionKind.HARVEST
		ToolMode.TOOL_WATER:
			action.kind = SimulationEnums.FieldActionKind.WATER_SOIL
			action.additions = (
				Vector3(soil_tool_controller.water_infusion_amount, 0, 0)
				if soil_tool_controller != null
				else Vector3.INF
			)
		ToolMode.TOOL_FERTILIZE:
			action.kind = SimulationEnums.FieldActionKind.FERTILIZE
			action.additions = (
				Vector3(
					0,
					soil_tool_controller.nitrogen_boost_amount,
					soil_tool_controller.potassium_boost_amount
				)
				if soil_tool_controller != null
				else Vector3.INF
			)
		ToolMode.TOOL_FUNGICIDE:
			action.kind = SimulationEnums.FieldActionKind.APPLY_FUNGICIDE
		ToolMode.TOOL_BACTERICIDE:
			action.kind = SimulationEnums.FieldActionKind.APPLY_BACTERICIDE
		ToolMode.TOOL_PROTECTANT:
			action.kind = SimulationEnums.FieldActionKind.APPLY_PROTECTANT
		ToolMode.TOOL_ENHANCER:
			action.kind = SimulationEnums.FieldActionKind.APPLY_ENHANCER
		ToolMode.TOOL_INSECTICIDE:
			action.kind = SimulationEnums.FieldActionKind.APPLY_INSECTICIDE
		_:
			action.kind = SimulationEnums.FieldActionKind.PLANT
	return action


func _queue_at(coordinates: Vector2i, expected_kind: int = -1) -> bool:
	if _walking_to_station:
		status_label.text = "Wait for the farmer to reach the cleaning station."
		return false
	if world_view.farmer_agent == null:
		status_label.text = "Assign FarmerAgent before queuing actions."
		return false
	var action: FieldAction = _make_action(coordinates)
	if expected_kind >= 0 and action.kind != expected_kind:
		return false
	var success: bool = farming_controller.enqueue_action(action)
	status_label.text = (
		"Action queued. The farmer is on the way." if success else farming_controller.last_error
	)
	return success


func _on_cells_selected(coordinates: Array[Vector2i], kind: int) -> void:
	if not _running or not game_state_manager.is_playing() or _tool_mode == ToolMode.INSPECT:
		return
	var queued_any: bool = false
	for coords: Vector2i in coordinates:
		if _queue_at(coords, kind):
			queued_any = true
	if not coordinates.is_empty():
		_audio.play_cue(FieldAudio.QUEUE if queued_any else FieldAudio.REJECT)
	if queued_any:
		_enter_inspect_mode()
		status_label.text = "Actions queued. The farmer is on the way."


func _refresh_tool_targets(mode_changed: bool = false, snapshot: FieldGridState = null) -> void:
	if world_view == null or not farming_controller.is_initialized():
		return
	var eligible: Dictionary[Vector2i, int] = {}
	var reserved: Array[Vector2i] = farming_controller.get_queued_coordinates()
	if _tool_mode != ToolMode.INSPECT:
		if snapshot == null:
			snapshot = farming_controller.get_grid_snapshot()
		for y: int in range(snapshot.height):
			for x: int in range(snapshot.width):
				var coords: Vector2i = Vector2i(x, y)
				if _tool_mode == ToolMode.TOOL_TRANSFER and _transfer_source.x < 0:
					if snapshot.get_cell(coords).has_crop and not reserved.has(coords):
						eligible[coords] = SimulationEnums.FieldActionKind.MOVE_CROP
				elif _tool_mode == ToolMode.TOOL_TRANSFER and coords == _transfer_source:
					eligible[coords] = SimulationEnums.FieldActionKind.MOVE_CROP
				else:
					var action: FieldAction = _make_action(coords, snapshot.get_cell(coords))
					if farming_controller.action_error(action).is_empty():
						eligible[coords] = action.kind
	world_view.configure_tool(
		_tool_mode != ToolMode.INSPECT, _tool_mode != ToolMode.TOOL_TRANSFER, eligible, mode_changed
	)
	world_view.show_queued(reserved, _transfer_source)


func _refresh_undo_button() -> void:
	if undo_button != null:
		undo_button.disabled = (
			not _running
			or _walking_to_station
			or game_state_manager == null
			or not game_state_manager.is_playing()
			or not farming_controller.can_undo_action()
		)


func _on_max_actions_changed(_maximum: int) -> void:
	_refresh_undo_button()


func _on_undo_pressed() -> void:
	if _running and not _walking_to_station and game_state_manager.is_playing():
		if farming_controller.undo_action():
			_audio.play_cue(FieldAudio.UNDO)
			_refresh_farmer_carriage()
		else:
			_audio.play_cue(FieldAudio.REJECT)
			status_label.text = farming_controller.last_error
		_refresh_undo_button()


func _on_action_queue_changed() -> void:
	_refresh_bag_items()
	_refresh_undo_button()
	var action: FieldAction = farming_controller.get_current_action()
	var carried_source := Vector2i(-1, -1)
	if (
		action != null
		and action.kind == SimulationEnums.FieldActionKind.MOVE_CROP
		and action.source_visited
	):
		carried_source = action.source
	world_view.set_carried_crop_source(carried_source, farming_controller.crop_database)
	_refresh_tool_targets()
	if next_turn_button != null:
		next_turn_button.disabled = (
			not _running
			or game_state_manager == null
			or not game_state_manager.is_playing()
			or _walking_to_station
			or farming_controller.has_pending_actions()
		)
	var agent: FarmerAgent = world_view.farmer_agent
	if agent == null or _walking_to_station:
		return
	agent.set_carrying_disease(farming_controller.is_carrying_disease())
	if action == null:
		agent.stop()
	else:
		var stop: Vector2i = action.stop_coordinates()
		var terrain: TileMapLayer = world_view.terrain_layer
		var center: Vector2 = terrain.to_global(terrain.map_to_local(stop))
		agent.walk_to(
			action.id,
			stop,
			world_view.standing_point(stop, agent.global_position),
			action.kind,
			center
		)


func _on_farmer_arrived(action_id: int, coordinates: Vector2i) -> void:
	# Station visits use negative IDs. FarmingController assigns positive IDs.
	if action_id < 0:
		if _walking_to_station and action_id == _station_visit_id and coordinates == _station_stop:
			_walking_to_station = false
			_on_action_queue_changed()
			if _running and game_state_manager.is_playing():
				status_label.text = ""
				_open_cleaning_station()
		return
	var action: FieldAction = farming_controller.get_current_action()
	if (
		farming_controller.arrive_at_action(
			action_id, coordinates, turn_controller.disease_database
		)
		and action != null
	):
		if action.kind != SimulationEnums.FieldActionKind.MOVE_CROP or action.source_visited:
			_audio.play_action(action.kind)
		if (
			action.kind == SimulationEnums.FieldActionKind.WATER_SOIL
			or action.kind == SimulationEnums.FieldActionKind.MAKE_PADDY
		):
			_play_soil_burst(coordinates, false)
		elif action.kind == SimulationEnums.FieldActionKind.FERTILIZE:
			_play_soil_burst(coordinates, true)
		elif action.kind == SimulationEnums.FieldActionKind.HARVEST:
			world_view.play_crop_burst(coordinates)
		elif action.kind == SimulationEnums.FieldActionKind.MOVE_CROP and action.source_visited:
			world_view.play_crop_burst(coordinates)


func _play_soil_burst(coordinates: Vector2i, fertilizing: bool) -> void:
	var burst: CPUParticles2D = _fertilizer_burst if fertilizing else _water_splash
	if burst == null:
		burst = CPUParticles2D.new()
		burst.emitting = false
		burst.amount = 6
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.direction = Vector2.UP
		burst.initial_velocity_min = 65.0
		burst.initial_velocity_max = 145.0
		burst.scale_amount_min = 5.0
		burst.scale_amount_max = 9.0
		burst.z_index = 4
		if fertilizing:
			burst.fixed_fps = 30
			burst.lifetime = 0.4
			burst.spread = 30.0
			burst.gravity = Vector2(0.0, 100.0)
			burst.color = Color(0.54, 1.0, 0.24, 0.95)
			_fertilizer_burst = burst
		else:
			burst.lifetime = 0.32
			burst.spread = 70.0
			burst.gravity = Vector2(0.0, 650.0)
			burst.color = Color(0.44, 0.84, 1.0, 0.92)
			_water_splash = burst
		world_view.add_child(burst)
	var terrain: TileMapLayer = world_view.terrain_layer
	burst.global_position = terrain.to_global(terrain.map_to_local(coordinates))
	burst.restart()


func _on_action_finished(_action_id: int, success: bool, reason: String) -> void:
	if not success:
		_audio.play_cue(FieldAudio.REJECT)
		# Check for treatment-specific cues (cooldown, mismatch)
		if reason.is_empty():
			status_label.text = "Action failed."
		elif reason.contains("cooldown"):
			status_label.text = "Treatment discarded: %s" % reason
		else:
			status_label.text = reason
	else:
		status_label.text = "Action complete."
		_refresh_farmer_carriage()
	_refresh_treatment_panel()
	# Show expiry cues from treatment state
	if treatment_controller != null and treatment_controller.treatment_state != null:
		for ev: Dictionary in treatment_controller.treatment_state.events:
			if ev.get("type", "") == "expired":
				status_label.text = (
					"%s expired at (%d, %d)."
					% [ev.get("treatment_id", ""), ev.get("cell_x", 0), ev.get("cell_y", 0)]
				)
	if success and not farming_controller.last_carriage_summary.is_empty():
		status_label.text += " " + farming_controller.last_carriage_summary


func _refresh_treatment_panel() -> void:
	if treatment_panel != null and treatment_controller != null:
		var turn: int = turn_controller.turn_index if turn_controller != null else 0
		treatment_panel.refresh(turn)


func _on_queued_harvest_completed(result: HarvestResult) -> void:
	status_label.text = (
		"Harvested: %.0f%% yield quality." % (100.0 * result.quality_multiplier)
		if result.success
		else result.reason
	)
	if result.success and not farming_controller.last_carriage_summary.is_empty():
		status_label.text += " " + farming_controller.last_carriage_summary


func _create_start_overlay() -> void:
	_start_overlay = CanvasLayer.new()
	_start_overlay.layer = 10
	_start_overlay.visible = false
	add_child(_start_overlay)

	var start_bg := ColorRect.new()
	start_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_bg.color = Color(0.05, 0.04, 0.02, 0.58)
	start_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_start_overlay.add_child(start_bg)

	var start_center := CenterContainer.new()
	start_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start_overlay.add_child(start_center)

	var panel_style := StyleBoxTexture.new()
	panel_style.texture = preload("res://assets/art/background/panel_gold.png")
	panel_style.content_margin_left = 52.0
	panel_style.content_margin_right = 52.0
	panel_style.content_margin_top = 38.0
	panel_style.content_margin_bottom = 38.0
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 410)
	panel.add_theme_stylebox_override("panel", panel_style)
	start_center.add_child(panel)

	var start_vbox := VBoxContainer.new()
	start_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	start_vbox.add_theme_constant_override("separation", 14)
	panel.add_child(start_vbox)

	var heading_font := FontVariation.new()
	heading_font.base_font = ThemeDB.fallback_font
	heading_font.variation_embolden = 1.0
	var start_title := _make_start_label("SPORE FELD", 36, Color("#432a16"))
	start_title.add_theme_font_override("font", heading_font)
	start_vbox.add_child(start_title)
	start_vbox.add_child(
		_make_start_label(
			"Plant crops, manage soil, and harvest to earn points.", 19, Color("#55422b")
		)
	)
	var goal_text: String = "Reach %d points." % game_state_manager.score_goal
	if game_state_manager.turn_limit > 0:
		goal_text = (
			"Reach %d points in %d turns."
			% [game_state_manager.score_goal, game_state_manager.turn_limit]
		)
	var goal := _make_start_label(goal_text, 24, Color("#432a16"))
	goal.add_theme_font_override("font", heading_font)
	start_vbox.add_child(goal)

	if farming_controller != null and farming_controller.crop_database != null:
		var values := PackedStringArray()
		var crop_types: Array[SimulationEnums.CropType] = [
			SimulationEnums.CropType.SUGARCANE,
			SimulationEnums.CropType.CORN,
			SimulationEnums.CropType.RICE
		]
		for crop_type: SimulationEnums.CropType in crop_types:
			var c: CropData = farming_controller.crop_database.get_crop(crop_type)
			if c != null:
				values.append("%s: %d" % [c.display_name, c.base_score])
		if not values.is_empty():
			start_vbox.add_child(
				_make_start_label(
					(
						"Points per harvest\n%s\nLower-quality harvests earn fewer points."
						% "  •  ".join(values)
					),
					17,
					Color("#55422b")
				)
			)

	var start_button := Button.new()
	start_button.accessibility_name = "Start Game"
	start_button.icon = preload("res://assets/art/buttons/start_game_button.png")
	start_button.custom_minimum_size = Vector2(280, 88)
	start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_button.expand_icon = true
	start_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_button.flat = true
	var empty_style := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		start_button.add_theme_stylebox_override(state, empty_style)
	start_button.add_theme_color_override("icon_pressed_color", Color(0.83, 0.79, 0.71))
	_connect_once(start_button.pressed, _on_start_pressed)
	start_vbox.add_child(start_button)


func _make_start_label(content: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _create_overlays() -> void:
	_create_start_overlay()
	# --- End screen overlay ---
	_end_overlay = CanvasLayer.new()
	_end_overlay.layer = 10
	_end_overlay.visible = false
	add_child(_end_overlay)
	var end_bg := ColorRect.new()
	end_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_bg.color = Color(0.0, 0.0, 0.0, 0.7)
	end_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_overlay.add_child(end_bg)
	var end_center := CenterContainer.new()
	end_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(end_center)
	var end_vbox := VBoxContainer.new()
	end_vbox.custom_minimum_size = Vector2(420, 0)
	end_vbox.add_theme_constant_override("separation", 16)
	end_center.add_child(end_vbox)
	_end_overlay_title = Label.new()
	_end_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_overlay_title.add_theme_font_size_override("font_size", 28)
	end_vbox.add_child(_end_overlay_title)
	_end_overlay_score = Label.new()
	_end_overlay_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_overlay_score.add_theme_font_size_override("font_size", 22)
	end_vbox.add_child(_end_overlay_score)
	_end_overlay_breakdown = Label.new()
	_end_overlay_breakdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_vbox.add_child(_end_overlay_breakdown)
	_end_overlay_details = Label.new()
	_end_overlay_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_vbox.add_child(_end_overlay_details)
	_end_overlay_button = Button.new()
	_end_overlay_button.text = "Play Again"
	_end_overlay_button.custom_minimum_size = Vector2(200, 48)
	_end_overlay_button.size_flags_horizontal = Control.SIZE_EXPAND
	_connect_once(_end_overlay_button.pressed, _on_play_again_pressed)
	end_vbox.add_child(_end_overlay_button)


func _connect_game_signals() -> void:
	_connect_once(game_state_manager.state_changed, _on_game_state_changed)
	_connect_once(game_state_manager.score_changed, _on_score_changed)
	_connect_once(game_state_manager.game_ended, _on_game_ended)


func _on_start_pressed() -> void:
	if not _running or game_state_manager.current_state != GameStateManager.State.MENU:
		return
	var configuration_error: String = farming_controller.start_action_budget()
	game_state_manager.start_game()
	_show_action_configuration_error(configuration_error)


func _on_game_state_changed(
	_old_state: GameStateManager.State, new_state: GameStateManager.State
) -> void:
	match new_state:
		GameStateManager.State.PLAYING:
			_audio.set_background_playing(true)
			_start_overlay.visible = false
			_end_overlay.visible = false
			if _running:
				_set_controls_enabled(true)
		GameStateManager.State.GAME_OVER, GameStateManager.State.VICTORY:
			_set_controls_enabled(false)
		GameStateManager.State.MENU:
			_audio.set_background_playing(false)
			_set_controls_enabled(false)
			_end_overlay.visible = false
			_start_overlay.visible = true


func _on_score_changed(_total_score: float, _goal: int) -> void:
	_update_score_display()
	if shop_panel != null and shop_panel.visible:
		shop_panel.refresh_balance()
	_refresh_undo_button()


func _update_score_display() -> void:
	if _score_label != null and game_state_manager != null:
		_score_label.text = (
			"Score: %d / %d"
			% [floori(game_state_manager.total_score), game_state_manager.score_goal]
		)


func _on_game_ended(victory: bool) -> void:
	_audio.play_result(victory)
	_set_controls_enabled(false)
	_end_overlay_score.text = (
		"Final Score: %d / %d"
		% [floori(game_state_manager.total_score), game_state_manager.score_goal]
	)
	_end_overlay_breakdown.text = _build_score_breakdown()
	if victory:
		_end_overlay_title.text = "Victory!"
		_end_overlay_title.add_theme_color_override("font_color", Color(0.3, 0.8, 0.3))
		_end_overlay_details.text = (
			"Goal reached in %d turns with %d harvests."
			% [game_state_manager.turns_reached, game_state_manager.harvest_count]
		)
	else:
		_end_overlay_title.text = "Game Over"
		_end_overlay_title.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
		if game_state_manager.lost_all_crops:
			_end_overlay_details.text = (
				"All crops were lost after %d turns." % game_state_manager.turns_reached
			)
		else:
			_end_overlay_details.text = (
				"Out of turns (%d). %d harvests. Finished with %d of %d points."
				% [
					game_state_manager.turn_limit,
					game_state_manager.harvest_count,
					floori(game_state_manager.total_score),
					game_state_manager.score_goal
				]
			)
	_end_overlay_button.text = "Play Again"
	_end_overlay.visible = true


func _build_score_breakdown() -> String:
	if game_state_manager == null or game_state_manager.crop_tally.is_empty():
		return "No harvests yet."
	var names: Dictionary = {
		SimulationEnums.CropType.SUGARCANE: "Sugarcane",
		SimulationEnums.CropType.RICE: "Rice",
		SimulationEnums.CropType.CORN: "Corn",
	}
	var lines: PackedStringArray = PackedStringArray()
	var keys: Array = game_state_manager.crop_tally.keys()
	keys.sort()
	for key: int in keys:
		var tally: GameStateManager.CropTally = (
			game_state_manager.crop_tally[key] as GameStateManager.CropTally
		)
		if tally == null:
			continue
		var crop_name: String = names.get(key, "Crop %d" % key) as String
		lines.append("%s: %d harvests - %d pts" % [crop_name, tally.count, roundi(tally.score)])
	return "\n".join(lines)


func _on_play_again_pressed() -> void:
	_end_overlay.visible = false
	if not farming_controller.initialize_field():
		_show_failure(farming_controller.last_error)
		return
	var configuration_error: String = farming_controller.last_error
	if farming_controller.shop_controller != null:
		farming_controller.shop_controller.clear_bag()
	treatment_controller.treatment_state = TreatmentState.new()
	game_state_manager.start_game()
	_show_action_configuration_error(configuration_error)


func _show_action_configuration_error(message: String) -> void:
	status_label.visible = not message.is_empty()
	if status_label.visible:
		status_label.text = message


func _on_actions_remaining_changed(remaining: int, max: int) -> void:
	_refresh_undo_button()
	if action_bar_view != null:
		action_bar_view.set_counts(remaining, max)
	if remaining <= 0:
		status_label.text = "No actions remaining. End turn to reset."
# gdlint: ignore=max-file-lines
