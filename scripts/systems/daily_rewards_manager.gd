extends Node

## Tracks the 7-day login streak, grace, and clock-rollback guard.

signal claim_availability_changed(can_claim: bool)
signal reward_claimed(day: int, coins: int, trail_id: String)
signal bonus_claimed(coins: int)

enum TileState { LOCKED, CLAIMABLE, CLAIMED }

const DAY_COUNT := 7
const COIN_REWARDS: Array[int] = [100, 150, 250, 400, 600, 900, 0]
const DAY7_FALLBACK_COINS := 1500
const DAY7_TRAIL_ID := "aurora"
const BONUS_COINS := 100
const CLOCK_SKEW_SECONDS := 120.0
const SECONDS_PER_DAY := 86400
const LAST_SEEN_PERSIST_SECONDS := 30.0

var streak_day: int = 1
var last_claim_day_key: String = ""
var total_claims: int = 0
var last_seen_unix: float = 0.0
var last_bonus_day_key: String = ""
var adjust_day_key: String = ""

var _clock_blocked: bool = false
var _can_claim: bool = false
var _tick: Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_copy_from_save()
	_tick = Timer.new()
	_tick.wait_time = 1.0
	_tick.autostart = true
	_tick.timeout.connect(_on_tick)
	add_child(_tick)
	evaluate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		evaluate()


func today_key() -> String:
	return Time.get_date_string_from_system(false)


func can_claim() -> bool:
	return _can_claim


func clock_blocked() -> bool:
	return _clock_blocked


func claimed_today() -> bool:
	return not last_claim_day_key.is_empty() and last_claim_day_key == today_key()


func can_claim_bonus() -> bool:
	if _clock_blocked:
		return false
	return last_bonus_day_key != today_key()


func seconds_until_next_day() -> int:
	var now: Dictionary = Time.get_datetime_dict_from_system(false)
	var elapsed := int(now.get("hour", 0)) * 3600
	elapsed += int(now.get("minute", 0)) * 60
	elapsed += int(now.get("second", 0))
	return maxi(SECONDS_PER_DAY - elapsed, 0)


func countdown_text() -> String:
	var remaining := seconds_until_next_day()
	var hours := remaining / 3600
	var minutes := (remaining % 3600) / 60
	var seconds := remaining % 60
	return "%02d:%02d:%02d" % [hours, minutes, seconds]


func reward_coins_for_day(day: int) -> int:
	if day < 1 or day > DAY_COUNT:
		return 0
	if day != DAY_COUNT:
		return COIN_REWARDS[day - 1]
	if SaveManager.is_trail_unlocked(DAY7_TRAIL_ID):
		return DAY7_FALLBACK_COINS
	return 0


func reward_trail_for_day(day: int) -> String:
	if day != DAY_COUNT:
		return ""
	if SaveManager.is_trail_unlocked(DAY7_TRAIL_ID):
		return ""
	return DAY7_TRAIL_ID


func tile_state(day: int) -> TileState:
	if day < 1 or day > DAY_COUNT:
		return TileState.LOCKED
	if day <= _claimed_through():
		return TileState.CLAIMED
	if _can_claim and day == streak_day:
		return TileState.CLAIMABLE
	return TileState.LOCKED


func evaluate() -> void:
	var today := today_key()
	var now := Time.get_unix_time_from_system()
	var rolled_back := _detect_rollback(today, now)
	var changed := false
	if rolled_back:
		if not _clock_blocked:
			_clock_blocked = true
			changed = true
	else:
		if _clock_blocked:
			_clock_blocked = false
			changed = true
		if now > last_seen_unix:
			var persist_seen := last_seen_unix <= 0.0
			persist_seen = persist_seen or (now - last_seen_unix) >= LAST_SEEN_PERSIST_SECONDS
			last_seen_unix = now
			if persist_seen:
				changed = true
		if _apply_rollover(today):
			changed = true
	var next_claim := (not _clock_blocked) and (not claimed_today())
	if next_claim != _can_claim:
		_can_claim = next_claim
		claim_availability_changed.emit(_can_claim)
	elif changed:
		claim_availability_changed.emit(_can_claim)
	if changed:
		_persist()
	SaveManager.refresh_daily_missions()


func claim() -> bool:
	evaluate()
	if not _can_claim:
		return false
	var day := streak_day
	var coins := reward_coins_for_day(day)
	var trail_id := reward_trail_for_day(day)
	if coins > 0:
		SaveManager.add_coins(coins)
	if not trail_id.is_empty():
		SaveManager.unlock_trail(trail_id)
	last_claim_day_key = today_key()
	total_claims += 1
	adjust_day_key = last_claim_day_key
	if streak_day >= DAY_COUNT:
		streak_day = 1
	else:
		streak_day += 1
	_can_claim = false
	_persist()
	claim_availability_changed.emit(false)
	reward_claimed.emit(day, coins, trail_id)
	return true


func grant_bonus() -> bool:
	evaluate()
	if not can_claim_bonus():
		return false
	SaveManager.add_coins(BONUS_COINS)
	last_bonus_day_key = today_key()
	_persist()
	bonus_claimed.emit(BONUS_COINS)
	return true


func _on_tick() -> void:
	evaluate()


func _copy_from_save() -> void:
	streak_day = clampi(SaveManager.daily_streak_day, 1, DAY_COUNT)
	last_claim_day_key = SaveManager.daily_last_claim_day_key
	total_claims = maxi(SaveManager.daily_total_claims, 0)
	last_seen_unix = maxf(SaveManager.daily_last_seen_unix, 0.0)
	last_bonus_day_key = SaveManager.daily_last_bonus_day_key
	adjust_day_key = SaveManager.daily_adjust_day_key


func _persist() -> void:
	SaveManager.store_daily_rewards(
		streak_day,
		last_claim_day_key,
		total_claims,
		last_seen_unix,
		last_bonus_day_key,
		adjust_day_key
	)


func _detect_rollback(today: String, now: float) -> bool:
	if last_seen_unix > 0.0 and now + CLOCK_SKEW_SECONDS < last_seen_unix:
		return true
	if last_claim_day_key.is_empty():
		return false
	return today < last_claim_day_key


func _apply_rollover(today: String) -> bool:
	if last_claim_day_key.is_empty():
		if streak_day == 1:
			return false
		streak_day = 1
		adjust_day_key = today
		return true
	if last_claim_day_key == today:
		return false
	if adjust_day_key == today:
		return false
	var gap := _day_gap(last_claim_day_key, today)
	if gap <= 0:
		return false
	if gap == 1:
		adjust_day_key = today
		return true
	if gap == 2:
		streak_day = maxi(streak_day - 1, 1)
	else:
		streak_day = 1
	adjust_day_key = today
	return true


func _day_gap(from_key: String, to_key: String) -> int:
	var from_unix := _day_key_to_unix(from_key)
	var to_unix := _day_key_to_unix(to_key)
	if from_unix <= 0 or to_unix <= 0:
		return 0
	return int((to_unix - from_unix) / SECONDS_PER_DAY)


func _day_key_to_unix(key: String) -> int:
	var parts := key.split("-")
	if parts.size() != 3:
		return 0
	var stamp: Dictionary = {
		"year": int(parts[0]),
		"month": int(parts[1]),
		"day": int(parts[2]),
		"hour": 0,
		"minute": 0,
		"second": 0,
	}
	return Time.get_unix_time_from_datetime_dict(stamp)


func _claimed_through() -> int:
	if claimed_today() and streak_day == 1 and total_claims > 0:
		return DAY_COUNT
	return streak_day - 1
