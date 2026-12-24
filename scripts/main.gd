class_name DriftRun
extends Node2D

const FloatingTextScene: PackedScene = preload("res://scenes/floating_text.tscn")
const HITSTOP_SCALE := 0.05
const HITSTOP_SECONDS := 0.07

static var skip_intro: bool = false

@onready var _track: TrackGenerator = $TrackGenerator
@onready var _car: PlayerCar = $PlayerCar
@onready var _camera: FollowCamera = $FollowCamera
@onready var _world_color: ColorRect = $Backdrop/WorldColor
@onready var _grid: RoadGrid = $RoadGrid
@onready var _speed_lines: SpeedLines = $SpeedLines/Lines

var _multiplier: int = 1
var _peak_multiplier: int = 1
var _run_coins: int = 0
var _pickup_coins: int = 0
var _bonus_coins: int = 0
var _drift_distance: float = 0.0
var _drift_active: bool = false
var _revive_used: bool = false
var _coins_doubled: bool = false
var _hitstop_active: bool = false
var _hitstop_token: int = 0
var _popup_pool: Array[FloatingText] = []


func _ready() -> void:
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false
	var track_config := load("res://resources/track_config.tres") as TrackConfig
	if track_config != null:
		_world_color.color = track_config.grass_color
	_track.player = _car
	_camera.target = _car
	_car.global_position = _track.get_spawn_position()
	_car.rotation = 0.0
	var lead := _camera.look_ahead
	if not skip_intro:
		lead = FollowCamera.SHOWCASE_LOOK_AHEAD
	_camera.global_position = _car.global_position + Vector2(0.0, -lead)
	_grid.bind_camera(_camera)
	EventBus.crashed.connect(_on_crashed)
	EventBus.coin_collected.connect(_on_coin_collected)
	EventBus.multiplier_changed.connect(_on_multiplier_changed)
	EventBus.drift_active_changed.connect(_on_drift_active_changed)
	EventBus.run_recorded.connect(_on_run_recorded)
	EventBus.near_miss.connect(_on_near_miss)
	EventBus.close_call.connect(_on_close_call)
	EventBus.turbo_pad_triggered.connect(_on_turbo_pad_triggered)
	EventBus.drift_zone_cleared.connect(_on_drift_zone_cleared)
	EventBus.sector_cleared.connect(_on_sector_cleared)
	EventBus.biome_changed.connect(_on_biome_changed)
	EventBus.world_shifted.connect(_on_world_shifted)
	_track.push_biome()
	var hud := get_node_or_null("HUD") as DriftHud
	if hud != null:
		hud.bind_tutorial_world(_car, _track)
	AdManager.rewarded_ad_completed.connect(_on_rewarded)
	if skip_intro:
		skip_intro = false
		EventBus.run_started.emit()
	else:
		_camera.set_showcase(true)


func reset_run() -> void:
	Engine.time_scale = 1.0
	_hitstop_token += 1
	_hitstop_active = false
	_reset_run_counters()
	_free_floating_text()
	_track.reset_run()
	_car.reset_for_run(_track.get_spawn_position())
	_camera.snap_for_retry()
	_grid.reset_shift()
	_speed_lines.reset_for_run()
	_restore_start_biome()
	EventBus.drift_active_changed.emit(false)
	EventBus.drift_intensity_changed.emit(0.0)
	EventBus.turbo_changed.emit(false)
	EventBus.multiplier_changed.emit(1)
	EventBus.run_coins_changed.emit(0)
	EventBus.run_started.emit()


func _reset_run_counters() -> void:
	_multiplier = 1
	_peak_multiplier = 1
	_run_coins = 0
	_pickup_coins = 0
	_bonus_coins = 0
	_drift_distance = 0.0
	_drift_active = false
	_revive_used = false
	_coins_doubled = false


func _free_floating_text() -> void:
	for child in get_children():
		if child is FloatingText:
			_recycle_popup(child as FloatingText)


func _restore_start_biome() -> void:
	var track_config := load("res://resources/track_config.tres") as TrackConfig
	if track_config == null:
		return
	_world_color.color = track_config.grass_color
	_grid.set_line_color(Color(0.2, 0.95, 1.0, 0.16))
	_track.push_biome()


func _physics_process(delta: float) -> void:
	if not _drift_active or _car == null:
		return
	_drift_distance += _car.velocity.length() * delta


func _exit_tree() -> void:
	_hitstop_active = false
	Engine.time_scale = 1.0
	for popup: FloatingText in _popup_pool:
		if popup != null and is_instance_valid(popup):
			popup.free()
	_popup_pool.clear()


func _on_crashed() -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	_hitstop_token += 1
	var token := _hitstop_token
	Engine.time_scale = HITSTOP_SCALE
	# SceneTreeTimer cannot be cancelled; ignore stale tokens after retry.
	var timer := get_tree().create_timer(HITSTOP_SECONDS, true, false, true)
	timer.timeout.connect(_end_hitstop.bind(token), CONNECT_ONE_SHOT)


func _end_hitstop(token: int) -> void:
	if token != _hitstop_token:
		return
	_hitstop_active = false
	Engine.time_scale = 1.0


func _on_coin_collected(base_value: int) -> void:
	var total := base_value * maxi(_multiplier, 1)
	# Pickups stay on their own row. Multiplier extra is bonus, and the wallet still gets both.
	_pickup_coins += base_value
	_bonus_coins += total - base_value
	_grant(total)


func _on_multiplier_changed(multiplier: int) -> void:
	_multiplier = multiplier
	_note_peak(multiplier)


func _on_drift_active_changed(active: bool) -> void:
	_drift_active = active


func _on_run_recorded(_distance: float, _is_record: bool) -> void:
	_drift_active = false
	_emit_breakdown()


func _on_near_miss(world_position: Vector2, amount: int, multiplier: int) -> void:
	_multiplier = multiplier
	_note_peak(multiplier)
	_bonus_coins += amount
	_grant(amount)
	_car.apply_hitstop(_car.near_miss_hitstop_seconds())
	_spawn_popup(world_position, "+%d NEAR MISS!" % amount)


func _on_close_call(_world_position: Vector2, amount: int, multiplier: int) -> void:
	_multiplier = multiplier
	_note_peak(multiplier)
	_bonus_coins += amount
	_grant(amount)
	_car.apply_micro_hitstop()


func _on_turbo_pad_triggered() -> void:
	_car.apply_micro_hitstop()


func _on_drift_zone_cleared(world_position: Vector2, amount: int, multiplier: int) -> void:
	_multiplier = multiplier
	_note_peak(multiplier)
	_bonus_coins += amount
	_grant(amount)
	_spawn_popup(world_position, "DRIFT ZONE +%d" % amount)


func _on_sector_cleared(world_position: Vector2, sector_index: int, amount: int) -> void:
	var paid := amount * maxi(TrackSelect.coin_multiplier(), 1)
	_bonus_coins += amount
	_grant(amount)
	_spawn_popup(world_position, "SECTOR %d +%d" % [sector_index, paid])


func _on_biome_changed(_border: Color, _dash: Color, ground: Color, grid: Color) -> void:
	_world_color.color = ground
	_grid.set_line_color(grid)


func _on_rewarded(reward_type: AdManager.Reward) -> void:
	if reward_type == AdManager.Reward.REVIVE:
		_revive()
		return
	if reward_type == AdManager.Reward.DOUBLE_COINS:
		_double_run_coins()


func _on_world_shifted(delta: Vector2) -> void:
	_grid.add_shift(delta)
	for child in get_children():
		if child is FloatingText:
			(child as FloatingText).shift_by(delta)


func _spawn_popup(world_position: Vector2, text: String) -> void:
	var popup := _take_popup()
	popup.position = world_position + Vector2(0.0, -36.0)
	if popup.get_parent() != self:
		add_child(popup)
	popup.show_message(text)


func _take_popup() -> FloatingText:
	while not _popup_pool.is_empty():
		var pooled: FloatingText = _popup_pool.pop_back()
		if is_instance_valid(pooled):
			return pooled
	var popup := FloatingTextScene.instantiate() as FloatingText
	popup.finished.connect(_recycle_popup.bind(popup))
	return popup


func _recycle_popup(popup: FloatingText) -> void:
	if popup == null or not is_instance_valid(popup):
		return
	popup.sleep()
	if popup.get_parent() == self:
		remove_child(popup)
	if not _popup_pool.has(popup):
		_popup_pool.append(popup)


func _revive() -> void:
	if _revive_used:
		return
	_revive_used = true
	# Recenter first so the pose is sampled in the shifted road.
	_track.resume_run(_car.global_position)
	var pose := _track.get_recovery_pose(_car.global_position)
	_car.revive_at(_track.to_global(pose.point), pose.tangent)


func _double_run_coins() -> void:
	if _coins_doubled or _run_coins <= 0:
		return
	_coins_doubled = true
	_bonus_coins += _run_coins
	_grant(_run_coins, false)


func _grant(amount: int, scaled: bool = true) -> void:
	if amount <= 0:
		return
	var paid := amount
	if scaled:
		var scale := maxi(TrackSelect.coin_multiplier(), 1)
		paid = amount * scale
		_bonus_coins += paid - amount
	_run_coins = _pickup_coins + _bonus_coins
	SaveManager.add_coins(paid)
	EventBus.run_coins_changed.emit(_run_coins)
	_emit_breakdown()


func _note_peak(multiplier: int) -> void:
	if multiplier > _peak_multiplier:
		_peak_multiplier = multiplier


func _emit_breakdown() -> void:
	EventBus.run_breakdown_changed.emit(_pickup_coins, _run_coins, _drift_distance, _peak_multiplier)
