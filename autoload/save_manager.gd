extends Node

const SAVE_PATH := "user://save.cfg"
const SAVE_TEMP_PATH := "user://save.cfg.tmp"
const LEGACY_USER_DIR_NAME := "Arcade Drift"
const SAVE_VERSION := 2
const _SECTION := "progress"
const STARTER_ID := "starter"
const SLOT_COUNT := 3
const SLOT_REWARDS: Array[int] = [50, 75, 100]
const FREE_AD_COINS := 100
const FREE_AD_COINS_DAILY_CAP := 3
const CLOCK_SKEW_SECONDS := 120.0
const MISSION_IDS: Array[String] = [
	"coins",
	"near_miss",
	"drift_zone",
	"distance",
	"turbo",
	"close_call",
]
const MISSION_LABELS: Array[String] = [
	"Collect 30 Coins",
	"Get 3 Near Misses",
	"Clear 2 Drift Zones",
	"Reach 300 m in one run",
	"Trigger 2 Turbo Pads",
	"Score 2 Close Calls",
]
const MISSION_TARGETS: Array[int] = [30, 3, 2, 300, 2, 2]
const RANK_NAMES: Array[String] = [
	"Rookie",
	"Street",
	"Drifter",
	"Pro",
	"Ace",
	"Legend",
]
const RANK_XP: Array[int] = [0, 150, 400, 800, 1400, 2200]

var total_coins: int = 0
var best_distance: float = 0.0
var selected_skin: String = STARTER_ID
var unlocked_skins: PackedStringArray = PackedStringArray([STARTER_ID])
var ad_unlock_progress: Dictionary = {}
var ads_removed: bool = false
# Highest coin price acknowledged in the garage. Not the wallet, so the next price can still badge.
var seen_coins_for_badge: int = 0
var driver_xp: int = 0
var _track_best: Dictionary = {}
# Claimed mission XP since launch. Kept off the save so results can show it without changing rank pace.
var session_xp: int = 0
var selected_trail: String = DriftTrails.STARTER_ID
var unlocked_trails: PackedStringArray = PackedStringArray([DriftTrails.STARTER_ID])
var sfx_enabled: bool = true
var haptics_enabled: bool = true
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var daily_streak_day: int = 1
var daily_last_claim_day_key: String = ""
var daily_total_claims: int = 0
var daily_last_seen_unix: float = 0.0
var daily_last_bonus_day_key: String = ""
var daily_adjust_day_key: String = ""
var achievement_lifetime_coins: int = 0
var achievement_lifetime_close_calls: int = 0
var achievement_lifetime_drift: float = 0.0
var achievement_best_run_drift: float = 0.0
var achievement_best_run_coins: int = 0
var achievement_best_run_close_calls: int = 0
var achievement_unlocked: PackedStringArray = PackedStringArray()
var achievement_claimed: PackedStringArray = PackedStringArray()
var tutorial_completed: bool = false
# Session-only. Settings replay uses this; it is never written to save.cfg.
var tutorial_replay_requested: bool = false
var selected_track_id: String = ""
var mission_day_key: String = ""
var free_ad_coins_day_key: String = ""
var free_ad_coins_count: int = 0
var _missions: Array[Mission] = []
var _save_dirty: bool = false
var _defer_saves: bool = false


func _enter_tree() -> void:
	# AudioManager is a later autoload and copies these flags in its _ready.
	_load()


func _ready() -> void:
	EventBus.coin_collected.connect(_on_coin_collected)
	EventBus.near_miss.connect(_on_near_miss)
	EventBus.close_call.connect(_on_close_call)
	EventBus.drift_zone_cleared.connect(_on_drift_zone)
	EventBus.turbo_pad_triggered.connect(_on_turbo_pad)
	EventBus.distance_changed.connect(_on_distance_changed)
	EventBus.run_started.connect(_on_run_started)
	EventBus.crashed.connect(_on_crashed)
	EventBus.run_ended.connect(_on_run_ended)


func _notification(what: int) -> void:
	if (
			what == NOTIFICATION_APPLICATION_PAUSED
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT
			or what == NOTIFICATION_WM_CLOSE_REQUEST
	):
		flush_save()
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		refresh_daily_missions()


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	total_coins += amount
	achievement_lifetime_coins += amount
	_mark_dirty()
	EventBus.wallet_changed.emit(total_coins)


func flush_save() -> void:
	_defer_saves = false
	if not _save_dirty:
		return
	_save()


func today_key() -> String:
	return Time.get_date_string_from_system(false)


func can_claim_free_ad_coins() -> bool:
	_refresh_free_ad_day()
	return free_ad_coins_count < FREE_AD_COINS_DAILY_CAP


func free_ad_coins_remaining() -> int:
	_refresh_free_ad_day()
	return maxi(FREE_AD_COINS_DAILY_CAP - free_ad_coins_count, 0)


func grant_free_ad_coins() -> bool:
	if not can_claim_free_ad_coins():
		return false
	free_ad_coins_count += 1
	add_coins(FREE_AD_COINS)
	return true


func refresh_daily_missions() -> void:
	if _clock_rolled_back():
		return
	var today := today_key()
	if mission_day_key == today:
		return
	if mission_day_key.is_empty():
		mission_day_key = today
		_mark_dirty()
		return
	if today < mission_day_key:
		return
	for slot in SLOT_COUNT:
		_roll_into(slot)
	mission_day_key = today
	_save()
	EventBus.missions_changed.emit()


func mark_tutorial_completed() -> void:
	if tutorial_completed:
		return
	tutorial_completed = true
	_mark_dirty()


func award_tutorial_bonus(amount: int) -> void:
	# First-run handoff only. Replay and skip must not pay this again.
	if tutorial_completed or amount <= 0:
		return
	tutorial_completed = true
	add_coins(amount)


func request_tutorial_replay() -> void:
	tutorial_replay_requested = true


func consume_tutorial_replay() -> bool:
	if not tutorial_replay_requested:
		return false
	tutorial_replay_requested = false
	return true


func reset_to_new_user() -> void:
	_apply_fresh_defaults()
	_ensure_starter()
	_ensure_trails()
	_ensure_missions()
	_ensure_achievements()
	if FileAccess.file_exists(SAVE_PATH):
		var remove_err: Error = DirAccess.remove_absolute(SAVE_PATH)
		if remove_err != OK:
			push_warning("Could not delete save file before reset.")
	if FileAccess.file_exists(SAVE_TEMP_PATH):
		DirAccess.remove_absolute(SAVE_TEMP_PATH)
	_save()
	EventBus.wallet_changed.emit(total_coins)
	EventBus.rank_changed.emit()
	EventBus.missions_changed.emit()


func spend_coins(amount: int) -> bool:
	if amount <= 0 or total_coins < amount:
		return false
	total_coins -= amount
	_mark_dirty()
	EventBus.wallet_changed.emit(total_coins)
	return true


func store_daily_rewards(
	streak_day: int,
	last_claim_day_key: String,
	total_claims: int,
	last_seen_unix: float,
	last_bonus_day_key: String,
	adjust_day_key: String
) -> void:
	daily_streak_day = clampi(streak_day, 1, 7)
	daily_last_claim_day_key = last_claim_day_key
	daily_total_claims = maxi(total_claims, 0)
	daily_last_seen_unix = maxf(last_seen_unix, 0.0)
	daily_last_bonus_day_key = last_bonus_day_key
	daily_adjust_day_key = adjust_day_key
	_mark_dirty()


func store_achievements(
	lifetime_coins: int,
	lifetime_close_calls: int,
	lifetime_drift: float,
	best_run_drift: float,
	best_run_coins: int,
	best_run_close_calls: int,
	unlocked: PackedStringArray,
	claimed: PackedStringArray
) -> void:
	achievement_lifetime_coins = maxi(lifetime_coins, 0)
	achievement_lifetime_close_calls = maxi(lifetime_close_calls, 0)
	achievement_lifetime_drift = maxf(lifetime_drift, 0.0)
	achievement_best_run_drift = maxf(best_run_drift, 0.0)
	achievement_best_run_coins = maxi(best_run_coins, 0)
	achievement_best_run_close_calls = maxi(best_run_close_calls, 0)
	achievement_unlocked = _unique_ids(unlocked)
	achievement_claimed = _unique_ids(claimed)
	_ensure_achievements()
	_mark_dirty()


func add_driver_xp(amount: int) -> void:
	if amount <= 0:
		return
	driver_xp += amount
	session_xp += amount
	_mark_dirty()
	EventBus.rank_changed.emit()


func set_sfx_enabled(enabled: bool) -> void:
	if sfx_enabled == enabled:
		return
	sfx_enabled = enabled
	AudioManager.apply_saved_settings()
	_mark_dirty()


func set_haptics_enabled(enabled: bool) -> void:
	if haptics_enabled == enabled:
		return
	haptics_enabled = enabled
	_mark_dirty()


func set_music_volume(volume: float) -> void:
	var clamped := clampf(volume, 0.0, 1.0)
	if is_equal_approx(music_volume, clamped):
		AudioManager.apply_saved_settings()
		return
	music_volume = clamped
	AudioManager.apply_saved_settings()
	_mark_dirty()


func set_sfx_volume(volume: float) -> void:
	var clamped := clampf(volume, 0.0, 1.0)
	if is_equal_approx(sfx_volume, clamped):
		AudioManager.apply_saved_settings()
		return
	sfx_volume = clamped
	AudioManager.apply_saved_settings()
	_mark_dirty()


func set_ads_removed() -> void:
	if ads_removed:
		return
	ads_removed = true
	_mark_dirty()


func clear_ads_removed() -> void:
	if not ads_removed:
		return
	ads_removed = false
	_mark_dirty()


func set_selected_track(track_id: String) -> void:
	if track_id.is_empty() or selected_track_id == track_id:
		return
	selected_track_id = track_id
	_mark_dirty()


func record_distance(distance: float) -> void:
	if distance <= best_distance:
		return
	best_distance = distance
	_mark_dirty()


func track_best(id: String) -> float:
	return float(_track_best.get(id, 0.0))


func record_track_distance(id: String, distance: float) -> void:
	if id.is_empty() or distance <= track_best(id):
		return
	_track_best[id] = distance
	_mark_dirty()


func is_skin_unlocked(id: String) -> bool:
	if id == STARTER_ID:
		return true
	return unlocked_skins.has(id)


func unlock_skin(id: String) -> void:
	if id.is_empty() or unlocked_skins.has(id):
		return
	unlocked_skins.append(id)
	_mark_dirty()


func select_skin(id: String) -> void:
	if not is_skin_unlocked(id) or selected_skin == id:
		return
	selected_skin = id
	_mark_dirty()


func is_trail_unlocked(id: String) -> bool:
	if id == DriftTrails.STARTER_ID:
		return true
	return unlocked_trails.has(id)


func unlock_trail(id: String) -> void:
	if id.is_empty() or unlocked_trails.has(id):
		return
	unlocked_trails.append(id)
	_mark_dirty()


func select_trail(id: String) -> void:
	if not is_trail_unlocked(id) or selected_trail == id:
		return
	selected_trail = id
	_mark_dirty()


func acknowledge_garage_badge() -> void:
	var crossed := _highest_coin_price_at_or_below(total_coins)
	var next := maxi(seen_coins_for_badge, crossed)
	if next == seen_coins_for_badge:
		return
	seen_coins_for_badge = next
	_mark_dirty()


func mission_label(slot: int) -> String:
	return _label_of(_missions[slot].id)


func mission_progress(slot: int) -> int:
	return _missions[slot].progress


func mission_target(slot: int) -> int:
	return _target_of(_missions[slot].id)


func mission_reward(slot: int) -> int:
	return SLOT_REWARDS[slot]


func mission_ready(slot: int) -> bool:
	return _missions[slot].progress >= _target_of(_missions[slot].id)


func claim_mission(slot: int, doubled: bool) -> int:
	if slot < 0 or slot >= SLOT_COUNT or not mission_ready(slot):
		return 0
	var base := mission_reward(slot)
	var payout := base * (2 if doubled else 1)
	driver_xp += base
	session_xp += base
	_roll_into(slot)
	add_coins(payout)
	EventBus.missions_changed.emit()
	EventBus.rank_changed.emit()
	return payout


func rank_name() -> String:
	return RANK_NAMES[rank_index()]


func rank_next_name() -> String:
	var index := rank_index()
	if index >= RANK_NAMES.size() - 1:
		return ""
	return RANK_NAMES[index + 1]


func rank_index() -> int:
	var index := 0
	for i in RANK_XP.size():
		if driver_xp >= RANK_XP[i]:
			index = i
	return index


func rank_ratio() -> float:
	var index := rank_index()
	if index >= RANK_XP.size() - 1:
		return 1.0
	var start := RANK_XP[index]
	var span := RANK_XP[index + 1] - start
	if span <= 0:
		return 1.0
	return clampf(float(driver_xp - start) / float(span), 0.0, 1.0)


func rank_next_xp() -> int:
	var index := rank_index()
	if index >= RANK_XP.size() - 1:
		return RANK_XP[index]
	return RANK_XP[index + 1]


func rank_xp_into_tier() -> int:
	return maxi(driver_xp - RANK_XP[rank_index()], 0)


func get_ad_progress(id: String) -> int:
	return int(ad_unlock_progress.get(id, 0))


func add_ad_progress(id: String) -> int:
	var next: int = int(ad_unlock_progress.get(id, 0)) + 1
	ad_unlock_progress[id] = next
	_mark_dirty()
	return next


func _on_coin_collected(base_value: int) -> void:
	_add_progress("coins", base_value, true)


func _on_near_miss(_world_position: Vector2, _amount: int, _multiplier: int) -> void:
	_add_progress("near_miss", 1, true)


func _on_close_call(_world_position: Vector2, _amount: int, _multiplier: int) -> void:
	_add_progress("close_call", 1, true)


func _on_drift_zone(_world_position: Vector2, _amount: int, _multiplier: int) -> void:
	_add_progress("drift_zone", 1, true)


func _on_turbo_pad() -> void:
	_add_progress("turbo", 1, true)


func _on_distance_changed(distance: float) -> void:
	var meters := int(distance / 10.0)
	var changed := false
	var finished := false
	for mission: Mission in _missions:
		if mission.id != "distance":
			continue
		var target := _target_of("distance")
		if mission.progress >= target:
			continue
		var next := mini(meters, target)
		if next == mission.progress:
			continue
		mission.progress = next
		changed = true
		if next >= target:
			finished = true
	if not changed:
		return
	if finished:
		_mark_dirty()
	EventBus.missions_changed.emit()


func _on_run_started() -> void:
	_defer_saves = true
	_clear_unfinished_distance()


func _on_crashed() -> void:
	_clear_unfinished_distance()
	flush_save()


func _on_run_ended() -> void:
	flush_save()


func _clear_unfinished_distance() -> void:
	var changed := false
	for mission: Mission in _missions:
		if mission.id != "distance":
			continue
		if mission.progress >= _target_of("distance"):
			continue
		if mission.progress == 0:
			continue
		mission.progress = 0
		changed = true
	if not changed:
		return
	EventBus.missions_changed.emit()


func _add_progress(kind: String, amount: int, persist: bool) -> void:
	if amount <= 0:
		return
	var changed := false
	var finished := false
	for mission: Mission in _missions:
		if mission.id != kind:
			continue
		var target := _target_of(kind)
		if mission.progress >= target:
			continue
		mission.progress = mini(mission.progress + amount, target)
		changed = true
		if mission.progress >= target:
			finished = true
	if not changed:
		return
	if persist or finished:
		_mark_dirty()
	EventBus.missions_changed.emit()


func _highest_coin_price_at_or_below(coins: int) -> int:
	var crossed := 0
	for skin: CarSkins.CarDesign in CarSkins.all():
		if skin.unlock_rule != CarSkins.UnlockRule.COINS:
			continue
		if skin.price <= 0 or skin.price > coins:
			continue
		if skin.price > crossed:
			crossed = skin.price
	for trail: DriftTrails.TrailStyle in DriftTrails.all():
		if trail.unlock_rule != DriftTrails.UnlockRule.COINS:
			continue
		if trail.price <= 0 or trail.price > coins:
			continue
		if trail.price > crossed:
			crossed = trail.price
	return crossed


func _apply_fresh_defaults() -> void:
	total_coins = 0
	best_distance = 0.0
	selected_skin = STARTER_ID
	unlocked_skins = PackedStringArray([STARTER_ID])
	ad_unlock_progress = {}
	ads_removed = false
	seen_coins_for_badge = 0
	driver_xp = 0
	_track_best.clear()
	session_xp = 0
	selected_trail = DriftTrails.STARTER_ID
	unlocked_trails = PackedStringArray([DriftTrails.STARTER_ID])
	sfx_enabled = true
	haptics_enabled = true
	music_volume = 0.8
	sfx_volume = 1.0
	daily_streak_day = 1
	daily_last_claim_day_key = ""
	daily_total_claims = 0
	daily_last_seen_unix = 0.0
	daily_last_bonus_day_key = ""
	daily_adjust_day_key = ""
	achievement_lifetime_coins = 0
	achievement_lifetime_close_calls = 0
	achievement_lifetime_drift = 0.0
	achievement_best_run_drift = 0.0
	achievement_best_run_coins = 0
	achievement_best_run_close_calls = 0
	achievement_unlocked = PackedStringArray()
	achievement_claimed = PackedStringArray()
	tutorial_completed = false
	tutorial_replay_requested = false
	selected_track_id = ""
	mission_day_key = ""
	free_ad_coins_day_key = ""
	free_ad_coins_count = 0
	_save_dirty = false
	_defer_saves = false
	_missions.clear()


func _load() -> void:
	_import_legacy_desktop_save()
	var config := ConfigFile.new()
	var err: int = config.load(SAVE_PATH)
	if err != OK:
		_ensure_starter()
		_ensure_trails()
		_ensure_missions()
		_ensure_achievements()
		_save()
		return
	total_coins = int(config.get_value(_SECTION, "total_coins", 0))
	best_distance = float(config.get_value(_SECTION, "best_distance", 0.0))
	selected_skin = str(config.get_value(_SECTION, "selected_skin", STARTER_ID))
	unlocked_skins = PackedStringArray()
	var stored_skins: Variant = config.get_value(_SECTION, "unlocked_skins", [])
	if stored_skins is Array:
		for entry: Variant in stored_skins:
			var skin_id := str(entry)
			if skin_id.is_empty() or unlocked_skins.has(skin_id):
				continue
			unlocked_skins.append(skin_id)
	ad_unlock_progress = {}
	var stored_ads: Variant = config.get_value(_SECTION, "ad_unlock_progress", {})
	if stored_ads is Dictionary:
		for key: Variant in stored_ads.keys():
			ad_unlock_progress[str(key)] = int(stored_ads[key])
	ads_removed = bool(config.get_value(_SECTION, "ads_removed", false))
	sfx_enabled = bool(config.get_value(_SECTION, "sfx_enabled", true))
	haptics_enabled = bool(config.get_value(_SECTION, "haptics_enabled", true))
	music_volume = clampf(float(config.get_value(_SECTION, "music_volume", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value(_SECTION, "sfx_volume", 1.0)), 0.0, 1.0)
	seen_coins_for_badge = int(config.get_value(_SECTION, "seen_coins_for_badge", 0))
	driver_xp = maxi(int(config.get_value(_SECTION, "driver_xp", 0)), 0)
	_track_best.clear()
	for info: TrackSelect.TrackInfo in TrackSelect.tracks():
		var key := "track_best/%s" % info.id
		_track_best[info.id] = float(config.get_value(_SECTION, key, 0.0))
	daily_streak_day = clampi(int(config.get_value(_SECTION, "daily_streak_day", 1)), 1, 7)
	daily_last_claim_day_key = str(config.get_value(_SECTION, "daily_last_claim_day_key", ""))
	daily_total_claims = maxi(int(config.get_value(_SECTION, "daily_total_claims", 0)), 0)
	daily_last_seen_unix = maxf(float(config.get_value(_SECTION, "daily_last_seen_unix", 0.0)), 0.0)
	daily_last_bonus_day_key = str(config.get_value(_SECTION, "daily_last_bonus_day_key", ""))
	daily_adjust_day_key = str(config.get_value(_SECTION, "daily_adjust_day_key", ""))
	if config.has_section_key(_SECTION, "achievement_lifetime_coins"):
		achievement_lifetime_coins = maxi(int(config.get_value(_SECTION, "achievement_lifetime_coins", 0)), 0)
	else:
		# Old saves never tracked lifetime earnings, so seed from the current wallet.
		achievement_lifetime_coins = maxi(total_coins, 0)
	achievement_lifetime_close_calls = maxi(
		int(config.get_value(_SECTION, "achievement_lifetime_close_calls", 0)),
		0
	)
	achievement_lifetime_drift = maxf(float(config.get_value(_SECTION, "achievement_lifetime_drift", 0.0)), 0.0)
	achievement_best_run_drift = maxf(float(config.get_value(_SECTION, "achievement_best_run_drift", 0.0)), 0.0)
	achievement_best_run_coins = maxi(int(config.get_value(_SECTION, "achievement_best_run_coins", 0)), 0)
	achievement_best_run_close_calls = maxi(
		int(config.get_value(_SECTION, "achievement_best_run_close_calls", 0)),
		0
	)
	achievement_unlocked = _ids_from_variant(config.get_value(_SECTION, "achievement_unlocked", []))
	achievement_claimed = _ids_from_variant(config.get_value(_SECTION, "achievement_claimed", []))
	selected_trail = str(config.get_value(_SECTION, "selected_trail", DriftTrails.STARTER_ID))
	unlocked_trails = PackedStringArray()
	var stored_trails: Variant = config.get_value(_SECTION, "unlocked_trails", [])
	if stored_trails is Array:
		for entry: Variant in stored_trails:
			var trail_id := str(entry)
			if trail_id.is_empty() or unlocked_trails.has(trail_id):
				continue
			unlocked_trails.append(trail_id)
	_missions.clear()
	var stored_ids: Variant = config.get_value(_SECTION, "mission_ids", [])
	var stored_progress: Variant = config.get_value(_SECTION, "mission_progress", [])
	if stored_ids is Array and stored_progress is Array and stored_ids.size() == SLOT_COUNT:
		for i in SLOT_COUNT:
			var mission := Mission.new()
			mission.id = str(stored_ids[i])
			mission.progress = maxi(int(stored_progress[i]), 0)
			_missions.append(mission)
	_load_tutorial_completed(config)
	selected_track_id = str(config.get_value(_SECTION, "selected_track_id", ""))
	if not selected_track_id.is_empty():
		TrackSelect.selected_id = selected_track_id
	mission_day_key = str(config.get_value(_SECTION, "mission_day_key", ""))
	free_ad_coins_day_key = str(config.get_value(_SECTION, "free_ad_coins_day_key", ""))
	free_ad_coins_count = maxi(int(config.get_value(_SECTION, "free_ad_coins_count", 0)), 0)
	_ensure_starter()
	_ensure_trails()
	_ensure_missions()
	_ensure_achievements()
	refresh_daily_missions()
	_refresh_free_ad_day()


func _ensure_starter() -> void:
	if not unlocked_skins.has(STARTER_ID):
		unlocked_skins.append(STARTER_ID)
	if not is_skin_unlocked(selected_skin):
		selected_skin = STARTER_ID


func _ensure_trails() -> void:
	if not unlocked_trails.has(DriftTrails.STARTER_ID):
		unlocked_trails.append(DriftTrails.STARTER_ID)
	if not is_trail_unlocked(selected_trail):
		selected_trail = DriftTrails.STARTER_ID


func _ensure_missions() -> void:
	var changed := false
	while _missions.size() < SLOT_COUNT:
		var mission := Mission.new()
		_missions.append(mission)
		_roll_into(_missions.size() - 1)
		changed = true
	if _missions.size() > SLOT_COUNT:
		_missions.resize(SLOT_COUNT)
		changed = true
	for slot in SLOT_COUNT:
		if not MISSION_IDS.has(_missions[slot].id):
			_roll_into(slot)
			changed = true
	for mission: Mission in _missions:
		if mission.id != "distance" or mission.progress >= _target_of("distance"):
			continue
		if mission.progress == 0:
			continue
		mission.progress = 0
		changed = true
	if mission_day_key.is_empty():
		mission_day_key = today_key()
		changed = true
	if changed:
		_mark_dirty()


func _ensure_achievements() -> void:
	achievement_unlocked = _unique_ids(achievement_unlocked)
	var kept_claimed := PackedStringArray()
	for claimed_id: String in _unique_ids(achievement_claimed):
		if achievement_unlocked.has(claimed_id):
			kept_claimed.append(claimed_id)
	achievement_claimed = kept_claimed


func prune_unknown_achievements(known_ids: PackedStringArray) -> void:
	var kept_unlocked := PackedStringArray()
	for unlocked_id: String in achievement_unlocked:
		if known_ids.has(unlocked_id):
			kept_unlocked.append(unlocked_id)
	achievement_unlocked = kept_unlocked
	_ensure_achievements()
	_mark_dirty()


func _ids_from_variant(stored: Variant) -> PackedStringArray:
	var ids := PackedStringArray()
	if stored is Array:
		for entry: Variant in stored:
			var achievement_id := str(entry)
			if achievement_id.is_empty() or ids.has(achievement_id):
				continue
			ids.append(achievement_id)
	elif stored is PackedStringArray:
		for achievement_id: String in stored:
			if achievement_id.is_empty() or ids.has(achievement_id):
				continue
			ids.append(achievement_id)
	return ids


func _unique_ids(source: PackedStringArray) -> PackedStringArray:
	var ids := PackedStringArray()
	for achievement_id: String in source:
		if achievement_id.is_empty() or ids.has(achievement_id):
			continue
		ids.append(achievement_id)
	return ids


func _roll_into(slot: int) -> void:
	var used := PackedStringArray()
	for i in _missions.size():
		if i == slot or _missions[i].id.is_empty():
			continue
		used.append(_missions[i].id)
	var pool := PackedStringArray()
	for id: String in MISSION_IDS:
		if used.has(id):
			continue
		pool.append(id)
	if pool.is_empty():
		for id: String in MISSION_IDS:
			pool.append(id)
	_missions[slot].id = pool[randi() % pool.size()]
	_missions[slot].progress = 0


func _mark_dirty() -> void:
	_save_dirty = true
	if _defer_saves:
		return
	_save()


func _clock_rolled_back() -> bool:
	var today := today_key()
	var now := Time.get_unix_time_from_system()
	if daily_last_seen_unix > 0.0 and now + CLOCK_SKEW_SECONDS < daily_last_seen_unix:
		return true
	if not daily_last_claim_day_key.is_empty() and today < daily_last_claim_day_key:
		return true
	if not mission_day_key.is_empty() and today < mission_day_key:
		return true
	return false


func _refresh_free_ad_day() -> void:
	if _clock_rolled_back():
		return
	var today := today_key()
	if free_ad_coins_day_key == today:
		return
	if not free_ad_coins_day_key.is_empty() and today < free_ad_coins_day_key:
		return
	free_ad_coins_day_key = today
	free_ad_coins_count = 0
	_mark_dirty()


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value(_SECTION, "save_version", SAVE_VERSION)
	config.set_value(_SECTION, "total_coins", total_coins)
	config.set_value(_SECTION, "best_distance", best_distance)
	config.set_value(_SECTION, "selected_skin", selected_skin)
	var skins: Array[String] = []
	for skin_id: String in unlocked_skins:
		skins.append(skin_id)
	config.set_value(_SECTION, "unlocked_skins", skins)
	config.set_value(_SECTION, "ad_unlock_progress", ad_unlock_progress.duplicate())
	config.set_value(_SECTION, "ads_removed", ads_removed)
	config.set_value(_SECTION, "sfx_enabled", sfx_enabled)
	config.set_value(_SECTION, "haptics_enabled", haptics_enabled)
	config.set_value(_SECTION, "music_volume", music_volume)
	config.set_value(_SECTION, "sfx_volume", sfx_volume)
	config.set_value(_SECTION, "seen_coins_for_badge", seen_coins_for_badge)
	config.set_value(_SECTION, "driver_xp", driver_xp)
	for track_id: Variant in _track_best.keys():
		config.set_value(_SECTION, "track_best/%s" % str(track_id), float(_track_best[track_id]))
	config.set_value(_SECTION, "daily_streak_day", daily_streak_day)
	config.set_value(_SECTION, "daily_last_claim_day_key", daily_last_claim_day_key)
	config.set_value(_SECTION, "daily_total_claims", daily_total_claims)
	config.set_value(_SECTION, "daily_last_seen_unix", daily_last_seen_unix)
	config.set_value(_SECTION, "daily_last_bonus_day_key", daily_last_bonus_day_key)
	config.set_value(_SECTION, "daily_adjust_day_key", daily_adjust_day_key)
	config.set_value(_SECTION, "achievement_lifetime_coins", achievement_lifetime_coins)
	config.set_value(_SECTION, "achievement_lifetime_close_calls", achievement_lifetime_close_calls)
	config.set_value(_SECTION, "achievement_lifetime_drift", achievement_lifetime_drift)
	config.set_value(_SECTION, "achievement_best_run_drift", achievement_best_run_drift)
	config.set_value(_SECTION, "achievement_best_run_coins", achievement_best_run_coins)
	config.set_value(_SECTION, "achievement_best_run_close_calls", achievement_best_run_close_calls)
	var unlocked_ids: Array[String] = []
	for unlocked_id: String in achievement_unlocked:
		unlocked_ids.append(unlocked_id)
	config.set_value(_SECTION, "achievement_unlocked", unlocked_ids)
	var claimed_ids: Array[String] = []
	for claimed_id: String in achievement_claimed:
		claimed_ids.append(claimed_id)
	config.set_value(_SECTION, "achievement_claimed", claimed_ids)
	config.set_value(_SECTION, "selected_trail", selected_trail)
	var trails: Array[String] = []
	for trail_id: String in unlocked_trails:
		trails.append(trail_id)
	config.set_value(_SECTION, "unlocked_trails", trails)
	var ids: Array[String] = []
	var progress: Array[int] = []
	for mission: Mission in _missions:
		ids.append(mission.id)
		progress.append(mission.progress)
	config.set_value(_SECTION, "mission_ids", ids)
	config.set_value(_SECTION, "mission_progress", progress)
	config.set_value(_SECTION, "tutorial_completed", tutorial_completed)
	config.set_value(_SECTION, "selected_track_id", selected_track_id)
	config.set_value(_SECTION, "mission_day_key", mission_day_key)
	config.set_value(_SECTION, "free_ad_coins_day_key", free_ad_coins_day_key)
	config.set_value(_SECTION, "free_ad_coins_count", free_ad_coins_count)
	var write_err: Error = config.save(SAVE_TEMP_PATH)
	if write_err != OK:
		push_warning("SaveManager: temp save failed (%s)." % error_string(write_err))
		return
	if FileAccess.file_exists(SAVE_PATH):
		var remove_err: Error = DirAccess.remove_absolute(SAVE_PATH)
		if remove_err != OK:
			push_warning("SaveManager: could not replace save file.")
			return
	var rename_err: Error = DirAccess.rename_absolute(SAVE_TEMP_PATH, SAVE_PATH)
	if rename_err != OK:
		push_warning("SaveManager: could not publish save file.")
		return
	_save_dirty = false


func _import_legacy_desktop_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		return
	match OS.get_name():
		"Android", "iOS", "Web":
			return
	var current_dir := OS.get_user_data_dir()
	if current_dir.is_empty():
		return
	var legacy_save := current_dir.get_base_dir().path_join(LEGACY_USER_DIR_NAME).path_join("save.cfg")
	if not FileAccess.file_exists(legacy_save):
		return
	var src := FileAccess.open(legacy_save, FileAccess.READ)
	if src == null:
		return
	var bytes: PackedByteArray = src.get_buffer(src.get_length())
	src.close()
	var dest := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if dest == null:
		return
	dest.store_buffer(bytes)
	dest.close()


func _load_tutorial_completed(config: ConfigFile) -> void:
	if config.has_section_key(_SECTION, "tutorial_completed"):
		tutorial_completed = bool(config.get_value(_SECTION, "tutorial_completed", false))
		return
	# Saves from before the tutorial shipped belong to players who already drove.
	tutorial_completed = best_distance > 0.0 or total_coins > 0 or driver_xp > 0
	_mark_dirty()


func _label_of(id: String) -> String:
	var index := MISSION_IDS.find(id)
	if index < 0:
		return id
	return MISSION_LABELS[index]


func _target_of(id: String) -> int:
	var index := MISSION_IDS.find(id)
	if index < 0:
		return 1
	return MISSION_TARGETS[index]


class Mission:
	var id: String = ""
	var progress: int = 0
