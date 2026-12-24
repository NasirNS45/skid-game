class_name PlayerCar
extends CharacterBody2D

const DISTANCE_EMIT_STEP := 5.0
const INVULN_SECONDS := 1.5
const TURBO_SECONDS := 1.6
const TURBO_SPEED_MULTIPLIER := 1.3
const SCALE_EMIT_STEP := 0.01
const DRIFT_INTENSITY_STEP := 0.03
const EXHAUST_POINTS := 10
const SKID_POINT_SPACING := 18.0
const SKID_POINT_SPACING_SQ := SKID_POINT_SPACING * SKID_POINT_SPACING
const SKID_POINT_CAP := 48
const IDLE_BOB_PX := 1.1
const GLOW_MIN_ALPHA := 0.1
const GLOW_MAX_ALPHA := 0.26
const SHOWCASE_TRAIL_POINTS := 9
const SHOWCASE_TRAIL_SPACING := 16.0
const HEAT_GOLD_TAIL := Color(1.0, 0.55, 0.08, 0.0)
const HEAT_GOLD_HEAD := Color(1.0, 0.86, 0.28, 0.98)
const HEAT_GOLD_HALO_TAIL := Color(1.0, 0.32, 0.04, 0.0)
const HEAT_GOLD_HALO_HEAD := Color(1.0, 0.62, 0.12, 0.55)
const NEAR_MISS_HITSTOP_SECONDS := 0.05
const BRUSH_HOLD_SECONDS := 0.08
const THUMB_LIFT_GRACE_SECONDS := 0.10
const NO_TOUCH_INDEX := -1

@export var stats: CarStats
@export var drift_heat_warm_seconds: float = 1.5
@export var drift_heat_gold_seconds: float = 3.0
@export var drift_smoke_ratio_min: float = 0.35
@export var drift_smoke_ratio_max: float = 1.0
@export var micro_hitstop_seconds: float = 0.04
@export var brush_spark_cooldown: float = 0.05
@export var speed_ease_in_seconds: float = 2.5
@export var speed_ease_in_floor: float = 0.55

@onready var _visual: Node2D = $Visual
@onready var _rear_left: Marker2D = $Visual/RearLeft
@onready var _rear_right: Marker2D = $Visual/RearRight
@onready var _skid_layer: Node2D = $SkidLayer
@onready var _crash_burst: CPUParticles2D = $CrashBurst
@onready var _graze_sparks: CPUParticles2D = $GrazeSparks
@onready var _corner_sparks: CPUParticles2D = $CornerSparks
@onready var _exhaust: CPUParticles2D = $Exhaust
@onready var _drift_smoke: CPUParticles2D = $DriftSmoke
@onready var _brush_sparks: CPUParticles2D = $BrushSparks

var _steer: float = 0.0
var _pointer_down: bool = false
var _pointer_x: float = 0.0
var _active_touch_index: int = NO_TOUCH_INDEX
var _lift_grace_left: float = 0.0
var _grace_steer: float = 0.0
var _is_crashed: bool = false
var _is_running: bool = false
var _hitstop_left: float = 0.0
var _drift_hold_seconds: float = 0.0
var _brush_left: float = 0.0
var _brush_spark_ready: float = 0.0
var _gold_overheat_sent: bool = false
var _distance: float = 0.0
var _last_emitted_distance: float = 0.0
var _drift_active: bool = false
var _is_laying_skid: bool = false
var _active_skid_left: Line2D
var _active_skid_right: Line2D
var _active_halo_left: Line2D
var _active_halo_right: Line2D
var _skid_lines: Array[Line2D] = []
var _skid_halos: Array[Line2D] = []
var _track_config: TrackConfig
var _speed_scale: float = 1.0
var _track_speed_multiplier: float = 1.0
var _ease_in: float = 1.0
var _ease_in_from: float = 1.0
var _ease_in_elapsed: float = 0.0
var _ease_in_active: bool = false
var _last_emitted_scale: float = 1.0
var _last_emitted_intensity: float = 0.0
var _skid_color: Color = Color(1.0, 0.25, 0.85, 0.95)
var _trail_id: String = DriftTrails.STARTER_ID
var _accents: CarAccents
var _invulnerable_left: float = 0.0
var _turbo_left: float = 0.0
# Tutorial gate: freeze translation until the prompted hold arrives, then resume on that same input.
var _forward_held: bool = false
var _hold_steer_needed: float = 0.0
var _exhaust_line: Line2D
var _idle_time: float = 0.0
var _glow_left: Polygon2D
var _glow_right: Polygon2D
var _flash_tween: Tween
var _skid_fade_tweens: Array[Tween] = []
var _showcase_trail: bool = false
var _preview_halo_left: Line2D
var _preview_halo_right: Line2D
var _preview_skid_left: Line2D
var _preview_skid_right: Line2D
var _emulate_touch: bool = false
var _held_touches: Dictionary = {}
var _skid_pool: Array[Line2D] = []
var _painted_heat_blend: float = -1.0
var _podium_spin: float = INF
var _podium_disc_a: PackedVector2Array = PackedVector2Array()
var _podium_disc_b: PackedVector2Array = PackedVector2Array()
var _podium_ring_a: PackedVector2Array = PackedVector2Array()
var _podium_ring_b: PackedVector2Array = PackedVector2Array()
var _podium_ring_c: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	if stats == null:
		stats = load("res://resources/car_stats.tres") as CarStats
	_track_config = load("res://resources/track_config.tres") as TrackConfig
	_refresh_track_speed_multiplier()
	_speed_scale = _combined_speed_scale()
	EventBus.crashed.connect(_on_crashed)
	EventBus.run_started.connect(_on_run_started)
	EventBus.skin_equipped.connect(_on_skin_equipped)
	EventBus.trail_equipped.connect(_on_trail_equipped)
	EventBus.world_shifted.connect(_on_world_shifted)
	EventBus.cosmetic_previewed.connect(_on_cosmetic_previewed)
	EventBus.cosmetic_preview_cleared.connect(_on_cosmetic_preview_cleared)
	EventBus.guardrail_brushed.connect(_on_guardrail_brushed)
	apply_skin(SaveManager.selected_skin)
	_trail_id = SaveManager.selected_trail
	_emulate_touch = bool(ProjectSettings.get_setting(
		"input_devices/pointing/emulate_touch_from_mouse",
		false
	))
	_dress_particles()
	_paint_corner_sparks()
	_warm_particles()
	EventBus.distance_changed.emit(0.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_running or _is_crashed or event.is_echo():
		return
	# One desktop click is also an emulated touch. Follow the touch so the split stays single.
	if _emulate_touch and (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if event is InputEventScreenTouch:
		_handle_steer_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_steer_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin_steer_pointer(0, mouse.position.x)
		elif _active_touch_index == 0 or _pointer_down:
			_release_steer_pointer()
	elif event is InputEventMouseMotion and _pointer_down:
		_pointer_x = (event as InputEventMouseMotion).position.x


func _process(delta: float) -> void:
	_update_showcase_idle(delta)
	_update_showcase_trail()
	if not _is_running and not _is_crashed and not is_equal_approx(rotation, _podium_spin):
		queue_redraw()
	if _invulnerable_left <= 0.0:
		return
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	if _invulnerable_left <= 0.0:
		_visual.modulate = Color.WHITE
		return
	var pulse: float = 0.35 + 0.65 * absf(sin(_invulnerable_left * 18.0))
	_visual.modulate = Color(1.0, 1.0, 1.0, pulse)


func _physics_process(delta: float) -> void:
	if not _is_running:
		return
	if _is_crashed:
		velocity = velocity.lerp(Vector2.ZERO, 8.0 * delta)
		move_and_slide()
		_set_drift_active(false)
		_reset_drift_heat()
		_emit_drift_intensity(0.0)
		_tick_brush(delta)
		return
	if stats == null:
		return
	_tick_lift_grace(delta)
	# Freeze the car only. Popups, HUD, and audio keep running in real time.
	if _hitstop_left > 0.0:
		_hitstop_left = maxf(_hitstop_left - delta, 0.0)
		_apply_steer(_read_steer())
		if _forward_held and _hold_steer_matches():
			clear_hold_gate()
		_tick_brush(delta)
		return

	_apply_steer(_read_steer())
	if _forward_held:
		if _hold_steer_matches():
			clear_hold_gate()
		else:
			velocity = Vector2.ZERO
			_set_drift_active(false)
			_reset_drift_heat()
			_emit_drift_intensity(0.0)
			_tick_brush(delta)
			return
	if not is_zero_approx(_steer):
		rotation += _steer * stats.turn_speed * delta
	var tilt_follow: float = clampf(stats.tilt_follow * delta, 0.0, 1.0)
	var target_tilt: float = _steer * deg_to_rad(stats.tilt_degrees)
	_visual.rotation = lerpf(_visual.rotation, target_tilt, tilt_follow)

	_tick_speed_ease_in(delta)
	_update_speed_scale()
	var heading: Vector2 = -transform.y
	var turbo := 1.0
	if _turbo_left > 0.0:
		turbo = TURBO_SPEED_MULTIPLIER
	var target_velocity: Vector2 = heading * stats.forward_speed * _speed_scale * turbo
	var grip_factor: float = clampf(stats.grip * delta, 0.0, 1.0)
	velocity = velocity.lerp(target_velocity, grip_factor)
	move_and_slide()

	_distance += velocity.length() * delta
	if _distance - _last_emitted_distance >= DISTANCE_EMIT_STEP:
		_last_emitted_distance = _distance
		EventBus.distance_changed.emit(_distance)

	_update_skids()
	_tick_drift_heat(delta)
	_update_exhaust_trail()
	_set_drift_active(not is_zero_approx(_steer) or _is_laying_skid)
	_emit_drift_intensity(_current_drift_heat())
	_tick_turbo(delta)
	_tick_brush(delta)


func _exit_tree() -> void:
	for line: Line2D in _skid_pool:
		if line != null and is_instance_valid(line):
			line.free()
	_skid_pool.clear()
	if _turbo_left <= 0.0:
		return
	_turbo_left = 0.0
	EventBus.turbo_changed.emit(false)


func get_heading() -> Vector2:
	return -transform.y


func get_distance() -> float:
	return _distance


func clear_steer_input() -> void:
	_clear_steer_buffers()
	_apply_steer(0.0)


func adopt_steer_touch(touch_index: int, pointer_x: float) -> void:
	_begin_steer_pointer(touch_index, pointer_x)


func active_touch_index() -> int:
	return _active_touch_index


func lift_grace_left() -> float:
	return _lift_grace_left


func begin_hold_gate(required_steer: float) -> void:
	_forward_held = true
	_hold_steer_needed = required_steer
	velocity = Vector2.ZERO


func clear_hold_gate() -> void:
	_forward_held = false
	_hold_steer_needed = 0.0


func begin_speed_ease_in() -> void:
	var target_speed: float = _target_speed_without_ease()
	var ratio: float = 1.0
	if target_speed > 0.001:
		ratio = velocity.length() / target_speed
	# A hold freeze leaves the car stopped. Ease from that live speed instead of snapping to the cruise floor.
	var floor_ratio := speed_ease_in_floor
	if ratio < 0.05:
		floor_ratio = minf(speed_ease_in_floor, 0.12)
	_ease_in_from = maxf(ratio, floor_ratio)
	if _ease_in_from >= 0.999:
		_ease_in = 1.0
		_ease_in_active = false
		_ease_in_elapsed = 0.0
		return
	_ease_in = _ease_in_from
	_ease_in_elapsed = 0.0
	_ease_in_active = true
	_update_speed_scale()


func is_forward_held() -> bool:
	return _forward_held


func _hold_steer_matches() -> bool:
	if is_zero_approx(_hold_steer_needed) or is_zero_approx(_steer):
		return false
	return signf(_steer) == signf(_hold_steer_needed)


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func is_boosting() -> bool:
	return _turbo_left > 0.0


func is_drifting() -> bool:
	if stats == null or velocity.length_squared() <= 16.0:
		return false
	var heading := -transform.y
	var slip_deg := absf(rad_to_deg(angle_difference(velocity.angle(), heading.angle())))
	return slip_deg >= stats.drift_mark_angle_deg


func _current_drift_intensity() -> float:
	if stats == null or velocity.length_squared() <= 16.0:
		return 0.0
	var heading := -transform.y
	var slip_deg := absf(rad_to_deg(angle_difference(velocity.angle(), heading.angle())))
	var full_slip := maxf(stats.drift_mark_angle_deg * 2.5, 1.0)
	return clampf(slip_deg / full_slip, 0.0, 1.0)


func _gold_blend() -> float:
	if _drift_hold_seconds <= drift_heat_warm_seconds:
		return 0.0
	var span := maxf(drift_heat_gold_seconds - drift_heat_warm_seconds, 0.001)
	return clampf((_drift_hold_seconds - drift_heat_warm_seconds) / span, 0.0, 1.0)


func _current_drift_heat() -> float:
	if not is_drifting():
		return 0.0
	var slip := _current_drift_intensity()
	# Slip still drives the synth immediately; a long hold lifts heat toward full overheat.
	return clampf(slip + (1.0 - slip) * _gold_blend(), 0.0, 1.0)


func _tick_drift_heat(delta: float) -> void:
	if is_drifting():
		_drift_hold_seconds += delta
	else:
		_drift_hold_seconds = 0.0
		_gold_overheat_sent = false
	_apply_heat_visuals()
	_emit_gold_overheat()


func _reset_drift_heat() -> void:
	_drift_hold_seconds = 0.0
	_gold_overheat_sent = false
	_apply_heat_visuals()


func _emit_gold_overheat() -> void:
	if _gold_overheat_sent or not is_drifting():
		return
	if _drift_hold_seconds < drift_heat_gold_seconds:
		return
	_gold_overheat_sent = true
	EventBus.drift_overheat.emit()


func _apply_heat_visuals() -> void:
	var blend := _gold_blend()
	_paint_corner_sparks()
	if _is_laying_skid and absf(blend - _painted_heat_blend) >= 0.02:
		_painted_heat_blend = blend
		_paint_skid(_active_skid_left, false, blend)
		_paint_skid(_active_skid_right, false, blend)
		_paint_skid(_active_halo_left, true, blend)
		_paint_skid(_active_halo_right, true, blend)
	if _drift_smoke == null:
		return
	var smoking := is_drifting() and _is_running and not _is_crashed
	_drift_smoke.emitting = smoking
	if smoking:
		_paint_drift_smoke(blend)


func _paint_drift_smoke(blend: float) -> void:
	if _drift_smoke == null:
		return
	var style := DriftTrails.get_trail(_trail_id)
	var color := style.head.lerp(HEAT_GOLD_HEAD, blend)
	var density := lerpf(drift_smoke_ratio_min, drift_smoke_ratio_max, _current_drift_heat())
	_apply_cpu_density(_drift_smoke, color, density, 0.22, 0.48)


func _emit_drift_intensity(intensity: float) -> void:
	var settled := is_zero_approx(intensity) and not is_zero_approx(_last_emitted_intensity)
	if not settled and absf(intensity - _last_emitted_intensity) < DRIFT_INTENSITY_STEP:
		return
	_last_emitted_intensity = intensity
	EventBus.drift_intensity_changed.emit(intensity)


func activate_turbo() -> void:
	if _is_crashed or not _is_running:
		return
	var already := _turbo_left > 0.0
	_turbo_left = TURBO_SECONDS
	_exhaust.emitting = true
	_update_speed_scale()
	if already:
		return
	EventBus.turbo_changed.emit(true)


func apply_hitstop(seconds: float) -> void:
	_hitstop_left = maxf(_hitstop_left, seconds)
	_graze_sparks.restart()
	_graze_sparks.emitting = true


func apply_micro_hitstop() -> void:
	_hitstop_left = maxf(_hitstop_left, micro_hitstop_seconds)


func near_miss_hitstop_seconds() -> float:
	return NEAR_MISS_HITSTOP_SECONDS


func apply_skin(skin_id: String) -> void:
	_skid_color = CarSkins.skid_color_of(skin_id)
	var stale: Array[Node] = []
	for child in _visual.get_children():
		if child is Polygon2D:
			stale.append(child)
	for node: Node in stale:
		_visual.remove_child(node)
		node.free()
	var points := CarSkins.part_points(skin_id)
	var colors := CarSkins.part_colors(skin_id)
	for i in points.size():
		var poly := Polygon2D.new()
		poly.polygon = points[i]
		poly.color = colors[i]
		poly.antialiased = true
		_visual.add_child(poly)
	_visual.move_child(_rear_left, -1)
	_visual.move_child(_rear_right, -1)
	_build_headlight_glow()
	_sync_accents(skin_id)


func shift_world(delta: Vector2) -> void:
	global_position += delta
	for line: Line2D in _skid_lines:
		_shift_line(line, delta)
	for line: Line2D in _skid_halos:
		_shift_line(line, delta)
	_shift_line(_exhaust_line, delta)


func _on_world_shifted(delta: Vector2) -> void:
	shift_world(delta)


func reset_for_run(spawn_position: Vector2) -> void:
	_kill_flash()
	_clear_skids_now()
	_clear_exhaust_trail()
	_stop_particles()
	_is_crashed = false
	_is_running = false
	_hitstop_left = 0.0
	velocity = Vector2.ZERO
	_reset_drift_heat()
	_brush_left = 0.0
	_brush_spark_ready = 0.0
	_clear_steer_buffers()
	_distance = 0.0
	_last_emitted_distance = 0.0
	_refresh_track_speed_multiplier()
	_reset_speed_ease_in()
	_speed_scale = _combined_speed_scale()
	_last_emitted_scale = _speed_scale
	_last_emitted_intensity = 0.0
	_invulnerable_left = 0.0
	_turbo_left = 0.0
	_visual.modulate = Color.WHITE
	_visual.rotation = 0.0
	_visual.position = Vector2.ZERO
	clear_hold_gate()
	_apply_steer(0.0)
	_end_skid_pair()
	_set_corner_sparks(false)
	_set_drift_active(false)
	EventBus.drift_intensity_changed.emit(0.0)
	EventBus.turbo_changed.emit(false)
	global_position = spawn_position
	rotation = 0.0
	velocity = Vector2.ZERO
	_hide_showcase_trail()
	EventBus.distance_changed.emit(0.0)
	EventBus.speed_scale_changed.emit(_speed_scale)
	queue_redraw()


func revive_at(world_position: Vector2, tangent: Vector2) -> void:
	_kill_flash()
	_is_crashed = false
	_is_running = true
	_hitstop_left = 0.0
	_reset_drift_heat()
	_brush_left = 0.0
	_clear_steer_buffers()
	_apply_steer(0.0)
	_end_skid_pair()
	_set_corner_sparks(false)
	global_position = world_position
	var heading := tangent
	if heading.length_squared() < 0.0001:
		heading = Vector2.UP
	else:
		heading = heading.normalized()
	rotation = heading.angle() + PI * 0.5
	# Crash damping has already bled velocity off. Ease back in instead of snapping to cruise.
	begin_speed_ease_in()
	_update_speed_scale()
	var current_speed: float = 0.0
	if stats != null:
		current_speed = stats.forward_speed * _speed_scale
	velocity = -transform.y * current_speed
	_invulnerable_left = INVULN_SECONDS
	_visual.modulate = Color.WHITE


func _on_run_started() -> void:
	_is_running = true
	_refresh_track_speed_multiplier()
	_reset_speed_ease_in()
	_update_speed_scale()
	clear_hold_gate()
	_apply_steer(0.0)
	_visual.position = Vector2.ZERO
	_set_headlights_visible(false)
	_hide_showcase_trail()
	queue_redraw()


func _draw() -> void:
	if _is_running or _is_crashed:
		return
	# Counter-rotate so the disc stays flat on the ground while the car yaws.
	var spin := -rotation
	_rebuild_podium_cache(spin)
	# Soft contact shadow sits under the hologram so the car reads as grounded.
	draw_colored_polygon(_podium_disc_a, Color(0.0, 0.0, 0.0, 0.28))
	draw_colored_polygon(_podium_disc_b, Color(0.0, 0.0, 0.0, 0.46))
	draw_polyline(_podium_ring_a, Color(0.2, 0.9, 1.0, 0.22), 8.0, true)
	draw_polyline(_podium_ring_b, Color(0.35, 0.97, 1.0, 0.95), 2.5, true)
	draw_polyline(_podium_ring_c, Color(1.0, 0.8, 0.28, 0.85), 1.5, true)


func _rebuild_podium_cache(spin: float) -> void:
	if is_equal_approx(spin, _podium_spin) and not _podium_disc_a.is_empty():
		return
	_podium_spin = spin
	_podium_disc_a = _fill_podium_disc(spin, 46.0, 16.0, 22.0)
	_podium_disc_b = _fill_podium_disc(spin, 34.0, 12.0, 18.0)
	_podium_ring_a = _fill_podium_ring(spin, 62.0, 18.0)
	_podium_ring_b = _fill_podium_ring(spin, 48.0, 14.0)
	_podium_ring_c = _fill_podium_ring(spin, 30.0, 8.0)


func _fill_podium_disc(spin: float, radius_x: float, radius_y: float, drop: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	points.resize(24)
	for i in 24:
		var angle := TAU * float(i) / 24.0
		var world := Vector2(cos(angle) * radius_x, sin(angle) * radius_y + drop)
		points[i] = world.rotated(spin)
	return points


func _fill_podium_ring(spin: float, radius_x: float, radius_y: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	points.resize(41)
	for i in 40:
		var angle := TAU * float(i) / 40.0
		var world := Vector2(cos(angle) * radius_x, sin(angle) * radius_y)
		points[i] = world.rotated(spin)
	points[40] = points[0]
	return points


func _on_skin_equipped(skin_id: String) -> void:
	apply_skin(skin_id)


func _on_trail_equipped(trail_id: String) -> void:
	_apply_trail(trail_id)


func _on_cosmetic_previewed(skin_id: String, trail_id: String, show_ribbon: bool) -> void:
	apply_skin(skin_id)
	_apply_trail(trail_id)
	_showcase_trail = show_ribbon and (not _is_running or _is_crashed)
	_update_showcase_trail()


func _on_cosmetic_preview_cleared() -> void:
	apply_skin(SaveManager.selected_skin)
	_apply_trail(SaveManager.selected_trail)
	_hide_showcase_trail()


func _apply_trail(trail_id: String) -> void:
	_trail_id = trail_id
	_paint_corner_sparks()
	var live_blend := _gold_blend()
	for i in _skid_lines.size():
		var line: Line2D = _skid_lines[i]
		if not is_instance_valid(line):
			continue
		var blend := live_blend if line == _active_skid_left or line == _active_skid_right else 0.0
		_paint_skid(line, false, blend)
		if i >= _skid_halos.size() or not is_instance_valid(_skid_halos[i]):
			continue
		var halo: Line2D = _skid_halos[i]
		var halo_blend := live_blend if halo == _active_halo_left or halo == _active_halo_right else 0.0
		_paint_skid(halo, true, halo_blend)
	_paint_preview_trails()
	_paint_drift_smoke(live_blend)


func _update_showcase_idle(delta: float) -> void:
	var showcasing := not _is_running and not _is_crashed
	if not showcasing:
		_visual.position = Vector2.ZERO
		_set_headlights_visible(false)
		return
	_idle_time += delta
	_visual.position = Vector2(
		sin(_idle_time * 31.0) * 0.35,
		sin(_idle_time * 28.0) * IDLE_BOB_PX
	)
	var pulse := lerpf(GLOW_MIN_ALPHA, GLOW_MAX_ALPHA, absf(sin(_idle_time * 5.0)))
	_set_headlight_alpha(pulse)


func _sync_accents(skin_id: String) -> void:
	if _accents == null or not is_instance_valid(_accents):
		_accents = CarAccents.new()
		_visual.add_child(_accents)
	_accents.skin_id = skin_id
	_visual.move_child(_accents, -1)
	_accents.queue_redraw()


func _build_headlight_glow() -> void:
	_glow_left = _make_headlight_glow(Vector2(-15.0, -36.0))
	_glow_right = _make_headlight_glow(Vector2(15.0, -36.0))
	_set_headlights_visible(not _is_running and not _is_crashed)


func _make_headlight_glow(at: Vector2) -> Polygon2D:
	var glow := Polygon2D.new()
	glow.polygon = PackedVector2Array([
		at + Vector2(-5.0, 2.0),
		at + Vector2(-2.0, -4.0),
		at + Vector2(2.0, -4.0),
		at + Vector2(5.0, 2.0),
	])
	glow.color = Color(1.0, 0.95, 0.72, GLOW_MIN_ALPHA)
	glow.antialiased = true
	glow.z_index = 1
	glow.visible = false
	_visual.add_child(glow)
	return glow


func _set_headlights_visible(show_glow: bool) -> void:
	if _glow_left != null and is_instance_valid(_glow_left):
		_glow_left.visible = show_glow
	if _glow_right != null and is_instance_valid(_glow_right):
		_glow_right.visible = show_glow


func _set_headlight_alpha(alpha: float) -> void:
	_set_headlights_visible(true)
	_apply_glow_alpha(_glow_left, alpha)
	_apply_glow_alpha(_glow_right, alpha)


func _apply_glow_alpha(glow: Polygon2D, alpha: float) -> void:
	if glow == null or not is_instance_valid(glow):
		return
	var color := glow.color
	color.a = alpha
	glow.color = color


func _update_speed_scale() -> void:
	_speed_scale = _combined_speed_scale()
	var reported := _speed_scale
	if _turbo_left > 0.0:
		reported *= TURBO_SPEED_MULTIPLIER
	if absf(reported - _last_emitted_scale) < SCALE_EMIT_STEP:
		return
	_last_emitted_scale = reported
	EventBus.speed_scale_changed.emit(reported)


func _combined_speed_scale() -> float:
	var distance_scale: float = 1.0
	if _track_config != null:
		distance_scale = _track_config.speed_scale_for(_distance)
	return distance_scale * _track_speed_multiplier * _ease_in


func _target_speed_without_ease() -> float:
	if stats == null:
		return 0.0
	var distance_scale: float = 1.0
	if _track_config != null:
		distance_scale = _track_config.speed_scale_for(_distance)
	var turbo: float = TURBO_SPEED_MULTIPLIER if _turbo_left > 0.0 else 1.0
	return stats.forward_speed * distance_scale * _track_speed_multiplier * turbo


func _refresh_track_speed_multiplier() -> void:
	_track_speed_multiplier = TrackSelect.speed_multiplier()


func _reset_speed_ease_in() -> void:
	_ease_in = 1.0
	_ease_in_from = 1.0
	_ease_in_elapsed = 0.0
	_ease_in_active = false


func _tick_speed_ease_in(delta: float) -> void:
	if not _ease_in_active:
		return
	_ease_in_elapsed += delta
	var duration: float = maxf(speed_ease_in_seconds, 0.001)
	var t: float = clampf(_ease_in_elapsed / duration, 0.0, 1.0)
	var smoothed: float = t * t * (3.0 - 2.0 * t)
	_ease_in = lerpf(_ease_in_from, 1.0, smoothed)
	if t < 1.0:
		return
	_ease_in = 1.0
	_ease_in_active = false


func _tick_turbo(delta: float) -> void:
	if _turbo_left <= 0.0:
		return
	_turbo_left = maxf(_turbo_left - delta, 0.0)
	if _turbo_left > 0.0:
		return
	_finish_turbo()


func _finish_turbo() -> void:
	_turbo_left = 0.0
	if is_instance_valid(_exhaust):
		_exhaust.emitting = false
	_clear_exhaust_trail()
	_update_speed_scale()
	EventBus.turbo_changed.emit(false)


func _update_exhaust_trail() -> void:
	if _turbo_left <= 0.0:
		_clear_exhaust_trail()
		return
	if _exhaust_line == null:
		_exhaust_line = _make_exhaust_line()
		_skid_layer.add_child(_exhaust_line)
	var rear := (_rear_left.global_position + _rear_right.global_position) * 0.5
	_exhaust_line.add_point(_exhaust_line.to_local(rear))
	while _exhaust_line.get_point_count() > EXHAUST_POINTS:
		_exhaust_line.remove_point(0)


func _make_exhaust_line() -> Line2D:
	var line := Line2D.new()
	line.width = 12.0
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.45, 1.0, 0.95, 0.0))
	gradient.set_color(1, Color(0.75, 1.0, 1.0, 0.95))
	line.gradient = gradient
	line.antialiased = true
	line.top_level = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	return line


func _clear_exhaust_trail() -> void:
	if _exhaust_line == null:
		return
	if is_instance_valid(_exhaust_line):
		_exhaust_line.queue_free()
	_exhaust_line = null


func _shift_line(line: Line2D, delta: Vector2) -> void:
	if line == null or not is_instance_valid(line):
		return
	# Points stay local. Moving the node avoids retessellating every sample on recenter.
	line.position += delta


func _apply_steer(next_steer: float) -> void:
	var changed := not is_equal_approx(next_steer, _steer)
	_steer = next_steer
	if changed:
		EventBus.steer_changed.emit(_steer)


func _handle_steer_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed and not touch.canceled:
		_held_touches[touch.index] = touch.position.x
		if _active_touch_index != NO_TOUCH_INDEX:
			return
		_begin_steer_pointer(touch.index, touch.position.x)
		return
	_held_touches.erase(touch.index)
	if touch.index != _active_touch_index:
		return
	# Hand steering to a finger that is still down before starting lift grace.
	if not _held_touches.is_empty():
		_pointer_down = false
		_active_touch_index = NO_TOUCH_INDEX
		_adopt_held_touch()
		return
	_release_steer_pointer()


func _handle_steer_drag(drag: InputEventScreenDrag) -> void:
	_held_touches[drag.index] = drag.position.x
	if drag.index != _active_touch_index:
		return
	_pointer_down = true
	_pointer_x = drag.position.x
	_lift_grace_left = 0.0
	_grace_steer = 0.0


func _adopt_held_touch() -> void:
	if _held_touches.is_empty():
		return
	for touch_index: Variant in _held_touches.keys():
		_begin_steer_pointer(int(touch_index), float(_held_touches[touch_index]))
		return


func _begin_steer_pointer(touch_index: int, pointer_x: float) -> void:
	_active_touch_index = touch_index
	_pointer_down = true
	_pointer_x = pointer_x
	_lift_grace_left = 0.0
	_grace_steer = 0.0


func _release_steer_pointer() -> void:
	var released_steer := _steer_from_pointer_x()
	_pointer_down = false
	_active_touch_index = NO_TOUCH_INDEX
	# Tutorial freeze needs a live hold, so a lift must drop steer immediately.
	if _forward_held or is_zero_approx(released_steer):
		_lift_grace_left = 0.0
		_grace_steer = 0.0
		return
	_grace_steer = released_steer
	_lift_grace_left = THUMB_LIFT_GRACE_SECONDS


func _clear_steer_buffers() -> void:
	_pointer_down = false
	_pointer_x = 0.0
	_active_touch_index = NO_TOUCH_INDEX
	_lift_grace_left = 0.0
	_grace_steer = 0.0
	_held_touches.clear()


func _tick_lift_grace(delta: float) -> void:
	if _lift_grace_left <= 0.0:
		return
	if _forward_held:
		_lift_grace_left = 0.0
		_grace_steer = 0.0
		return
	_lift_grace_left = maxf(_lift_grace_left - delta, 0.0)
	if _lift_grace_left <= 0.0:
		_grace_steer = 0.0


func _steer_from_pointer_x() -> float:
	var half_width: float = get_viewport().get_visible_rect().size.x * 0.5
	if _pointer_x < half_width:
		return -1.0
	return 1.0


func _read_steer() -> float:
	var key_axis: float = Input.get_axis("ui_left", "ui_right")
	if absf(key_axis) > 0.01:
		return signf(key_axis)
	if _pointer_down:
		return _steer_from_pointer_x()
	if _lift_grace_left > 0.0 and not _forward_held:
		return _grace_steer
	return 0.0


func _set_drift_active(active: bool) -> void:
	if active == _drift_active:
		return
	_drift_active = active
	EventBus.drift_active_changed.emit(active)


func _update_skids() -> void:
	var heading: Vector2 = -transform.y
	var slip_deg: float = 0.0
	if velocity.length_squared() > 16.0:
		slip_deg = absf(rad_to_deg(angle_difference(velocity.angle(), heading.angle())))
	var should_skid: bool = slip_deg >= stats.drift_mark_angle_deg
	_set_corner_sparks(should_skid)
	if should_skid:
		if not _is_laying_skid:
			_begin_skid_pair()
		_append_skid_points()
		return
	if _is_laying_skid:
		_end_skid_pair()


func _begin_skid_pair() -> void:
	_is_laying_skid = true
	_painted_heat_blend = -1.0
	_active_halo_left = _spawn_skid(true)
	_active_halo_right = _spawn_skid(true)
	_active_skid_left = _spawn_skid(false)
	_active_skid_right = _spawn_skid(false)
	_trim_skid_lines()


func _spawn_skid(halo: bool) -> Line2D:
	var line := _take_skid_line(halo)
	if line.get_parent() != _skid_layer:
		if line.get_parent() != null:
			line.get_parent().remove_child(line)
		_skid_layer.add_child(line)
	if halo:
		_skid_halos.append(line)
	else:
		_skid_lines.append(line)
	return line


func _append_skid_points() -> void:
	if _active_skid_left == null or _active_skid_right == null:
		return
	var left := _rear_left.global_position
	var right := _rear_right.global_position
	if not _skid_spacing_ready(_active_skid_left, left):
		return
	_active_skid_left.add_point(_active_skid_left.to_local(left))
	_active_skid_right.add_point(_active_skid_right.to_local(right))
	if _active_halo_left != null:
		_active_halo_left.add_point(_active_halo_left.to_local(left))
	if _active_halo_right != null:
		_active_halo_right.add_point(_active_halo_right.to_local(right))
	_cap_skid_line(_active_skid_left)
	_cap_skid_line(_active_skid_right)
	_cap_skid_line(_active_halo_left)
	_cap_skid_line(_active_halo_right)


func _skid_spacing_ready(line: Line2D, world_point: Vector2) -> bool:
	var count := line.get_point_count()
	if count == 0:
		return true
	var last_global := line.to_global(line.get_point_position(count - 1))
	return last_global.distance_squared_to(world_point) >= SKID_POINT_SPACING_SQ


func _cap_skid_line(line: Line2D) -> void:
	if line == null:
		return
	while line.get_point_count() > SKID_POINT_CAP:
		line.remove_point(0)


func _end_skid_pair() -> void:
	_is_laying_skid = false
	_painted_heat_blend = -1.0
	_active_skid_left = null
	_active_skid_right = null
	_active_halo_left = null
	_active_halo_right = null


func _make_skid_line(halo: bool) -> Line2D:
	var line := Line2D.new()
	_paint_skid(line, halo, _gold_blend())
	# Crisp unheated rubber reads on dark asphalt; halo stays a hard ribbon too.
	line.antialiased = false
	line.top_level = true
	line.z_index = -1 if halo else 0
	line.joint_mode = Line2D.LINE_JOINT_BEVEL
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	return line


func _dress_particles() -> void:
	ParticleArt.apply_dot(_crash_burst)
	ParticleArt.apply_spark(_graze_sparks)
	ParticleArt.apply_spark(_corner_sparks)
	ParticleArt.apply_dot(_exhaust)
	ParticleArt.apply_dot(_drift_smoke)
	ParticleArt.apply_spark(_brush_sparks)


func _set_corner_sparks(active: bool) -> void:
	if _corner_sparks == null:
		return
	_corner_sparks.emitting = active
	if active:
		_paint_corner_sparks()


func _paint_corner_sparks() -> void:
	if _corner_sparks == null:
		return
	var style := DriftTrails.get_trail(_trail_id)
	var color := style.head.lerp(HEAT_GOLD_HEAD, _gold_blend())
	var density := lerpf(0.45, 1.0, _current_drift_heat())
	_apply_cpu_density(_corner_sparks, color, density, 0.1, 0.2)


func _apply_cpu_density(
	particles: CPUParticles2D,
	base_color: Color,
	density: float,
	scale_min: float,
	scale_max: float
) -> void:
	if particles == null:
		return
	# Keep amount fixed so the emitter does not restart while density changes.
	var clamped := clampf(density, 0.15, 1.0)
	var color := base_color
	color.a = base_color.a * clamped
	particles.color = color
	particles.scale_amount_min = scale_min * lerpf(0.75, 1.15, clamped)
	particles.scale_amount_max = scale_max * lerpf(0.75, 1.2, clamped)


func _paint_skid(line: Line2D, halo: bool, blend: float = 0.0) -> void:
	if line == null or not is_instance_valid(line):
		return
	var style := DriftTrails.get_trail(_trail_id)
	line.width = style.halo_width if halo else style.width
	var gradient := line.gradient
	if gradient == null:
		gradient = Gradient.new()
		line.gradient = gradient
	if halo:
		gradient.set_color(0, style.halo_tail.lerp(HEAT_GOLD_HALO_TAIL, blend))
		gradient.set_color(1, style.halo_head.lerp(HEAT_GOLD_HALO_HEAD, blend))
	else:
		gradient.set_color(0, style.tail.lerp(HEAT_GOLD_TAIL, blend))
		gradient.set_color(1, style.head.lerp(HEAT_GOLD_HEAD, blend))


func _trim_skid_lines() -> void:
	while _skid_lines.size() > stats.max_skid_lines:
		var oldest: Line2D = _skid_lines.pop_front()
		_fade_and_free_skid(oldest)
		if _skid_halos.is_empty():
			continue
		_fade_and_free_skid(_skid_halos.pop_front())


func _fade_and_free_skid(line: Line2D) -> void:
	if not is_instance_valid(line):
		return
	_prune_skid_tweens()
	var tween := create_tween()
	_skid_fade_tweens.append(tween)
	tween.tween_property(line, "modulate:a", 0.0, stats.skid_fade_seconds)
	tween.tween_callback(_recycle_skid_line.bind(line))


func _prune_skid_tweens() -> void:
	var write := 0
	for read in _skid_fade_tweens.size():
		var tween: Tween = _skid_fade_tweens[read]
		if tween == null or not tween.is_valid():
			continue
		_skid_fade_tweens[write] = tween
		write += 1
	_skid_fade_tweens.resize(write)


func _clear_skids_now() -> void:
	for tween: Tween in _skid_fade_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	_skid_fade_tweens.clear()
	_end_skid_pair()
	for line: Line2D in _skid_lines:
		_recycle_skid_line(line)
	for halo: Line2D in _skid_halos:
		_recycle_skid_line(halo)
	_skid_lines.clear()
	_skid_halos.clear()
	if _skid_layer == null:
		_exhaust_line = null
		_hide_showcase_trail()
		return
	var stale: Array[Node] = []
	for child in _skid_layer.get_children():
		stale.append(child)
	for node: Node in stale:
		if node == _exhaust_line:
			_skid_layer.remove_child(node)
			node.free()
			continue
		if node is Line2D:
			_recycle_skid_line(node as Line2D)
			continue
		_skid_layer.remove_child(node)
		node.free()
	_exhaust_line = null
	_hide_showcase_trail()


func _take_skid_line(halo: bool) -> Line2D:
	var line: Line2D
	if _skid_pool.is_empty():
		line = _make_skid_line(halo)
	else:
		line = _skid_pool.pop_back()
		_paint_skid(line, halo, _gold_blend())
		line.antialiased = false
		line.z_index = -1 if halo else 0
	line.clear_points()
	line.modulate = Color.WHITE
	line.visible = true
	line.top_level = true
	return line


func _recycle_skid_line(line: Line2D) -> void:
	if line == null or not is_instance_valid(line):
		return
	line.clear_points()
	line.modulate = Color.WHITE
	line.visible = false
	if line.get_parent() != null:
		line.get_parent().remove_child(line)
	if not _skid_pool.has(line):
		_skid_pool.append(line)


func _warm_particles() -> void:
	var emitters: Array[CPUParticles2D] = [
		_crash_burst,
		_graze_sparks,
		_corner_sparks,
		_exhaust,
		_drift_smoke,
		_brush_sparks,
	]
	for particles: CPUParticles2D in emitters:
		if particles == null:
			continue
		particles.visible = false
		particles.restart()
		particles.emitting = true
	call_deferred("_finish_particle_warm")


func _finish_particle_warm() -> void:
	_stop_particles()
	if _crash_burst != null:
		_crash_burst.visible = true
	if _graze_sparks != null:
		_graze_sparks.visible = true
	if _corner_sparks != null:
		_corner_sparks.visible = true
	if _exhaust != null:
		_exhaust.visible = true
	if _drift_smoke != null:
		_drift_smoke.visible = true
	if _brush_sparks != null:
		_brush_sparks.visible = true


func _stop_particles() -> void:
	_crash_burst.emitting = false
	_graze_sparks.emitting = false
	_corner_sparks.emitting = false
	_exhaust.emitting = false
	if _drift_smoke != null:
		_drift_smoke.emitting = false
	if _brush_sparks != null:
		_brush_sparks.emitting = false


func _on_guardrail_brushed(_world_position: Vector2, outward_normal: Vector2) -> void:
	if _is_crashed or not _is_running:
		return
	_brush_left = BRUSH_HOLD_SECONDS
	if _brush_sparks == null:
		return
	var spark_dir := outward_normal
	if spark_dir.length_squared() < 0.0001:
		spark_dir = Vector2.RIGHT
	_brush_sparks.direction = spark_dir.normalized()
	if _brush_spark_ready > 0.0:
		_brush_sparks.emitting = true
		return
	_brush_spark_ready = brush_spark_cooldown
	_brush_sparks.restart()
	_brush_sparks.emitting = true


func _tick_brush(delta: float) -> void:
	_brush_spark_ready = maxf(_brush_spark_ready - delta, 0.0)
	if _brush_left <= 0.0:
		if _brush_sparks != null:
			_brush_sparks.emitting = false
		return
	_brush_left = maxf(_brush_left - delta, 0.0)
	if _brush_sparks != null:
		_brush_sparks.emitting = _brush_left > 0.0


func _ensure_preview_trails() -> void:
	if _preview_skid_left != null and is_instance_valid(_preview_skid_left):
		return
	_preview_halo_left = _make_preview_line(true)
	_preview_halo_right = _make_preview_line(true)
	_preview_skid_left = _make_preview_line(false)
	_preview_skid_right = _make_preview_line(false)


func _make_preview_line(halo: bool) -> Line2D:
	var line := _make_skid_line(halo)
	line.top_level = false
	add_child(line)
	return line


func _paint_preview_trails() -> void:
	if _preview_skid_left == null or not is_instance_valid(_preview_skid_left):
		return
	_paint_skid(_preview_halo_left, true, 0.0)
	_paint_skid(_preview_halo_right, true, 0.0)
	_paint_skid(_preview_skid_left, false, 0.0)
	_paint_skid(_preview_skid_right, false, 0.0)


func _update_showcase_trail() -> void:
	if not _showcase_trail or (_is_running and not _is_crashed):
		_set_preview_trails_visible(false)
		return
	_ensure_preview_trails()
	_set_preview_trails_visible(true)
	var left := to_local(_rear_left.global_position)
	var right := to_local(_rear_right.global_position)
	_fill_preview_trail(_preview_halo_left, left)
	_fill_preview_trail(_preview_halo_right, right)
	_fill_preview_trail(_preview_skid_left, left)
	_fill_preview_trail(_preview_skid_right, right)


func _fill_preview_trail(line: Line2D, rear: Vector2) -> void:
	if line == null or not is_instance_valid(line):
		return
	line.clear_points()
	for i in SHOWCASE_TRAIL_POINTS:
		var along := float(i) * SHOWCASE_TRAIL_SPACING
		line.add_point(rear + Vector2(0.0, along))


func _set_preview_trails_visible(show_trails: bool) -> void:
	_set_line_visible(_preview_halo_left, show_trails)
	_set_line_visible(_preview_halo_right, show_trails)
	_set_line_visible(_preview_skid_left, show_trails)
	_set_line_visible(_preview_skid_right, show_trails)


func _set_line_visible(line: Line2D, show_line: bool) -> void:
	if line == null or not is_instance_valid(line):
		return
	line.visible = show_line


func _hide_showcase_trail() -> void:
	_showcase_trail = false
	_set_preview_trails_visible(false)


func _on_crashed() -> void:
	if _is_crashed:
		return
	_is_crashed = true
	clear_hold_gate()
	_clear_steer_buffers()
	_apply_steer(0.0)
	_end_skid_pair()
	_set_corner_sparks(false)
	_set_drift_active(false)
	_reset_drift_heat()
	_emit_drift_intensity(0.0)
	_brush_left = 0.0
	_tick_brush(0.0)
	if _turbo_left > 0.0:
		_finish_turbo()
	_crash_burst.restart()
	_crash_burst.emitting = true
	_graze_sparks.restart()
	_graze_sparks.emitting = true
	_flash_impact()


func _flash_impact() -> void:
	_kill_flash()
	_visual.modulate = Color(3.5, 3.5, 3.5)
	var tween := create_tween()
	# Hitstop scales game time, so the white flash has to fade on the real clock.
	tween.set_ignore_time_scale(true)
	_flash_tween = tween
	tween.tween_property(_visual, "modulate", Color.WHITE, 0.12)


func _kill_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null


class CarAccents extends Node2D:
	var skin_id: String = ""

	func _draw() -> void:
		CarArt.draw_accents(self, skin_id, Vector2.ZERO, 1.0)
