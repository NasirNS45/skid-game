extends Node

## Tracks lifetime and per-run milestones, then pays out only on CLAIM.

signal achievement_unlocked(id: String, title: String, reward_coins: int)
signal achievement_claimed(id: String, coins: int, xp: int)
signal claim_availability_changed(has_unclaimed: bool)
signal progress_changed

enum MilestoneState { LOCKED, CLAIMABLE, CLAIMED }

const CATALOG: Array[Dictionary] = [
	{
		"id": "drift_run_200",
		"title": "LONG SLIDE",
		"description": "Drift 200 m in one run",
		"stat": "drift_run",
		"target": 200,
		"reward_coins": 60,
		"reward_xp": 10,
	},
	{
		"id": "drift_life_1000",
		"title": "SMOKE TRAIL",
		"description": "Drift 1000 m lifetime",
		"stat": "drift_life",
		"target": 1000,
		"reward_coins": 120,
		"reward_xp": 20,
	},
	{
		"id": "coins_life_500",
		"title": "COIN MAGNET",
		"description": "Earn 500 coins lifetime",
		"stat": "coins_life",
		"target": 500,
		"reward_coins": 80,
		"reward_xp": 15,
	},
	{
		"id": "coins_run_80",
		"title": "FULL POCKETS",
		"description": "Collect 80 coins in one run",
		"stat": "coins_run",
		"target": 80,
		"reward_coins": 70,
		"reward_xp": 12,
	},
	{
		"id": "close_life_25",
		"title": "CLOSE SHAVE",
		"description": "Score 25 close calls",
		"stat": "close_life",
		"target": 25,
		"reward_coins": 90,
		"reward_xp": 15,
	},
	{
		"id": "close_run_5",
		"title": "THREAD THE NEEDLE",
		"description": "Score 5 close calls in one run",
		"stat": "close_run",
		"target": 5,
		"reward_coins": 75,
		"reward_xp": 12,
	},
	{
		"id": "tracks_all_4",
		"title": "CIRCUIT TOUR",
		"description": "Set a best on every track",
		"stat": "tracks",
		"target": 4,
		"reward_coins": 150,
		"reward_xp": 25,
	},
	{
		"id": "rank_drifter",
		"title": "CERTIFIED DRIFTER",
		"description": "Reach Drifter rank",
		"stat": "rank",
		"target": 1,
		"reward_coins": 100,
		"reward_xp": 20,
	},
]

var _run_close_calls: int = 0
var _run_drift: float = 0.0
var _run_coins: int = 0
var _committed_run_drift: float = 0.0
var _live_unlocks: bool = false
var _has_unclaimed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.prune_unknown_achievements(catalog_ids())
	EventBus.run_started.connect(_on_run_started)
	EventBus.close_call.connect(_on_close_call)
	EventBus.run_breakdown_changed.connect(_on_run_breakdown)
	EventBus.run_recorded.connect(_on_run_recorded)
	EventBus.crashed.connect(_on_crashed)
	EventBus.rank_changed.connect(_on_rank_changed)
	EventBus.wallet_changed.connect(_on_wallet_changed)
	evaluate(false)
	_live_unlocks = true


func catalog_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for entry: Dictionary in CATALOG:
		ids.append(str(entry.get("id", "")))
	return ids


func catalog() -> Array[Dictionary]:
	return CATALOG


func has_unclaimed() -> bool:
	return _has_unclaimed


func is_unlocked(id: String) -> bool:
	return SaveManager.achievement_unlocked.has(id)


func is_claimed(id: String) -> bool:
	return SaveManager.achievement_claimed.has(id)


func milestone_state(id: String) -> MilestoneState:
	if is_claimed(id):
		return MilestoneState.CLAIMED
	if is_unlocked(id):
		return MilestoneState.CLAIMABLE
	return MilestoneState.LOCKED


func nearest_locked_progress() -> Dictionary:
	var best_id := ""
	var best_ratio := 0.0
	for entry: Dictionary in CATALOG:
		var id := str(entry.get("id", ""))
		if id.is_empty() or milestone_state(id) != MilestoneState.LOCKED:
			continue
		var ratio: float = float(progress_of(id)) / float(target_of(id))
		if ratio <= best_ratio:
			continue
		best_ratio = ratio
		best_id = id
	if best_id.is_empty():
		return {}
	return {
		"id": best_id,
		"title": title_of(best_id),
		"ratio": best_ratio,
	}


func progress_of(id: String) -> int:
	var entry := _entry_of(id)
	if entry.is_empty():
		return 0
	return mini(_stat_value(str(entry.get("stat", ""))), target_of(id))


func target_of(id: String) -> int:
	var entry := _entry_of(id)
	if entry.is_empty():
		return 1
	return maxi(int(entry.get("target", 1)), 1)


func title_of(id: String) -> String:
	return str(_entry_of(id).get("title", id))


func description_of(id: String) -> String:
	return str(_entry_of(id).get("description", ""))


func reward_coins_of(id: String) -> int:
	return maxi(int(_entry_of(id).get("reward_coins", 0)), 0)


func reward_xp_of(id: String) -> int:
	return maxi(int(_entry_of(id).get("reward_xp", 0)), 0)


func evaluate(emit_live: bool = true) -> void:
	var unlocked_now := false
	for entry: Dictionary in CATALOG:
		var id := str(entry.get("id", ""))
		if id.is_empty() or is_unlocked(id):
			continue
		if progress_of(id) < target_of(id):
			continue
		SaveManager.achievement_unlocked.append(id)
		unlocked_now = true
		if emit_live and _live_unlocks:
			achievement_unlocked.emit(id, title_of(id), reward_coins_of(id))
	if unlocked_now:
		_persist()
	_refresh_unclaimed()
	progress_changed.emit()


func claim(id: String) -> bool:
	if not is_unlocked(id) or is_claimed(id):
		return false
	var coins := reward_coins_of(id)
	var xp := reward_xp_of(id)
	SaveManager.achievement_claimed.append(id)
	_persist()
	if coins > 0:
		SaveManager.add_coins(coins)
	if xp > 0:
		SaveManager.add_driver_xp(xp)
	_refresh_unclaimed()
	achievement_claimed.emit(id, coins, xp)
	progress_changed.emit()
	evaluate(true)
	return true


func _on_run_started() -> void:
	_run_close_calls = 0
	_run_drift = 0.0
	_run_coins = 0
	_committed_run_drift = 0.0
	evaluate(true)


func _on_close_call(_world_position: Vector2, _amount: int, _multiplier: int) -> void:
	_run_close_calls += 1
	SaveManager.achievement_lifetime_close_calls += 1
	if _run_close_calls > SaveManager.achievement_best_run_close_calls:
		SaveManager.achievement_best_run_close_calls = _run_close_calls
	_persist()
	evaluate(true)


func _on_run_breakdown(_pickup_coins: int, total_coins: int, drift_distance: float, _peak_multiplier: int) -> void:
	_run_coins = maxi(total_coins, 0)
	_run_drift = maxf(drift_distance, 0.0)
	var changed := false
	if _run_drift > SaveManager.achievement_best_run_drift:
		SaveManager.achievement_best_run_drift = _run_drift
		changed = true
	if _run_coins > SaveManager.achievement_best_run_coins:
		SaveManager.achievement_best_run_coins = _run_coins
		changed = true
	if changed:
		_persist()
	evaluate(true)


func _on_run_recorded(_distance: float, _is_record: bool) -> void:
	evaluate(true)


func _on_crashed() -> void:
	_commit_run_drift()
	_persist()
	evaluate(true)


func _on_rank_changed() -> void:
	evaluate(true)


func _on_wallet_changed(_total_coins: int) -> void:
	evaluate(true)


func _commit_run_drift() -> void:
	var delta := _run_drift - _committed_run_drift
	if delta <= 0.0:
		return
	SaveManager.achievement_lifetime_drift += delta
	_committed_run_drift = _run_drift


func _stat_value(stat: String) -> int:
	match stat:
		"drift_run":
			return int(SaveManager.achievement_best_run_drift / 10.0)
		"drift_life":
			return int(SaveManager.achievement_lifetime_drift / 10.0)
		"coins_life":
			return SaveManager.achievement_lifetime_coins
		"coins_run":
			return SaveManager.achievement_best_run_coins
		"close_life":
			return SaveManager.achievement_lifetime_close_calls
		"close_run":
			return SaveManager.achievement_best_run_close_calls
		"tracks":
			return _tracks_with_best()
		"rank":
			if SaveManager.rank_index() >= 2:
				return 1
			return 0
		_:
			return 0


func _tracks_with_best() -> int:
	var count := 0
	for info: TrackSelect.TrackInfo in TrackSelect.tracks():
		if SaveManager.track_best(info.id) > 0.0:
			count += 1
	return count


func _entry_of(id: String) -> Dictionary:
	for entry: Dictionary in CATALOG:
		if str(entry.get("id", "")) == id:
			return entry
	return {}


func _persist() -> void:
	SaveManager.store_achievements(
		SaveManager.achievement_lifetime_coins,
		SaveManager.achievement_lifetime_close_calls,
		SaveManager.achievement_lifetime_drift,
		SaveManager.achievement_best_run_drift,
		SaveManager.achievement_best_run_coins,
		SaveManager.achievement_best_run_close_calls,
		SaveManager.achievement_unlocked,
		SaveManager.achievement_claimed
	)


func _refresh_unclaimed() -> void:
	var next := false
	for unlocked_id: String in SaveManager.achievement_unlocked:
		if SaveManager.achievement_claimed.has(unlocked_id):
			continue
		next = true
		break
	if next == _has_unclaimed:
		return
	_has_unclaimed = next
	claim_availability_changed.emit(_has_unclaimed)
