class_name FollowCamera
extends Camera2D

const SHOWCASE_LOOK_AHEAD := 72.0
const TRAUMA_DECAY := 2.2
const TURBO_TRAUMA := 0.45
const CLOSE_CALL_TRAUMA := 0.18
const LEAD_BLEND_SECONDS := 0.28
const MAX_COMBO_TIER := 4.0
const TRACK_CONFIG_PATH := "res://resources/track_config.tres"

@export var target: PlayerCar
@export var look_ahead: float = 220.0
@export var shake_strength: float = 18.0
@export var zoom_out_min: float = 0.0
@export var zoom_out_max: float = 0.08
@export var zoom_speed_weight: float = 0.60
@export var zoom_combo_weight: float = 0.40
@export var zoom_follow_speed: float = 8.0
@export var camera_impulse_px: float = 4.0
@export var camera_impulse_decay: float = 14.0

var _showcase: bool = false
var _zoom_target: Vector2 = Vector2.ONE
var _trauma: float = 0.0
var _impulse: Vector2 = Vector2.ZERO
var _last_target: Vector2 = Vector2.ZERO
var _has_last_target: bool = false
var _lead_blend: float = 1.0
var _speed_scale: float = 1.0
var _combo_tier: int = 1
var _turbo: bool = false
var _run_live: bool = false
var _track_config: TrackConfig
var _track_start_speed: float = 0.80
var _track_max_speed: float = 1.35


func _ready() -> void:
	enabled = true
	zoom = Vector2.ONE
	# Camera2D smoothing lerps by speed*delta and can overshoot when a frame hitch
	# makes that factor exceed 1, which reads as the car stepping forward then back.
	process_callback = CAMERA2D_PROCESS_PHYSICS
	position_smoothing_enabled = false
	EventBus.crashed.connect(_on_crashed)
	EventBus.run_started.connect(_on_run_started)
	EventBus.turbo_changed.connect(_on_turbo_changed)
	EventBus.turbo_pad_triggered.connect(_on_turbo_pad_triggered)
	EventBus.close_call.connect(_on_close_call)
	EventBus.world_shifted.connect(_on_world_shifted)
	EventBus.speed_scale_changed.connect(_on_speed_scale_changed)
	EventBus.multiplier_changed.connect(_on_multiplier_changed)
	_track_config = load(TRACK_CONFIG_PATH) as TrackConfig
	_refresh_track_speed_bounds()
	if target != null:
		global_position = target.global_position + Vector2(0.0, -look_ahead)


func _process(delta: float) -> void:
	# delta is scaled during crash hitstop. Divide it back so shake and impulse stay crisp.
	var real_delta := delta / maxf(Engine.time_scale, 0.001)
	if _showcase:
		_clear_trauma()
		_clear_impulse()
		return
	_trauma = maxf(_trauma - TRAUMA_DECAY * real_delta, 0.0)
	_impulse = _impulse.lerp(Vector2.ZERO, clampf(camera_impulse_decay * real_delta, 0.0, 1.0))
	if _impulse.length_squared() < 0.01:
		_impulse = Vector2.ZERO
	var shake := Vector2.ZERO
	var magnitude := _trauma * _trauma * shake_strength
	if magnitude > 0.05:
		shake = Vector2(randf_range(-magnitude, magnitude), randf_range(-magnitude, magnitude))
	offset = shake + _impulse


func _physics_process(delta: float) -> void:
	_refresh_zoom_target()
	# Exponential follow stays hitch-safe, so pause resume cannot slam zoom onto the target.
	var zoom_weight := 1.0 - exp(-zoom_follow_speed * delta)
	zoom = zoom.lerp(_zoom_target, zoom_weight)
	if target == null:
		return
	if not _showcase and _lead_blend < 1.0:
		_lead_blend = minf(_lead_blend + delta / LEAD_BLEND_SECONDS, 1.0)
	var lead := _current_lead()
	var ahead: Vector2 = target.get_heading() * lead
	var car_pos: Vector2 = target.global_position
	# A revive teleports the car in one frame. Cut the camera instead of sliding.
	var jumped: bool = _has_last_target and car_pos.distance_squared_to(_last_target) > 14400.0
	if jumped:
		_clear_trauma()
		_clear_impulse()
	_last_target = car_pos
	_has_last_target = true
	global_position = car_pos + ahead
	if jumped:
		reset_smoothing()


func _on_world_shifted(delta: Vector2) -> void:
	# Recenter moves the car in the same physics frame. Keep the camera with it
	# so the follow target never lags a full shift behind the road.
	global_position += delta
	_last_target += delta
	reset_smoothing()


func set_showcase(active: bool) -> void:
	_showcase = active
	position_smoothing_enabled = false
	if active:
		_lead_blend = 0.0
		_run_live = false
		_zoom_target = Vector2.ONE
		zoom = Vector2.ONE
		_clear_trauma()
		_clear_impulse()
		_snap_to_target()
		return
	_lead_blend = 1.0


func snap_for_retry() -> void:
	_showcase = false
	_lead_blend = 1.0
	_run_live = false
	_combo_tier = 1
	_turbo = false
	_refresh_track_speed_bounds()
	_speed_scale = _track_start_speed
	_refresh_zoom_target()
	_clear_trauma()
	_clear_impulse()
	_snap_to_target()


func _on_run_started() -> void:
	_run_live = true
	_combo_tier = 1
	_turbo = false
	_refresh_track_speed_bounds()
	_speed_scale = _track_start_speed
	_refresh_zoom_target()
	_clear_trauma()
	_clear_impulse()
	if _showcase:
		_showcase = false
		_lead_blend = 0.0
		return
	_lead_blend = 1.0


func _on_turbo_changed(active: bool) -> void:
	_turbo = active
	if active:
		_add_trauma(TURBO_TRAUMA)
	_refresh_zoom_target()


func _on_turbo_pad_triggered() -> void:
	if target == null:
		return
	_kick(-target.get_heading())


func _on_close_call(_world_position: Vector2, _amount: int, _multiplier: int) -> void:
	_add_trauma(CLOSE_CALL_TRAUMA)
	_kick(_close_call_direction())


func _on_speed_scale_changed(scale: float) -> void:
	_speed_scale = scale
	_refresh_zoom_target()


func _on_multiplier_changed(multiplier: int) -> void:
	_combo_tier = maxi(multiplier, 1)
	_refresh_zoom_target()


func _refresh_zoom_target() -> void:
	if _showcase or not _run_live:
		_zoom_target = Vector2.ONE
		return
	var speed_t := _normalized_speed()
	var combo_t := clampf(float(_combo_tier - 1) / (MAX_COMBO_TIER - 1.0), 0.0, 1.0)
	var turbo_t := 1.0 if _is_boosting() else 0.0
	var feel_t := maxf(combo_t, turbo_t)
	var mix := clampf(speed_t * zoom_speed_weight + feel_t * zoom_combo_weight, 0.0, 1.0)
	var zoom_out := lerpf(zoom_out_min, zoom_out_max, mix)
	var zoom_scale := 1.0 - zoom_out
	_zoom_target = Vector2(zoom_scale, zoom_scale)


func _normalized_speed() -> float:
	if _track_max_speed <= _track_start_speed:
		return 0.0
	return clampf(inverse_lerp(_track_start_speed, _track_max_speed, _pace_scale()), 0.0, 1.0)


func _pace_scale() -> float:
	var pace := _speed_scale
	if _is_boosting():
		pace /= PlayerCar.TURBO_SPEED_MULTIPLIER
	return pace


func _is_boosting() -> bool:
	if target != null:
		return target.is_boosting()
	return _turbo


func _refresh_track_speed_bounds() -> void:
	if _track_config == null:
		_track_config = load(TRACK_CONFIG_PATH) as TrackConfig
	var track_mult: float = TrackSelect.speed_multiplier()
	var start_scale: float = 0.80
	var max_scale: float = 1.35
	if _track_config != null:
		start_scale = _track_config.start_speed_scale
		max_scale = _track_config.max_speed_scale
	_track_start_speed = start_scale * track_mult
	_track_max_speed = maxf(max_scale * track_mult, _track_start_speed + 0.001)


func _close_call_direction() -> Vector2:
	if target == null:
		return Vector2.RIGHT
	var heading := target.get_heading()
	var lateral := target.velocity - heading * target.velocity.dot(heading)
	if lateral.length_squared() >= 1.0:
		return lateral.normalized()
	return heading.orthogonal()


func _kick(direction: Vector2) -> void:
	if _showcase:
		return
	var kick := direction
	if kick.length_squared() < 0.0001:
		kick = Vector2.RIGHT
	_impulse = kick.normalized() * camera_impulse_px


func _current_lead() -> float:
	if _showcase:
		return SHOWCASE_LOOK_AHEAD
	return lerpf(SHOWCASE_LOOK_AHEAD, look_ahead, _lead_blend)


func _snap_to_target() -> void:
	if target == null:
		return
	var lead := _current_lead()
	global_position = target.global_position + target.get_heading() * lead
	_last_target = target.global_position
	_has_last_target = true
	reset_smoothing()


func _on_crashed() -> void:
	_run_live = false
	_turbo = false
	_refresh_zoom_target()
	_set_trauma(1.0)
	_clear_impulse()


func _set_trauma(amount: float) -> void:
	if _showcase:
		return
	_trauma = clampf(amount, 0.0, 1.0)


func _add_trauma(amount: float) -> void:
	_set_trauma(_trauma + amount)


func _clear_trauma() -> void:
	_trauma = 0.0
	if _impulse == Vector2.ZERO and offset != Vector2.ZERO:
		offset = Vector2.ZERO


func _clear_impulse() -> void:
	_impulse = Vector2.ZERO
	if _trauma <= 0.0 and offset != Vector2.ZERO:
		offset = Vector2.ZERO
