extends RefCounted
## Isolates older gameplay tests from authored terrain and random encounters.
## Never saves or modifies shared resources.


static func prepare(
	scene: FieldPrototypePresenter,
	plantable_bands: bool = true,
	stock_tools: bool = true,
	live_currency: bool = false
) -> void:
	if not live_currency:
		_prepare_test_wallet(scene, stock_tools)
	if plantable_bands:
		scene.farming_controller.terrain_bands = [
			SimulationEnums.TerrainType.DRY_SOIL,
			SimulationEnums.TerrainType.PADDY_MUD,
			SimulationEnums.TerrainType.GRASS
		]
	var activation: DiseaseActivationController = (
		scene.turn_controller.disease_activation_controller
	)
	if activation != null and activation.policy != null:
		activation.policy = activation.policy.duplicate() as DiseaseActivationPolicy
		activation.policy.enabled = false
	if scene.game_state_manager != null:
		scene.game_state_manager.turn_limit = 10000
		scene.game_state_manager.score_goal = 10000


static func _prepare_test_wallet(scene: FieldPrototypePresenter, stock_tools: bool) -> void:
	var wallet: Array[int] = [10000]
	var shop := ShopController.new(
		scene.shop_catalog,
		func() -> int: return wallet[0],
		func(amount: int) -> bool:
			if wallet[0] < amount:
				return false
			wallet[0] -= amount
			return true
	)
	scene.farming_controller.shop_controller = shop
	if stock_tools:
		for item: ShopItemData in scene.shop_catalog.items:
			var total: int = item.unit_price * 100
			wallet[0] += total
			var stocked: bool = shop.purchase(item.item_id, 100, total)
			assert(stocked, "Could not stock the gameplay test fixture.")


static func start(scene: FieldPrototypePresenter) -> void:
	scene._on_start_pressed()


## Give Godot's audio thread time to mix queued playback and release stopped streams.
static func drain_field_audio(scene: FieldPrototypePresenter) -> void:
	var tree := scene.get_tree()
	await tree.create_timer(0.1).timeout
	scene._audio.stop()
	await tree.create_timer(0.1).timeout
