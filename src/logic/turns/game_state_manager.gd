class_name GameStateManager
extends Node
## Meta game state machine. Gates player interaction and tracks win/lose conditions.
## The presenter creates this node if one is not assigned in the Inspector.

signal state_changed(old_state: State, new_state: State)
signal score_changed(total_score: float, goal: int)
signal game_ended(victory: bool)
signal harvest_totals_edited

enum State { MENU, PLAYING, GAME_OVER, VICTORY }

## Maximum turns before the game is lost. Zero means unlimited turns.
@export var turn_limit: int = 0
## Total harvest score required to win.
@export var score_goal: int = 5000

var current_state: State = State.MENU
var total_score: float = 0.0
var harvest_count: int = 0
var turns_reached: int = 0
var lost_all_crops: bool = false
## Per-crop tally keyed by crop_type (int); values are CropTally instances.
var crop_tally: Dictionary = {}


## Mutable per-crop harvest totals used by the results screen.
class CropTally:
	extends RefCounted
	var count: int = 0
	var score: float = 0.0


func start_game() -> void:
	total_score = 0.0
	harvest_count = 0
	turns_reached = 0
	lost_all_crops = false
	crop_tally.clear()
	harvest_totals_edited.emit()
	transition_to(State.PLAYING)
	score_changed.emit(total_score, score_goal)


func record_harvest(result: HarvestResult) -> void:
	var previous: State = current_state
	if commit_harvest(result):
		harvest_totals_edited.emit()
		publish_harvest(previous)


## Commit accounting with the field transaction before notifying observers.
func commit_harvest(result: HarvestResult) -> bool:
	if not is_playing() or result == null or not result.success:
		return false
	total_score += result.score
	harvest_count += 1
	var key: int = result.crop_type
	var tally: CropTally = crop_tally.get(key) as CropTally
	if tally == null:
		tally = CropTally.new()
		crop_tally[key] = tally
	tally.count += 1
	tally.score += result.score
	if total_score >= score_goal:
		current_state = State.VICTORY
	return true


func publish_harvest(previous: State) -> void:
	score_changed.emit(total_score, score_goal)
	if previous != current_state and current_state == State.VICTORY:
		state_changed.emit(previous, current_state)
		game_ended.emit(true)


func spendable_harvest_points() -> int:
	return floori(total_score) if is_playing() else -1


## Checkout publishes the score change after the purchased items are granted.
func try_debit_harvest_points(amount: int) -> bool:
	if amount <= 0 or amount > spendable_harvest_points():
		return false
	total_score -= amount
	return true


func publish_harvest_points_spent() -> void:
	score_changed.emit(total_score, score_goal)


func capture_harvest_totals() -> Dictionary:
	var tallies: Dictionary = {}
	for key: int in crop_tally:
		var tally: CropTally = crop_tally[key]
		tallies[key] = [tally.count, tally.score]
	return {"score": total_score, "count": harvest_count, "tallies": tallies}


func restore_harvest_totals(snapshot: Dictionary) -> void:
	total_score = snapshot["score"]
	harvest_count = snapshot["count"]
	var tallies: Dictionary = snapshot["tallies"]
	crop_tally.clear()
	for key: int in tallies:
		var tally: CropTally = CropTally.new()
		tally.count = tallies[key][0]
		tally.score = tallies[key][1]
		crop_tally[key] = tally


func has_reached_turn_limit(turn_index: int) -> bool:
	return turn_limit > 0 and turn_index >= turn_limit


func check_turn_limit(turn_index: int) -> void:
	record_completed_turn(turn_index, false)


func record_completed_turn(turn_index: int, all_crops_lost: bool) -> void:
	turns_reached = turn_index
	if is_playing() and (all_crops_lost or has_reached_turn_limit(turn_index)):
		lost_all_crops = all_crops_lost
		transition_to(State.GAME_OVER)
		game_ended.emit(false)


func transition_to(new_state: State) -> void:
	if new_state == current_state:
		return
	var old := current_state
	current_state = new_state
	state_changed.emit(old, new_state)


func is_playing() -> bool:
	return current_state == State.PLAYING
