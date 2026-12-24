class_name TrackGenerator
extends Node2D

const CoinScene: PackedScene = preload("res://scenes/coin.tscn")
const MIN_SIDE_POINTS := 8
const RECENTER_LIMIT := 1200.0
const PYLON_SPACING := 180.0
const PYLON_CAPACITY := 48
const PYLON_OUTSET := 36.0
const HAZARD_START := 1500.0
const STRAIGHT_CURVE := 0.55
const CLEARANCE := 220.0
const CLEARANCE_SQ := 48400.0
const BARRIER_GAP_MIN := 900.0
const BARRIER_GAP_MAX := 1400.0
const LANE_OFFSET_RATIO := 0.25
const BARRIER_HALF_ACROSS := 28.0
const BARRIER_HALF_ALONG := 18.0
const CAR_HALF_WIDTH := 20.0
const CAR_HALF_LENGTH := 44.0
const CLOSE_CALL_GAP := 45.0
const CLOSE_CALL_POINTS := 15
const EDGE_FORGIVE := 36.0
const PAD_GAP_MIN := 3500.0
const PAD_GAP_MAX := 5000.0
const FIRST_PAD_MIN := 1800.0
const FIRST_PAD_MAX := 2400.0
const SECTOR_SPAN := 2500.0
const SECTOR_BONUS := 15
const PAD_RADIUS := 36.0
const ZONE_CURVE := 2.0
const ZONE_HALF_LENGTH := 130.0
const ZONE_GAP := 900.0
const ZONE_DRIFT_RATIO := 0.7
const ZONE_POINTS := 25
const BIOME_SPAN := 5000.0
const MAX_MULTIPLIER := 4
const REBUILD_SEGMENT_BATCH := 12
const COIN_POOL_SIZE := 16
const BURST_POOL_SIZE := 8
const NEAREST_WINDOW := 10
const BIOME_COLOR_STEP := 0.04
const INNER_RADIUS_SCALE := 0.82
const ACUTE_TURN := 0.42
const BEVEL_CUT_RATIO := 0.38
const BEVEL_CUT_MAX := 16.0
const ROADSIDE_CLEARANCE := 52.0
const MIN_ROAD_HALF := 56.0

@export var config: TrackConfig
@export var player: PlayerCar
@export var apex_curve_threshold: float = 2.0
@export var apex_lead_distance: float = 220.0
@export var apex_chevron_count: int = 4
@export var apex_alpha: float = 0.42
@export var brush_band: float = 0.0

@onready var _asphalt: Polygon2D = $Asphalt
@onready var _border_left: Line2D = $BorderLeft
@onready var _border_right: Line2D = $BorderRight
@onready var _dashes: CenterDashes = $CenterDashes

var _center: PackedVector2Array = PackedVector2Array()
var _path_distance: PackedFloat32Array = PackedFloat32Array()
var _half_widths: PackedFloat32Array = PackedFloat32Array()
var _rail_left: PackedVector2Array = PackedVector2Array()
var _rail_right: PackedVector2Array = PackedVector2Array()
var _zone_hud_active: bool = false
var _coins: Array[Coin] = []
var _next_distance: float = 0.0
var _next_coin_distance: float = 0.0
var _multiplier: int = 1
var _graze_time: float = 0.0
var _clear_time: float = 0.0
var _decay_ratio: float = -1.0
var _has_crashed: bool = false
var _is_dirty: bool = true
var _pending_segments: int = 0
var _force_rebuild: bool = false
var _visual_shift_y: float = 0.0
var _best_marker: BestMarker
var _decor: TrackDecor
var _lane_glow: Line2D
var _shoulder_left: Line2D
var _shoulder_right: Line2D
var _shoulder_glow_left: Line2D
var _shoulder_glow_right: Line2D
var _edge_hot_left: Line2D
var _edge_hot_right: Line2D
var _pylon_distance: PackedFloat32Array = PackedFloat32Array()
var _pylon_count: int = 0
var _pylon_cursor: int = 0
var _next_pylon_distance: float = 0.0
var _next_barrier_distance: float = 0.0
var _next_pad_distance: float = 0.0
var _next_sector_index: int = 1
var _next_zone_distance: float = 0.0
var _barriers: Array[Barrier] = []
var _pads: Array[BoostPad] = []
var _zones: Array[DriftZone] = []
var _palette_border: Array[Color] = []
var _palette_dash: Array[Color] = []
var _palette_ground: Array[Color] = []
var _current_border: Color = Color(0.2, 0.95, 1.0, 1.0)
var _current_dash: Color = Color(0.98, 0.96, 0.9, 0.95)
var _current_ground: Color = Color(0.07, 0.09, 0.08, 1.0)
var _biome_ready: bool = false
var _buildings: Array[RoadsideBuilding] = []
var _sky_row: BuildingRowState = BuildingRowState.new()
var _mid_row: BuildingRowState = BuildingRowState.new()
var _skip_run_started_reset: bool = false
var _road_hit: RoadHit = RoadHit.new()
var _nearest_hint: int = 0
var _coin_pool: Array[Coin] = []
var _burst_pool: Array[CPUParticles2D] = []
var _left_halves: PackedFloat32Array = PackedFloat32Array()
var _right_halves: PackedFloat32Array = PackedFloat32Array()
var _blur_left: PackedFloat32Array = PackedFloat32Array()
var _blur_right: PackedFloat32Array = PackedFloat32Array()
var _rail_scratch: PackedVector2Array = PackedVector2Array()
var _asphalt_poly: PackedVector2Array = PackedVector2Array()
var _glow_left: PackedVector2Array = PackedVector2Array()
var _glow_right: PackedVector2Array = PackedVector2Array()
var _biome_border_q: Color = Color(0.0, 0.0, 0.0, 0.0)
var _biome_dash_q: Color = Color(0.0, 0.0, 0.0, 0.0)


func _ready() -> void:
	if config == null:
		config = load("res://resources/track_config.tres") as TrackConfig
	_next_coin_distance = config.straight_runway + config.curve_ease_distance
	_next_pad_distance = randf_range(FIRST_PAD_MIN, FIRST_PAD_MAX)
	_next_sector_index = 1
	_best_marker = BestMarker.new()
	_best_marker.z_index = 4
	add_child(_best_marker)
	_decor = TrackDecor.new()
	_decor.name = "TrackDecor"
	_decor.z_index = 2
	add_child(_decor)
	# Center wash hid the dashes. Shoulders carry the neon edge instead.
	_lane_glow = _make_road_line(8.0, 0)
	_lane_glow.visible = false
	_shoulder_glow_left = _make_road_line(14.0, 1, false)
	_shoulder_glow_right = _make_road_line(14.0, 1, false)
	_shoulder_left = _make_road_line(3.0, 3)
	_shoulder_right = _make_road_line(3.0, 3)
	_edge_hot_left = _make_road_line(2.0, 4)
	_edge_hot_right = _make_road_line(2.0, 4)
	_apply_style()
	_build_palette()
	ParticleArt.warm()
	_warm_coin_pool()
	_seed_runway()
	EventBus.crashed.connect(_on_crashed)
	EventBus.run_started.connect(_on_run_started)


func _exit_tree() -> void:
	_free_pool_nodes()


func reset_run() -> void:
	_skip_run_started_reset = true
	_free_run_props()
	_center.clear()
	_path_distance.clear()
	_half_widths.clear()
	_rail_left = PackedVector2Array()
	_rail_right = PackedVector2Array()
	_visual_shift_y = 0.0
	_next_distance = 0.0
	_next_coin_distance = config.straight_runway + config.curve_ease_distance
	_next_pad_distance = randf_range(FIRST_PAD_MIN, FIRST_PAD_MAX)
	_next_sector_index = 1
	_next_barrier_distance = 0.0
	_next_zone_distance = 0.0
	_next_pylon_distance = 0.0
	_pylon_distance = PackedFloat32Array()
	_pylon_count = 0
	_pylon_cursor = 0
	_nearest_hint = 0
	_barriers.clear()
	_pads.clear()
	_zones.clear()
	_buildings.clear()
	_sky_row = BuildingRowState.new()
	_mid_row = BuildingRowState.new()
	_multiplier = 1
	_graze_time = 0.0
	_clear_time = 0.0
	_decay_ratio = -1.0
	_has_crashed = false
	_pending_segments = 0
	_set_zone_hud_active(false)
	_apply_style()
	_seed_runway()
	_force_rebuild = true
	_rebuild_if_due()
	push_biome()
	EventBus.multiplier_changed.emit(1)
	EventBus.multiplier_decay.emit(0.0)


func _free_run_props() -> void:
	for coin: Coin in _coins:
		_recycle_coin(coin)
	_coins.clear()
	var stale: Array[Node] = []
	for child in get_children():
		if child is CPUParticles2D:
			stale.append(child)
	for node: Node in stale:
		recycle_pickup_burst(node as CPUParticles2D)


func get_spawn_position() -> Vector2:
	if _center.is_empty():
		return Vector2(0.0, -80.0)
	return _center[mini(2, _center.size() - 1)]


func runway_end() -> float:
	if config == null:
		return 600.0
	return config.straight_runway


func road_shift_at_player() -> float:
	if player == null or config == null or _path_distance.is_empty():
		return 0.0
	var local := to_local(player.global_position)
	var index := _nearest_index(local)
	if index < 0 or index >= _path_distance.size():
		return 0.0
	var distance: float = _path_distance[index]
	var step: float = config.segment_length
	# Positive means the centerline is moving screen-right, so the bend is a right turn.
	return _center_x(distance + step) - _center_x(distance - step)


func get_recovery_pose(world_pos: Vector2) -> RecoveryPose:
	var local := to_local(world_pos)
	_ensure_window(local)
	return _pose_at(local)


func resume_run(world_pos: Vector2) -> void:
	_has_crashed = false
	_ensure_window(to_local(world_pos))
	_maybe_recenter()
	_rebuild_if_due()


func _physics_process(delta: float) -> void:
	if player == null or config == null:
		return
	# Results stay up after a crash; keep streaming only for revive.
	if _has_crashed:
		return
	_ensure_window(to_local(player.global_position))
	_maybe_recenter()
	_rebuild_if_due()
	var hit := _check_road(delta)
	_check_props(hit)
	_check_sectors(hit.distance)
	if player != null:
		_apply_biome(player.get_distance())


func _apply_style() -> void:
	_asphalt.color = config.asphalt_color
	_asphalt.antialiased = true
	_border_left.width = 8.0
	_border_right.width = 8.0
	_current_border = config.border_color
	_current_dash = config.dash_color
	_current_ground = config.grass_color
	_border_left.default_color = _current_border
	_border_right.default_color = _current_border
	_border_left.antialiased = true
	_border_right.antialiased = true
	_border_left.joint_mode = Line2D.LINE_JOINT_ROUND
	_border_right.joint_mode = Line2D.LINE_JOINT_ROUND
	_border_left.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_border_right.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_border_left.end_cap_mode = Line2D.LINE_CAP_ROUND
	_border_right.end_cap_mode = Line2D.LINE_CAP_ROUND


func _seed_runway() -> void:
	_center.clear()
	_path_distance.clear()
	_half_widths.clear()
	_next_distance = 0.0
	while _next_distance <= config.straight_runway:
		_append_point(_next_distance)
		_next_distance += config.segment_length
	_is_dirty = true


func _ensure_window(local_pos: Vector2) -> void:
	if config == null:
		return
	var added := 0
	if _center.is_empty():
		added += _extend_to(config.lookahead_distance)
	if _center.is_empty():
		_note_geometry(added)
		return
	var anchor := _nearest_index(local_pos)
	added += _extend_to(_path_distance[anchor] + config.lookahead_distance)
	anchor = _nearest_index(local_pos)
	var ahead: int = _center.size() - 1 - anchor
	if ahead < MIN_SIDE_POINTS:
		var extra := float(MIN_SIDE_POINTS - ahead) * config.segment_length
		added += _extend_to(_path_distance[_path_distance.size() - 1] + extra)
		anchor = _nearest_index(local_pos)
	var behind_limit := _path_distance[anchor] - config.cleanup_distance
	var remove_count := 0
	while _center.size() - remove_count > MIN_SIDE_POINTS and anchor - remove_count > MIN_SIDE_POINTS:
		if _path_distance[remove_count] >= behind_limit:
			break
		remove_count += 1
	if remove_count > 0:
		_copy_range(remove_count)
		_cull_props()
	# Dropped samples sit past cleanup_distance, so they share the off-screen extend batch.
	_note_geometry(maxi(added, remove_count))
	if player != null:
		_cleanup_coins(player.global_position.y + config.cleanup_distance)


func _extend_to(target_distance: float) -> int:
	var added := 0
	var guard := 0
	while _next_distance <= target_distance and guard < 500:
		_append_point(_next_distance)
		_next_distance += config.segment_length
		added += 1
		guard += 1
	return added


func _note_geometry(count: int) -> void:
	if count <= 0:
		return
	_pending_segments += count


func _rebuild_if_due() -> void:
	if not _force_rebuild and not _is_dirty and _pending_segments < REBUILD_SEGMENT_BATCH:
		return
	_rebuild_meshes()
	_pending_segments = 0
	_force_rebuild = false
	_is_dirty = false


func _copy_range(start: int) -> void:
	var write := 0
	for read in range(start, _center.size()):
		_center[write] = _center[read]
		_path_distance[write] = _path_distance[read]
		_half_widths[write] = _half_widths[read]
		write += 1
	_center.resize(write)
	_path_distance.resize(write)
	_half_widths.resize(write)
	_nearest_hint = clampi(_nearest_hint - start, 0, maxi(_center.size() - 1, 0))


func _cleanup_coins(cutoff_y: float) -> void:
	var write := 0
	for read in _coins.size():
		var coin: Coin = _coins[read]
		if not is_instance_valid(coin):
			continue
		if coin.position.y > cutoff_y:
			_recycle_coin(coin)
			continue
		_coins[write] = coin
		write += 1
	_coins.resize(write)


func _maybe_recenter() -> void:
	if player == null:
		return
	if absf(player.global_position.y) < RECENTER_LIMIT:
		return
	# Pull rendered Y back toward the origin so the compatibility renderer keeps the strip.
	_shift_world(Vector2(0.0, -player.global_position.y))


func _shift_world(delta: Vector2) -> void:
	_visual_shift_y += delta.y
	for i in _center.size():
		_center[i] += delta
	for coin: Coin in _coins:
		if is_instance_valid(coin):
			coin.position += delta
	_shift_building_cache(delta)
	_shift_drawn_strip(delta)
	EventBus.world_shifted.emit(delta)


func _nearest_index(local_pos: Vector2) -> int:
	if _center.size() < 2:
		return 0
	var from_i := maxi(_nearest_hint - NEAREST_WINDOW, 0)
	var to_i := mini(_nearest_hint + NEAREST_WINDOW, _center.size() - 1)
	var best_i := _search_nearest_index(local_pos, from_i, to_i)
	# A window miss means the car jumped, so fall back to a full scan.
	if best_i <= from_i or best_i >= to_i:
		best_i = _search_nearest_index(local_pos, 0, _center.size() - 1)
	_nearest_hint = best_i
	return best_i


func _search_nearest_index(local_pos: Vector2, from_i: int, to_i: int) -> int:
	var best_i := from_i
	var best_d := INF
	var last := mini(to_i, _center.size() - 2)
	for i in range(from_i, last + 1):
		var a: Vector2 = _center[i]
		var b: Vector2 = _center[i + 1]
		var ab: Vector2 = b - a
		var length_sq: float = ab.length_squared()
		var t: float = 0.0
		if length_sq > 0.0001:
			t = clampf((local_pos - a).dot(ab) / length_sq, 0.0, 1.0)
		var projected: Vector2 = a + ab * t
		var d: float = local_pos.distance_squared_to(projected)
		if d >= best_d:
			continue
		best_d = d
		best_i = i if t < 0.5 else mini(i + 1, _center.size() - 1)
	return best_i


func _pose_at(local_pos: Vector2) -> RecoveryPose:
	var pose := RecoveryPose.new()
	pose.point = _center[0] if not _center.is_empty() else local_pos
	pose.tangent = Vector2.UP
	if _center.size() < 2:
		return pose
	var best_d: float = INF
	for i in range(_center.size() - 1):
		var a: Vector2 = _center[i]
		var b: Vector2 = _center[i + 1]
		var ab: Vector2 = b - a
		var length_sq: float = ab.length_squared()
		var t: float = 0.0
		if length_sq > 0.0001:
			t = clampf((local_pos - a).dot(ab) / length_sq, 0.0, 1.0)
		var projected: Vector2 = a + ab * t
		var d: float = local_pos.distance_squared_to(projected)
		if d >= best_d:
			continue
		best_d = d
		pose.point = projected
		pose.tangent = ab.normalized() if length_sq > 0.0001 else Vector2.UP
	return pose


func _append_point(distance: float) -> void:
	var point := Vector2(_center_x(distance), -distance + _visual_shift_y)
	_center.append(point)
	_path_distance.append(distance)
	_half_widths.append(_road_width() * 0.5)
	_note_pylons(distance)
	_maybe_spawn_coin(distance, point)
	_maybe_spawn_barrier(distance, point)
	_maybe_spawn_pad(distance, point)
	_maybe_spawn_zone(distance)


func _center_x(distance: float) -> float:
	if distance <= config.straight_runway:
		return 0.0
	var along: float = distance - config.straight_runway
	var blend: float = clampf(along / config.curve_ease_distance, 0.0, 1.0)
	var envelope: float = blend * blend * (3.0 - 2.0 * blend)
	var amplitude: float = (
		config.curve_amplitude
		* TrackSelect.curve_amp_mult()
		* config.curve_amplitude_scale_for(distance)
	)
	var frequency: float = (
		config.curve_frequency
		* TrackSelect.curve_freq_mult()
		* config.curve_frequency_scale_for(distance)
	)
	var primary: float = sin(along * frequency) * amplitude
	var secondary: float = sin(along * frequency * 0.45 + 1.1) * amplitude * 0.28
	return (primary + secondary) * envelope


func _maybe_spawn_coin(distance: float, point: Vector2) -> void:
	if distance < _next_coin_distance:
		return
	var curve: float = _curvature(distance)
	if absf(curve) < config.coin_curve_threshold:
		return
	var ahead: float = _center_x(distance + config.segment_length)
	var behind: float = _center_x(distance - config.segment_length)
	var tangent := Vector2(ahead - behind, -config.segment_length * 2.0)
	if tangent.length_squared() < 0.0001:
		return
	tangent = tangent.normalized()
	# +normal is screen-right when heading up. Outside of the bend is opposite the turn.
	var normal := Vector2(-tangent.y, tangent.x)
	var outside: float = -signf(curve)
	var coin_pos := point + normal * outside * _road_width() * 0.31
	if not _is_clear(coin_pos):
		return
	var coin := _take_coin(coin_pos)
	_coins.append(coin)
	_next_coin_distance = distance + config.coin_spacing


func _curvature(distance: float) -> float:
	var step: float = config.segment_length
	return _center_x(distance + step) - 2.0 * _center_x(distance) + _center_x(distance - step)


func _rebuild_meshes() -> void:
	if _center.size() < 2:
		return
	_fill_side_half_widths()
	_blur_left = _blur_half_widths(_left_halves)
	_blur_right = _blur_half_widths(_right_halves)
	_rail_left.resize(_center.size())
	_rail_right.resize(_center.size())
	for i in _center.size():
		var tangent: Vector2 = _smoothed_tangent(i)
		var normal: Vector2 = Vector2(-tangent.y, tangent.x)
		_rail_left[i] = _center[i] + normal * _blur_left[i]
		_rail_right[i] = _center[i] - normal * _blur_right[i]
	_rail_left = _smooth_points(_rail_left)
	_rail_right = _smooth_points(_rail_right)
	# Chamfer acute joins so inner S-curve rails cannot collapse into a spike.
	_rail_left = _bevel_acute_joins(_rail_left)
	_rail_right = _bevel_acute_joins(_rail_right)
	_rail_left = _round_rail(_rail_left)
	_rail_right = _round_rail(_rail_right)
	_rail_left = _smooth_points(_rail_left)
	_rail_right = _smooth_points(_rail_right)
	for i in _center.size():
		var left_hint := _scaled_index(i, _center.size(), _rail_left.size())
		var right_hint := _scaled_index(i, _center.size(), _rail_right.size())
		_half_widths[i] = minf(
			_distance_to_polyline_window(_center[i], _rail_left, left_hint, 8),
			_distance_to_polyline_window(_center[i], _rail_right, right_hint, 8)
		)
	_border_left.points = _rail_left
	_border_right.points = _rail_right
	_asphalt_poly.resize(_rail_left.size() + _rail_right.size())
	for i in _rail_left.size():
		_asphalt_poly[i] = _rail_left[i]
	for i in _rail_right.size():
		_asphalt_poly[_rail_left.size() + i] = _rail_right[_rail_right.size() - 1 - i]
	_asphalt.polygon = _asphalt_poly
	_dashes.set_centerline(_center, _current_dash)
	_paint_road_glow(_rail_left, _rail_right)
	_update_best_marker()
	_refresh_decor()


func _smoothed_tangent(index: int) -> Vector2:
	var sum := Vector2.ZERO
	var from_i: int = maxi(index - 2, 0)
	var to_i: int = mini(index + 2, _center.size() - 1)
	for i in range(from_i, to_i):
		var step: Vector2 = _center[i + 1] - _center[i]
		if step.length_squared() > 0.0001:
			sum += step.normalized()
	if sum.length_squared() < 0.0001:
		return Vector2(0.0, -1.0)
	return sum.normalized()


func _fill_side_half_widths() -> void:
	_left_halves.resize(_center.size())
	_right_halves.resize(_center.size())
	var nominal := _road_width() * 0.5
	for i in _center.size():
		_left_halves[i] = nominal
		_right_halves[i] = nominal
		if i <= 0 or i >= _center.size() - 1:
			continue
		var incoming: Vector2 = _center[i] - _center[i - 1]
		var outgoing: Vector2 = _center[i + 1] - _center[i]
		if incoming.length_squared() < 0.0001 or outgoing.length_squared() < 0.0001:
			continue
		var signed_turn: float = incoming.normalized().angle_to(outgoing.normalized())
		var turn: float = absf(signed_turn)
		if turn < 0.0001:
			continue
		# Keep only the inner offset inside the turn radius so borders cannot cross.
		var radius: float = incoming.length() / turn
		var inner_half: float = maxf(MIN_ROAD_HALF, minf(nominal, radius * INNER_RADIUS_SCALE))
		# +normal is the right-hand rail in Godot's Y-down space, so a clockwise turn pinches lefts.
		if signed_turn > 0.0:
			_left_halves[i] = inner_half
		else:
			_right_halves[i] = inner_half


func _blur_half_widths(widths: PackedFloat32Array) -> PackedFloat32Array:
	var blurred := PackedFloat32Array()
	blurred.resize(widths.size())
	if widths.size() < 3:
		for i in widths.size():
			blurred[i] = widths[i]
		return blurred
	for i in widths.size():
		var sum := 0.0
		var weight := 0.0
		var from_i := maxi(i - 2, 0)
		var to_i := mini(i + 2, widths.size() - 1)
		for j in range(from_i, to_i + 1):
			var sample_weight := 2.0 if j == i else 1.0
			sum += widths[j] * sample_weight
			weight += sample_weight
		blurred[i] = sum / weight
	return blurred


func _bevel_acute_joins(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var beveled := PackedVector2Array()
	beveled.append(points[0])
	for i in range(1, points.size() - 1):
		var incoming := points[i] - points[i - 1]
		var outgoing := points[i + 1] - points[i]
		if incoming.length_squared() < 0.0001 or outgoing.length_squared() < 0.0001:
			beveled.append(points[i])
			continue
		var turn := absf(incoming.normalized().angle_to(outgoing.normalized()))
		if turn < ACUTE_TURN:
			beveled.append(points[i])
			continue
		var cut := minf(incoming.length(), outgoing.length()) * BEVEL_CUT_RATIO
		cut = minf(cut, BEVEL_CUT_MAX)
		if cut < 1.0:
			beveled.append(points[i])
			continue
		beveled.append(points[i] - incoming.normalized() * cut)
		beveled.append(points[i] + outgoing.normalized() * cut)
	beveled.append(points[points.size() - 1])
	return beveled


func _distance_to_polyline(point: Vector2, line: PackedVector2Array) -> float:
	if line.is_empty():
		return INF
	if line.size() == 1:
		return point.distance_to(line[0])
	var best := INF
	for i in range(line.size() - 1):
		best = minf(best, _distance_to_segment(point, line[i], line[i + 1]))
	return best


func _distance_to_polyline_window(point: Vector2, line: PackedVector2Array, hint: int, window: int) -> float:
	if line.size() < 2:
		return _distance_to_polyline(point, line)
	var from_i := maxi(hint - window, 0)
	var to_i := mini(hint + window, line.size() - 1)
	var best := INF
	for i in range(from_i, to_i):
		best = minf(best, _distance_to_segment(point, line[i], line[i + 1]))
	return best


func _scaled_index(source_index: int, source_count: int, target_count: int) -> int:
	if source_count <= 1 or target_count <= 1:
		return 0
	var weight := float(source_index) / float(source_count - 1)
	return clampi(int(round(weight * float(target_count - 1))), 0, target_count - 1)


func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var span := finish - start
	var length_sq := span.length_squared()
	if length_sq < 0.0001:
		return point.distance_to(start)
	var weight := clampf((point - start).dot(span) / length_sq, 0.0, 1.0)
	return point.distance_to(start + span * weight)


func _round_rail(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var rounded := PackedVector2Array()
	rounded.append(points[0])
	for i in range(points.size() - 1):
		var start: Vector2 = points[i]
		var finish: Vector2 = points[i + 1]
		rounded.append(start.lerp(finish, 0.25))
		rounded.append(start.lerp(finish, 0.75))
	rounded.append(points[points.size() - 1])
	return rounded


func _smooth_points(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var smoothed := points.duplicate()
	const blend := 0.4
	for i in range(1, points.size() - 1):
		var average: Vector2 = (points[i - 1] + points[i] + points[i + 1]) / 3.0
		smoothed[i] = points[i].lerp(average, blend)
	return smoothed


func _check_road(delta: float) -> RoadHit:
	if _center.size() < 2 or player == null:
		_road_hit.point = Vector2.ZERO
		_road_hit.half_width = _road_width() * 0.5
		_road_hit.distance = 0.0
		return _road_hit
	var local_pos := to_local(player.global_position)
	_nearest_hit(local_pos)
	if _has_crashed:
		return _road_hit
	var lateral: float = local_pos.distance_to(_road_hit.point)
	if lateral > _road_hit.half_width:
		if player.is_invulnerable():
			_emit_guardrail_brush(_road_hit, local_pos)
			return _road_hit
		if player.is_boosting() and lateral <= _road_hit.half_width + EDGE_FORGIVE:
			_emit_guardrail_brush(_road_hit, local_pos)
			return _road_hit
		_trigger_crash()
		return _road_hit
	var edge_gap := _road_hit.half_width - lateral
	_update_graze(delta, edge_gap)
	if edge_gap < _brush_limit():
		_emit_guardrail_brush(_road_hit, local_pos)
	return _road_hit


func _brush_limit() -> float:
	if brush_band > 0.0:
		return brush_band
	if config == null:
		return 40.0
	return config.graze_band


func _emit_guardrail_brush(hit: RoadHit, local_pos: Vector2) -> void:
	if _has_crashed or player == null:
		return
	var outward := local_pos - hit.point
	if outward.length_squared() < 0.0001:
		outward = hit.normal
	EventBus.guardrail_brushed.emit(player.global_position, outward.normalized())


func _trigger_crash() -> void:
	if _has_crashed or player == null:
		return
	_has_crashed = true
	var distance := player.get_distance()
	var previous_best := SaveManager.best_distance
	if TrackSelect.has_selection():
		previous_best = SaveManager.track_best(TrackSelect.selected_id)
	var is_record := distance > previous_best
	EventBus.run_recorded.emit(distance, is_record)
	SaveManager.record_distance(distance)
	if TrackSelect.has_selection():
		SaveManager.record_track_distance(TrackSelect.selected_id, distance)
	EventBus.crashed.emit()


func _update_graze(delta: float, edge_gap: float) -> void:
	if edge_gap < config.graze_band:
		_clear_time = 0.0
		_graze_time += delta
		if _multiplier > 1:
			_emit_decay(1.0)
		if _graze_time < config.graze_enter_time or _multiplier >= MAX_MULTIPLIER:
			return
		_graze_time = 0.0
		_multiplier += 1
		var amount: int = 10 * _multiplier
		EventBus.multiplier_changed.emit(_multiplier)
		EventBus.near_miss.emit(player.global_position, amount, _multiplier)
		_emit_decay(1.0)
		return
	_graze_time = 0.0
	_clear_time += delta
	if _multiplier > 1 and _clear_time < config.graze_reset_time:
		var ratio := 1.0 - _clear_time / config.graze_reset_time
		_emit_decay(clampf(ratio, 0.0, 1.0))
	if _clear_time < config.graze_reset_time or _multiplier == 1:
		return
	_multiplier = 1
	_clear_time = 0.0
	EventBus.multiplier_changed.emit(_multiplier)
	_emit_decay(0.0, true)


func _emit_decay(ratio: float, force: bool = false) -> void:
	# A full bar while still grazing is idle; only changing ratios (and the reset) signal.
	if not force and is_equal_approx(_decay_ratio, ratio):
		return
	_decay_ratio = ratio
	EventBus.multiplier_decay.emit(ratio)


func _nearest_hit(pos: Vector2) -> RoadHit:
	_road_hit.point = _center[0]
	_road_hit.half_width = _half_widths[0] if not _half_widths.is_empty() else _road_width() * 0.5
	if not _path_distance.is_empty():
		_road_hit.distance = _path_distance[0]
	var from_i := maxi(_nearest_hint - NEAREST_WINDOW, 0)
	var to_i := mini(_nearest_hint + NEAREST_WINDOW, _center.size() - 2)
	var best_d := _scan_nearest_hit(pos, from_i, to_i)
	if best_d > 6400.0:
		_scan_nearest_hit(pos, 0, _center.size() - 2)
	return _road_hit


func _scan_nearest_hit(pos: Vector2, from_i: int, to_i: int) -> float:
	var best_d: float = INF
	var last := mini(to_i, _center.size() - 2)
	for i in range(maxi(from_i, 0), last + 1):
		var a: Vector2 = _center[i]
		var b: Vector2 = _center[i + 1]
		var ab: Vector2 = b - a
		var length_sq: float = ab.length_squared()
		var t: float = 0.0
		if length_sq > 0.0001:
			t = clampf((pos - a).dot(ab) / length_sq, 0.0, 1.0)
		var projected: Vector2 = a + ab * t
		var d: float = pos.distance_squared_to(projected)
		if d >= best_d:
			continue
		best_d = d
		_nearest_hint = i if t < 0.5 else mini(i + 1, _center.size() - 1)
		_road_hit.point = projected
		var width_a: float = _half_widths[i]
		var width_b: float = _half_widths[i + 1]
		_road_hit.half_width = lerpf(width_a, width_b, t)
		_road_hit.distance = lerpf(_path_distance[i], _path_distance[i + 1], t)
		if length_sq > 0.0001:
			_road_hit.tangent = ab.normalized()
		else:
			_road_hit.tangent = Vector2.UP
		_road_hit.normal = Vector2(-_road_hit.tangent.y, _road_hit.tangent.x)
	return best_d


func _on_crashed() -> void:
	_has_crashed = true
	_set_zone_hud_active(false)


func push_biome() -> void:
	_biome_ready = false
	var distance := 0.0
	if player != null:
		distance = player.get_distance()
	_apply_biome(distance)


func _on_run_started() -> void:
	# Retry already rebuilt the strip in DriftRun.reset_run().
	if _skip_run_started_reset:
		_skip_run_started_reset = false
		return
	# First race starts from the lobby strip, so rebuild with the selected track geometry.
	reset_run()
	_skip_run_started_reset = false


func _build_palette() -> void:
	_palette_border = [
		config.border_color,
		Color(0.95, 0.28, 0.72, 1.0),
		Color(0.62, 0.95, 0.22, 1.0),
		Color(1.0, 0.78, 0.28, 1.0),
	]
	_palette_dash = [
		config.dash_color,
		Color(1.0, 0.82, 0.35, 0.95),
		Color(0.78, 1.0, 0.4, 0.95),
		Color(0.95, 0.28, 0.2, 0.95),
	]
	_palette_ground = [
		config.grass_color,
		Color(0.1, 0.04, 0.11, 1.0),
		Color(0.04, 0.09, 0.05, 1.0),
		Color(0.11, 0.045, 0.03, 1.0),
	]


func _apply_biome(distance: float) -> void:
	if _palette_border.size() < 4:
		return
	var index := 0
	var next := 0
	var blend := 0.0
	if TrackSelect.has_selection():
		index = clampi(TrackSelect.palette_index(), 0, 3)
		next = index
	else:
		var t_raw := distance / BIOME_SPAN
		index = clampi(int(floor(t_raw)), 0, 3)
		next = mini(index + 1, 3)
		if index < 3:
			var local := t_raw - float(index)
			blend = local * local * (3.0 - 2.0 * local)
	var border := _palette_border[index].lerp(_palette_border[next], blend)
	var dash := _palette_dash[index].lerp(_palette_dash[next], blend)
	var ground := _palette_ground[index].lerp(_palette_ground[next], blend)
	var border_q := _quantize_color(border)
	var dash_q := _quantize_color(dash)
	if (
			_biome_ready
			and not _color_moved(_biome_border_q, border_q)
			and not _color_moved(_biome_dash_q, dash_q)
	):
		return
	_biome_ready = true
	_biome_border_q = border_q
	_biome_dash_q = dash_q
	_current_border = border
	_current_dash = dash
	_current_ground = ground
	_border_left.default_color = border
	_border_right.default_color = border
	_dashes.set_color(dash)
	if _decor != null:
		_decor.accent = border
		_decor.ground = ground
		_decor.queue_redraw()
	_tint_road_glow()
	var grid := Color(border.r, border.g, border.b, 0.16)
	EventBus.biome_changed.emit(border, dash, ground, grid)


func _color_moved(current: Color, next: Color) -> bool:
	var delta := absf(current.r - next.r) + absf(current.g - next.g) + absf(current.b - next.b)
	return delta > BIOME_COLOR_STEP


func _quantize_color(color: Color) -> Color:
	return Color(
		snappedf(color.r, BIOME_COLOR_STEP),
		snappedf(color.g, BIOME_COLOR_STEP),
		snappedf(color.b, BIOME_COLOR_STEP),
		color.a
	)


func _note_pylons(distance: float) -> void:
	while _next_pylon_distance <= distance:
		_push_pylon_distance(_next_pylon_distance)
		_next_pylon_distance += PYLON_SPACING


func _push_pylon_distance(distance: float) -> void:
	if _pylon_count < PYLON_CAPACITY:
		_pylon_distance.append(distance)
		_pylon_count += 1
		return
	_pylon_distance[_pylon_cursor] = distance
	_pylon_cursor = (_pylon_cursor + 1) % PYLON_CAPACITY


func _maybe_spawn_barrier(distance: float, point: Vector2) -> void:
	if distance <= HAZARD_START or distance < _next_barrier_distance:
		return
	if not _is_straight(distance):
		return
	var frame := _travel_frame(distance, point)
	var side := 1.0 if randf() < 0.5 else -1.0
	var at := frame.point + frame.normal * side * _road_width() * LANE_OFFSET_RATIO
	if not _is_clear(at):
		return
	var barrier := Barrier.new()
	barrier.distance = distance
	barrier.side = side
	barrier.point = at
	barrier.tangent = frame.tangent
	barrier.normal = frame.normal
	_barriers.append(barrier)
	_next_barrier_distance = distance + randf_range(BARRIER_GAP_MIN, BARRIER_GAP_MAX)


func _is_straight(distance: float) -> bool:
	# Neighbor samples keep a barrier off the first flat point of a bend.
	var step := config.segment_length
	if absf(_curvature(distance)) >= STRAIGHT_CURVE:
		return false
	if absf(_curvature(distance - step)) >= STRAIGHT_CURVE:
		return false
	if absf(_curvature(distance + step)) >= STRAIGHT_CURVE:
		return false
	return true


func _maybe_spawn_pad(distance: float, point: Vector2) -> void:
	if distance < _next_pad_distance:
		return
	var frame := _travel_frame(distance, point)
	if not _is_clear(frame.point):
		return
	var pad := BoostPad.new()
	pad.distance = distance
	pad.point = frame.point
	pad.tangent = frame.tangent
	_pads.append(pad)
	_next_pad_distance = distance + randf_range(PAD_GAP_MIN, PAD_GAP_MAX)


func _check_sectors(path_distance: float) -> void:
	if _has_crashed or player == null:
		return
	while path_distance >= float(_next_sector_index) * SECTOR_SPAN:
		var sector_index := _next_sector_index
		_next_sector_index += 1
		var amount := SECTOR_BONUS * sector_index
		EventBus.sector_cleared.emit(player.global_position, sector_index, amount)


func _maybe_spawn_zone(distance: float) -> void:
	if distance < _next_zone_distance:
		return
	var curve := _curvature(distance)
	if absf(curve) <= ZONE_CURVE:
		return
	var zone := DriftZone.new()
	zone.start_distance = distance - ZONE_HALF_LENGTH
	zone.end_distance = distance + ZONE_HALF_LENGTH
	zone.apex_distance = distance
	zone.inner_sign = signf(curve)
	if is_zero_approx(zone.inner_sign):
		zone.inner_sign = 1.0
	_zones.append(zone)
	_next_zone_distance = distance + ZONE_GAP


func _is_clear(point: Vector2) -> bool:
	for coin: Coin in _coins:
		if not is_instance_valid(coin):
			continue
		if coin.position.distance_squared_to(point) < CLEARANCE_SQ:
			return false
	for barrier: Barrier in _barriers:
		if barrier.point.distance_squared_to(point) < CLEARANCE_SQ:
			return false
	for pad: BoostPad in _pads:
		if pad.point.distance_squared_to(point) < CLEARANCE_SQ:
			return false
	return true


func _travel_frame(distance: float, point: Vector2) -> PathPose:
	var pose := PathPose.new()
	var step := config.segment_length
	var ahead := _center_x(distance + step)
	var behind := _center_x(distance - step)
	var tangent := Vector2(ahead - behind, -step * 2.0)
	if tangent.length_squared() < 0.0001:
		tangent = Vector2.UP
	else:
		tangent = tangent.normalized()
	pose.point = point
	pose.tangent = tangent
	pose.normal = Vector2(-tangent.y, tangent.x)
	pose.half = _road_width() * 0.5
	pose.valid = true
	pose.distance = distance
	return pose


func _sample_distance(distance: float) -> PathPose:
	var pose := PathPose.new()
	pose.tangent = Vector2.UP
	pose.normal = Vector2.RIGHT
	if _path_distance.size() < 2:
		return pose
	if distance < _path_distance[0] or distance > _path_distance[_path_distance.size() - 1]:
		return pose
	var index := _distance_index(distance)
	var previous := index - 1
	var span := _path_distance[index] - _path_distance[previous]
	var weight := 0.0
	if span > 0.001:
		weight = clampf((distance - _path_distance[previous]) / span, 0.0, 1.0)
	pose.point = _center[previous].lerp(_center[index], weight)
	var tangent := _center[index] - _center[previous]
	if tangent.length_squared() < 0.0001:
		tangent = Vector2.UP
	else:
		tangent = tangent.normalized()
	pose.tangent = tangent
	pose.normal = Vector2(-tangent.y, tangent.x)
	pose.half = lerpf(_half_widths[previous], _half_widths[index], weight)
	pose.valid = true
	pose.distance = distance
	return pose


func _distance_index(distance: float) -> int:
	var lo := 1
	var hi := _path_distance.size() - 1
	while lo < hi:
		var mid := lo + ((hi - lo) >> 1)
		if _path_distance[mid] < distance:
			lo = mid + 1
		else:
			hi = mid
	return lo


func _cull_props() -> void:
	if _path_distance.is_empty():
		return
	var cutoff := _path_distance[0]
	var write := 0
	for read in _barriers.size():
		var barrier: Barrier = _barriers[read]
		if barrier.distance < cutoff:
			continue
		_barriers[write] = barrier
		write += 1
	_barriers.resize(write)
	write = 0
	for read in _pads.size():
		var pad: BoostPad = _pads[read]
		if pad.distance < cutoff:
			continue
		_pads[write] = pad
		write += 1
	_pads.resize(write)
	write = 0
	for read in _zones.size():
		var zone: DriftZone = _zones[read]
		if zone.end_distance < cutoff:
			if not zone.resolved:
				_resolve_drift_zone(zone)
			continue
		_zones[write] = zone
		write += 1
	_zones.resize(write)


func _refresh_decor() -> void:
	if _decor == null or _path_distance.size() < 2:
		return
	var min_d := _path_distance[0]
	var max_d := _path_distance[_path_distance.size() - 1]
	_decor.reset_frame(_current_border, _current_ground)
	_add_buildings()
	var kept_left := Vector2.ZERO
	var kept_right := Vector2.ZERO
	var has_left := false
	var has_right := false
	for i in _pylon_distance.size():
		var pylon_d: float = _pylon_distance[i]
		if pylon_d < min_d or pylon_d > max_d:
			continue
		var pose := _sample_distance(pylon_d)
		if not pose.valid:
			continue
		var left_base := _roadside_point(pose, 1.0, PYLON_OUTSET)
		var right_base := _roadside_point(pose, -1.0, PYLON_OUTSET)
		if not has_left or left_base.distance_to(kept_left) >= 70.0:
			_decor.add_pylon(left_base, pose.normal)
			kept_left = left_base
			has_left = true
		if not has_right or right_base.distance_to(kept_right) >= 70.0:
			_decor.add_pylon(right_base, -pose.normal)
			kept_right = right_base
			has_right = true
	for barrier: Barrier in _barriers:
		var pose := _sample_distance(barrier.distance)
		if pose.valid:
			var offset := _road_width() * LANE_OFFSET_RATIO
			barrier.point = pose.point + pose.normal * barrier.side * offset
			barrier.tangent = pose.tangent
			barrier.normal = pose.normal
		if barrier.distance < min_d or barrier.distance > max_d:
			continue
		_decor.add_barrier(barrier.point, barrier.tangent, barrier.normal)
	for zone: DriftZone in _zones:
		_refresh_zone_strip(zone, min_d, max_d)
	_collect_pads()
	_collect_apexes(min_d, max_d)
	_collect_sectors(min_d, max_d)
	_decor.commit_zones()
	_decor.queue_redraw()


func _collect_apexes(min_d: float, max_d: float) -> void:
	if _decor == null or config == null:
		return
	var points := PackedVector2Array()
	var tangents := PackedVector2Array()
	var sides := PackedFloat32Array()
	var fades := PackedFloat32Array()
	var step := maxf(config.segment_length, 1.0)
	var scan := maxf(min_d, config.straight_runway + apex_lead_distance)
	var last_apex := -INF
	while scan <= max_d:
		var curve := _curvature(scan)
		if absf(curve) < apex_curve_threshold:
			scan += step
			continue
		var prev := absf(_curvature(scan - step))
		var next := absf(_curvature(scan + step))
		if absf(curve) < prev or absf(curve) < next:
			scan += step
			continue
		if scan - last_apex < ZONE_GAP * 0.5:
			scan += step
			continue
		last_apex = scan
		var lead_start := scan - apex_lead_distance
		if lead_start < config.straight_runway:
			scan += step
			continue
		var count := maxi(apex_chevron_count, 1)
		for i in count:
			var along := lead_start + (apex_lead_distance * float(i) / float(count))
			if along < min_d or along > max_d:
				continue
			var pose := _sample_distance(along)
			if not pose.valid:
				continue
			points.append(pose.point)
			tangents.append(pose.tangent)
			sides.append(signf(curve))
			var travel := 0.0 if count <= 1 else float(i) / float(count - 1)
			# Entry chevrons stay stronger so the later marks do not compete with barriers.
			fades.append(lerpf(1.0, 0.38, travel))
		scan += step
	_decor.set_apexes(points, tangents, sides, apex_alpha, fades)


func _road_width() -> float:
	if TrackSelect.has_selection():
		return TrackSelect.road_width()
	if config != null:
		return config.road_width
	return 250.0


func _collect_sectors(min_d: float, max_d: float) -> void:
	if _decor == null:
		return
	var sector_index := maxi(int(ceil(min_d / SECTOR_SPAN)), 1)
	var guard := 0
	while guard < 32:
		var distance := float(sector_index) * SECTOR_SPAN
		if distance > max_d:
			return
		if distance >= min_d:
			var pose := _sample_distance(distance)
			if pose.valid:
				var left := pose.point + pose.normal * pose.half
				var right := pose.point - pose.normal * pose.half
				_decor.add_sector(left, right, pose.point, pose.tangent, sector_index)
		sector_index += 1
		guard += 1


func _collect_pads() -> void:
	if _decor == null or _path_distance.size() < 2:
		return
	var min_d := _path_distance[0]
	var max_d := _path_distance[_path_distance.size() - 1]
	var points := PackedVector2Array()
	var tangents := PackedVector2Array()
	for pad: BoostPad in _pads:
		if pad.used:
			continue
		var pose := _sample_distance(pad.distance)
		if pose.valid:
			pad.point = pose.point
			pad.tangent = pose.tangent
		if pad.distance < min_d or pad.distance > max_d:
			continue
		points.append(pad.point)
		tangents.append(pad.tangent)
	_decor.set_pads(points, tangents)


func _add_buildings() -> void:
	if _path_distance.size() < 2:
		return
	var start := _path_distance[0]
	var finish := _path_distance[_path_distance.size() - 1]
	_cull_buildings(start)
	_extend_building_row(_sky_row, start, finish, 220.0, 130.0, 104.0, 34.0, true)
	_extend_building_row(_mid_row, start, finish, 210.0, 56.0, 40.0, 20.0, false)
	for building: RoadsideBuilding in _buildings:
		_decor.add_stamp(building.stamp)


func _cull_buildings(min_d: float) -> void:
	var write := 0
	for read in _buildings.size():
		var building: RoadsideBuilding = _buildings[read]
		if building.distance < min_d:
			continue
		_buildings[write] = building
		write += 1
	_buildings.resize(write)
	_restore_building_row_tail(_sky_row, true)
	_restore_building_row_tail(_mid_row, false)


func _restore_building_row_tail(row: BuildingRowState, skyline: bool) -> void:
	row.has_last = [false, false]
	row.last_base = [Vector2.ZERO, Vector2.ZERO]
	row.last_quad = [PackedVector2Array(), PackedVector2Array()]
	for building: RoadsideBuilding in _buildings:
		if building.skyline != skyline:
			continue
		var side_index := 0 if building.side < 0.0 else 1
		row.last_base[side_index] = building.base
		row.last_quad[side_index] = building.quad
		row.has_last[side_index] = true


func _extend_building_row(
	row: BuildingRowState,
	start: float,
	finish: float,
	step: float,
	outset: float,
	height: float,
	half_along: float,
	skyline: bool
) -> void:
	if row.next_distance < start:
		row.next_distance = ceilf(start / step) * step
	var sides: Array[float] = [-1.0, 1.0]
	while row.next_distance <= finish:
		var distance := row.next_distance
		var pose := _sample_distance(distance)
		if pose.valid:
			var ahead := _sample_distance(minf(distance + step, finish))
			var along_len := half_along
			if ahead.valid:
				var turn := absf(pose.tangent.angle_to(ahead.tangent))
				if turn > 0.4:
					along_len *= clampf(0.4 / turn, 0.4, 1.0)
			var scale := 0.82 + 0.18 * absf(sin(distance * 0.013))
			for side_index in sides.size():
				var side := sides[side_index]
				var gap := maxf(outset, ROADSIDE_CLEARANCE)
				var base := _roadside_point(pose, side, gap)
				# Gap is measured from the last kept quad, so a skip does not reset the spacing.
				var min_gap := 96.0 if skyline else 150.0
				if row.has_last[side_index] and base.distance_to(row.last_base[side_index]) < min_gap:
					continue
				var along := pose.tangent * along_len
				var tip := base + pose.normal * side * height * scale
				var cap := along * 0.72
				var quad := PackedVector2Array([base - along, base + along, tip + cap, tip - cap])
				if _quad_rejected(quad, row.last_quad[side_index], row.has_last[side_index]):
					continue
				if _quad_near_rail(quad, ROADSIDE_CLEARANCE, pose.distance):
					continue
				var building := RoadsideBuilding.new()
				building.distance = distance
				building.side = side
				building.skyline = skyline
				building.base = base
				building.quad = quad
				building.stamp = _decor.make_stamp(quad, skyline)
				_buildings.append(building)
				row.last_base[side_index] = base
				row.last_quad[side_index] = quad
				row.has_last[side_index] = true
		row.next_distance += step


func _shift_building_cache(delta: Vector2) -> void:
	for building: RoadsideBuilding in _buildings:
		building.base += delta
		building.quad = _shift_points(building.quad, delta)
		_shift_stamp(building.stamp, delta)
	_shift_building_row(_sky_row, delta)
	_shift_building_row(_mid_row, delta)


func _shift_building_row(row: BuildingRowState, delta: Vector2) -> void:
	for side_index in row.last_base.size():
		if not row.has_last[side_index]:
			continue
		row.last_base[side_index] += delta
		row.last_quad[side_index] = _shift_points(row.last_quad[side_index], delta)


func _shift_points(points: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
	for i in points.size():
		points[i] = points[i] + delta
	return points


func _shift_stamp(stamp: BuildingStamp, delta: Vector2) -> void:
	if stamp == null:
		return
	stamp.face = _shift_points(stamp.face, delta)
	stamp.lit = _shift_points(stamp.lit, delta)
	stamp.roof = _shift_points(stamp.roof, delta)
	for i in stamp.windows.size():
		stamp.windows[i] = _shift_points(stamp.windows[i], delta)


func _shift_drawn_strip(delta: Vector2) -> void:
	_rail_left = _shift_points(_rail_left, delta)
	_rail_right = _shift_points(_rail_right, delta)
	_asphalt_poly = _shift_points(_asphalt_poly, delta)
	_glow_left = _shift_points(_glow_left, delta)
	_glow_right = _shift_points(_glow_right, delta)
	_asphalt.polygon = _asphalt_poly
	_border_left.points = _rail_left
	_border_right.points = _rail_right
	if _shoulder_left != null:
		_shoulder_left.points = _glow_left
		_shoulder_right.points = _glow_right
		_shoulder_glow_left.points = _glow_left
		_shoulder_glow_right.points = _glow_right
		_edge_hot_left.points = _rail_left
		_edge_hot_right.points = _rail_right
	if _dashes != null:
		_dashes.shift_by(delta)
	if _decor != null:
		_decor.shift_by(delta)
	_update_best_marker()


func _warm_coin_pool() -> void:
	for _i in COIN_POOL_SIZE:
		_coin_pool.append(_make_pooled_coin())
	for _j in BURST_POOL_SIZE:
		_burst_pool.append(_make_pickup_burst())


func _make_pooled_coin() -> Coin:
	var coin := CoinScene.instantiate() as Coin
	coin.recycled.connect(_on_coin_recycled)
	coin.sleep_for_pool()
	return coin


func _take_coin(at: Vector2) -> Coin:
	var coin: Coin
	if _coin_pool.is_empty():
		coin = _make_pooled_coin()
	else:
		coin = _coin_pool.pop_back()
	if coin.get_parent() != self:
		if coin.get_parent() != null:
			coin.get_parent().remove_child(coin)
		add_child(coin)
	coin.prepare_for_spawn(at)
	return coin


func _on_coin_recycled(coin: Coin) -> void:
	var write := 0
	for read in _coins.size():
		if _coins[read] == coin:
			continue
		_coins[write] = _coins[read]
		write += 1
	_coins.resize(write)
	_recycle_coin(coin)


func _recycle_coin(coin: Coin) -> void:
	if coin == null or not is_instance_valid(coin):
		return
	coin.sleep_for_pool()
	if coin.get_parent() == self:
		# CollisionObject nodes cannot leave the tree during a physics callback.
		call_deferred("_detach_pooled_coin", coin)
		return
	_store_pooled_coin(coin)


func _detach_pooled_coin(coin: Coin) -> void:
	if coin == null or not is_instance_valid(coin):
		return
	if coin.get_parent() == self:
		remove_child(coin)
	_store_pooled_coin(coin)


func _store_pooled_coin(coin: Coin) -> void:
	if coin == null or not is_instance_valid(coin):
		return
	if not _coin_pool.has(coin):
		_coin_pool.append(coin)


func play_pickup_burst(at: Vector2) -> void:
	var burst: CPUParticles2D
	if _burst_pool.is_empty():
		burst = _make_pickup_burst()
	else:
		burst = _burst_pool.pop_back()
	if burst.get_parent() != self:
		if burst.get_parent() != null:
			burst.get_parent().remove_child(burst)
		add_child(burst)
	burst.global_position = at
	burst.restart()
	burst.emitting = true


func recycle_pickup_burst(burst: CPUParticles2D) -> void:
	if burst == null or not is_instance_valid(burst):
		return
	burst.emitting = false
	if burst.get_parent() == self:
		remove_child(burst)
	if not _burst_pool.has(burst):
		_burst_pool.append(burst)


func _free_pool_nodes() -> void:
	for coin: Coin in _coin_pool:
		if coin != null and is_instance_valid(coin):
			coin.free()
	_coin_pool.clear()
	for burst: CPUParticles2D in _burst_pool:
		if burst != null and is_instance_valid(burst):
			burst.free()
	_burst_pool.clear()


func _make_pickup_burst() -> CPUParticles2D:
	var burst := CPUParticles2D.new()
	burst.z_index = 4
	burst.emitting = false
	burst.one_shot = true
	burst.amount = 14
	burst.lifetime = 0.38
	burst.explosiveness = 0.92
	burst.spread = 180.0
	burst.gravity = Vector2(0.0, 28.0)
	burst.initial_velocity_min = 70.0
	burst.initial_velocity_max = 160.0
	burst.scale_amount_min = 0.16
	burst.scale_amount_max = 0.3
	burst.color = Color(1.0, 0.84, 0.28, 1.0)
	ParticleArt.apply_dot(burst)
	burst.finished.connect(recycle_pickup_burst.bind(burst))
	return burst


func _quad_rejected(quad: PackedVector2Array, previous: PackedVector2Array, has_previous: bool) -> bool:
	if _quad_bowtie(quad):
		return true
	return has_previous and _quads_cross(quad, previous)


func _quad_bowtie(quad: PackedVector2Array) -> bool:
	return _segments_cross(quad[0], quad[1], quad[2], quad[3]) or _segments_cross(quad[1], quad[2], quad[3], quad[0])


func _quads_cross(current: PackedVector2Array, previous: PackedVector2Array) -> bool:
	for i in 4:
		var a0 := current[i]
		var a1 := current[(i + 1) % 4]
		for j in 4:
			if _segments_cross(a0, a1, previous[j], previous[(j + 1) % 4]):
				return true
	return false


func _segments_cross(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var ab := b - a
	var cd := d - c
	var across_ab := ab.cross(c - a) * ab.cross(d - a)
	var across_cd := cd.cross(a - c) * cd.cross(b - c)
	return across_ab < 0.0 and across_cd < 0.0


func _paint_road_glow(lefts: PackedVector2Array, rights: PackedVector2Array) -> void:
	if _shoulder_left == null:
		return
	_glow_left = _inset_rail(lefts, 12.0)
	_glow_right = _inset_rail(rights, 12.0)
	_shoulder_glow_left.points = _glow_left
	_shoulder_glow_right.points = _glow_right
	_shoulder_left.points = _glow_left
	_shoulder_right.points = _glow_right
	_edge_hot_left.points = lefts
	_edge_hot_right.points = rights
	_tint_road_glow()


func _inset_rail(rail: PackedVector2Array, inset: float) -> PackedVector2Array:
	var edge := PackedVector2Array()
	edge.resize(rail.size())
	for i in rail.size():
		var hint := _scaled_index(i, rail.size(), _center.size())
		var nearest := _center[hint]
		var inward := nearest - rail[i]
		if inward.length_squared() < 0.0001:
			edge[i] = rail[i]
			continue
		edge[i] = rail[i] + inward.normalized() * inset
	return edge


func _roadside_point(pose: PathPose, side: float, outset: float) -> Vector2:
	var rail := _rail_left if side > 0.0 else _rail_right
	var origin := pose.point + pose.normal * side * pose.half
	if not rail.is_empty():
		var hint := _scaled_index(_distance_index(pose.distance), _center.size(), rail.size())
		origin = _nearest_polyline_point_window(pose.point, rail, hint, 12)
	var outward := origin - pose.point
	if outward.length_squared() < 0.0001:
		outward = pose.normal * side
	return origin + outward.normalized() * outset


func _nearest_polyline_point(point: Vector2, line: PackedVector2Array) -> Vector2:
	if line.is_empty():
		return point
	if line.size() == 1:
		return line[0]
	var best := line[0]
	var best_d := INF
	for i in range(line.size() - 1):
		var start: Vector2 = line[i]
		var finish: Vector2 = line[i + 1]
		var span: Vector2 = finish - start
		var length_sq: float = span.length_squared()
		var weight: float = 0.0
		if length_sq > 0.0001:
			weight = clampf((point - start).dot(span) / length_sq, 0.0, 1.0)
		var projected: Vector2 = start + span * weight
		var dist: float = point.distance_squared_to(projected)
		if dist >= best_d:
			continue
		best_d = dist
		best = projected
	return best


func _nearest_polyline_point_window(point: Vector2, line: PackedVector2Array, hint: int, window: int) -> Vector2:
	if line.size() < 2:
		return _nearest_polyline_point(point, line)
	var from_i := maxi(hint - window, 0)
	var to_i := mini(hint + window, line.size() - 1)
	var best := line[from_i]
	var best_d := INF
	for i in range(from_i, to_i):
		var start: Vector2 = line[i]
		var finish: Vector2 = line[i + 1]
		var span: Vector2 = finish - start
		var length_sq: float = span.length_squared()
		var weight: float = 0.0
		if length_sq > 0.0001:
			weight = clampf((point - start).dot(span) / length_sq, 0.0, 1.0)
		var projected: Vector2 = start + span * weight
		var dist: float = point.distance_squared_to(projected)
		if dist >= best_d:
			continue
		best_d = dist
		best = projected
	return best


func _quad_near_rail(quad: PackedVector2Array, clearance: float, distance: float) -> bool:
	var center_i := _distance_index(distance)
	var left_hint := _scaled_index(center_i, _center.size(), _rail_left.size())
	var right_hint := _scaled_index(center_i, _center.size(), _rail_right.size())
	for corner: Vector2 in quad:
		if _distance_to_polyline_window(corner, _rail_left, left_hint, 12) < clearance:
			return true
		if _distance_to_polyline_window(corner, _rail_right, right_hint, 12) < clearance:
			return true
	return false


func _tint_road_glow() -> void:
	if _shoulder_left == null:
		return
	var shoulder := _current_border.lerp(Color.WHITE, 0.55)
	shoulder.a = 1.0
	_shoulder_left.default_color = shoulder
	_shoulder_right.default_color = shoulder
	var glow := _current_border
	glow.a = 0.32
	_shoulder_glow_left.default_color = glow
	_shoulder_glow_right.default_color = glow
	var hot := _current_border.lerp(Color.WHITE, 0.72)
	hot.a = 1.0
	_edge_hot_left.default_color = hot
	_edge_hot_right.default_color = hot
	if _dashes != null:
		_dashes.set_accent(_current_border)


func _make_road_line(width: float, layer: int, antialiased: bool = true) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.z_index = layer
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.antialiased = antialiased
	add_child(line)
	return line


func _refresh_zone_strip(zone: DriftZone, min_d: float, max_d: float) -> void:
	var from_d := maxf(zone.start_distance, min_d)
	var to_d := minf(zone.end_distance, max_d)
	if to_d - from_d < config.segment_length:
		return
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	var d := from_d
	while d <= to_d:
		var pose := _sample_distance(d)
		if pose.valid:
			inner.append(pose.point + pose.normal * pose.half * zone.inner_sign)
			var outer_point := pose.point - pose.normal * pose.half * zone.inner_sign
			outer.append(outer_point)
			var outward := -pose.normal * zone.inner_sign
			if outward.length_squared() > 0.0001:
				outward = outward.normalized()
			_decor.add_zone_tick(outer_point, outer_point + outward * 8.0)
		d += config.segment_length
	_decor.add_strip(inner, false)
	_decor.add_strip(outer, true)
	var apex := _sample_distance(clampf(zone.apex_distance, min_d, max_d))
	# Sample the centerline 88px ahead so the label follows the bend instead of a straight tangent.
	var ahead := _sample_distance(clampf(zone.apex_distance + 88.0, min_d, max_d))
	var pose := ahead if ahead.valid else apex
	if pose.valid:
		var placed := _zone_label_point(pose, zone.inner_sign)
		_decor.add_zone_label(placed, pose.tangent)


func _zone_label_point(pose: PathPose, inner_sign: float) -> Vector2:
	var text_height := 26.0
	var font := ThemeDB.fallback_font
	if font != null:
		text_height = font.get_string_size("DRIFT ZONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).y
	var normal := pose.normal
	if normal.length_squared() < 0.0001:
		normal = Vector2.RIGHT
	else:
		normal = normal.normalized()
	# The string is drawn along the road, so only its height sticks out sideways.
	var half_extent := text_height * 0.5
	const edge_pad := 28.0
	const dash_clear := 18.0
	var max_offset := pose.half - edge_pad - half_extent
	var offset := 0.0
	if max_offset > 0.0:
		var beside := half_extent + dash_clear
		offset = beside if beside <= max_offset else max_offset
	# Outer side of the zone, still on the asphalt.
	return pose.point + normal * (-inner_sign) * offset


func _check_props(hit: RoadHit) -> void:
	if _has_crashed or player == null or _center.size() < 2:
		return
	var local_pos := to_local(player.global_position)
	_check_barriers(local_pos, hit.distance)
	if _has_crashed:
		return
	_check_pads(local_pos)
	_check_zones(hit.distance)


func _check_barriers(local_pos: Vector2, path_distance: float) -> void:
	for barrier: Barrier in _barriers:
		if barrier.passed:
			continue
		var delta := local_pos - barrier.point
		var along := absf(delta.dot(barrier.tangent))
		var across := absf(delta.dot(barrier.normal))
		var surface := across - BARRIER_HALF_ACROSS - CAR_HALF_WIDTH
		var alongside := along <= BARRIER_HALF_ALONG + CAR_HALF_LENGTH
		if alongside and surface < 0.0:
			barrier.passed = true
			if player.is_invulnerable() or player.is_boosting():
				continue
			_trigger_crash()
			return
		if path_distance <= barrier.distance:
			continue
		barrier.passed = true
		if alongside and surface >= 0.0 and surface <= CLOSE_CALL_GAP:
			var amount := CLOSE_CALL_POINTS * _multiplier
			EventBus.close_call.emit(player.global_position, amount, _multiplier)


func _check_pads(local_pos: Vector2) -> void:
	var taken := false
	for pad: BoostPad in _pads:
		if pad.used:
			continue
		if local_pos.distance_squared_to(pad.point) > PAD_RADIUS * PAD_RADIUS:
			continue
		pad.used = true
		taken = true
		EventBus.turbo_pad_triggered.emit()
		player.activate_turbo()
	if taken:
		_collect_pads()


func _check_zones(path_distance: float) -> void:
	var inside := false
	for zone: DriftZone in _zones:
		if zone.resolved:
			continue
		if path_distance < zone.start_distance:
			continue
		if path_distance <= zone.end_distance:
			inside = true
			if not zone.tracking:
				zone.tracking = true
				zone.last_distance = path_distance
			var step := path_distance - zone.last_distance
			if step > 0.0:
				zone.covered += step
				if player.is_drifting():
					zone.drifted += step
			zone.last_distance = path_distance
			continue
		if zone.tracking:
			var remain := zone.end_distance - zone.last_distance
			if remain > 0.0 and player.is_drifting():
				zone.drifted += remain
		_resolve_drift_zone(zone)
	_set_zone_hud_active(inside)


func _set_zone_hud_active(active: bool) -> void:
	if active == _zone_hud_active:
		return
	_zone_hud_active = active
	EventBus.drift_zone_active_changed.emit(active)


func _resolve_drift_zone(zone: DriftZone) -> void:
	if zone.resolved:
		return
	zone.resolved = true
	var length := zone.end_distance - zone.start_distance
	if _has_crashed or player == null or length <= 1.0:
		return
	if zone.drifted / length < ZONE_DRIFT_RATIO:
		return
	var amount := ZONE_POINTS * _multiplier
	EventBus.drift_zone_cleared.emit(player.global_position, amount, _multiplier)
	_clear_time = 0.0
	_graze_time = 0.0
	_emit_decay(1.0)
	if _multiplier >= MAX_MULTIPLIER:
		return
	_multiplier += 1
	EventBus.multiplier_changed.emit(_multiplier)


class RoadHit:
	var point: Vector2 = Vector2.ZERO
	var half_width: float = 0.0
	var distance: float = 0.0
	var tangent: Vector2 = Vector2.UP
	var normal: Vector2 = Vector2.RIGHT


func _update_best_marker() -> void:
	if _best_marker == null:
		return
	var record := SaveManager.best_distance
	# Saved best and path samples are both world units. Meters on the HUD are that value / 10.
	if record <= 0.0 or _path_distance.size() < 2:
		_best_marker.set_span(Vector2.ZERO, Vector2.ZERO, false)
		return
	if record < _path_distance[0] or record > _path_distance[_path_distance.size() - 1]:
		_best_marker.set_span(Vector2.ZERO, Vector2.ZERO, false)
		return
	var index := 1
	for i in range(1, _path_distance.size()):
		if _path_distance[i] >= record:
			index = i
			break
	var previous := index - 1
	var span := _path_distance[index] - _path_distance[previous]
	var weight := 0.0
	if span > 0.001:
		weight = clampf((record - _path_distance[previous]) / span, 0.0, 1.0)
	var center := _center[previous].lerp(_center[index], weight)
	var tangent := _center[index] - _center[previous]
	if tangent.length_squared() < 0.0001:
		tangent = Vector2.UP
	else:
		tangent = tangent.normalized()
	var normal := Vector2(-tangent.y, tangent.x)
	var half := lerpf(_half_widths[previous], _half_widths[index], weight)
	_best_marker.set_span(center - normal * half, center + normal * half, true)


class RecoveryPose:
	var point: Vector2 = Vector2.ZERO
	var tangent: Vector2 = Vector2.UP


class BestMarker extends Node2D:
	var _left: Vector2 = Vector2.ZERO
	var _right: Vector2 = Vector2.ZERO
	var _active: bool = false

	func set_span(left: Vector2, right: Vector2, active: bool) -> void:
		_left = left
		_right = right
		_active = active
		visible = active
		queue_redraw()

	func _draw() -> void:
		if not _active:
			return
		var glow := Color(1.0, 0.78, 0.25, 0.4)
		var core := Color(1.0, 0.92, 0.45, 1.0)
		draw_line(_left, _right, glow, 16.0, true)
		draw_line(_left, _right, core, 4.0, true)
		var font := ThemeDB.fallback_font
		if font == null:
			return
		var text := "BEST"
		var font_size := 28
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var mid := (_left + _right) * 0.5
		draw_string(
			font,
			mid + Vector2(-text_size.x * 0.5, -18.0),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			core
		)


class PathPose:
	var point: Vector2 = Vector2.ZERO
	var tangent: Vector2 = Vector2.UP
	var normal: Vector2 = Vector2.RIGHT
	var half: float = 0.0
	var distance: float = 0.0
	var valid: bool = false


class Barrier:
	var distance: float = 0.0
	var side: float = 1.0
	var point: Vector2 = Vector2.ZERO
	var tangent: Vector2 = Vector2.UP
	var normal: Vector2 = Vector2.RIGHT
	var passed: bool = false


class BoostPad:
	var distance: float = 0.0
	var point: Vector2 = Vector2.ZERO
	var tangent: Vector2 = Vector2.UP
	var used: bool = false


class DriftZone:
	var start_distance: float = 0.0
	var end_distance: float = 0.0
	var apex_distance: float = 0.0
	var inner_sign: float = 1.0
	var covered: float = 0.0
	var drifted: float = 0.0
	var last_distance: float = 0.0
	var tracking: bool = false
	var resolved: bool = false


class RoadsideBuilding:
	var distance: float = 0.0
	var side: float = 1.0
	var skyline: bool = false
	var base: Vector2 = Vector2.ZERO
	var quad: PackedVector2Array = PackedVector2Array()
	var stamp: BuildingStamp


class BuildingRowState:
	var next_distance: float = 0.0
	var last_base: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	var last_quad: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	var has_last: Array[bool] = [false, false]


class BuildingStamp:
	var skyline: bool = false
	var face: PackedVector2Array = PackedVector2Array()
	var lit: PackedVector2Array = PackedVector2Array()
	var roof: PackedVector2Array = PackedVector2Array()
	var windows: Array[PackedVector2Array] = []


class PadLayer extends Node2D:
	var _points: PackedVector2Array = PackedVector2Array()
	var _tangents: PackedVector2Array = PackedVector2Array()
	var _chevrons: Array[PackedVector2Array] = []
	var _pulse: float = 0.0
	var _pulse_step: int = -1

	func set_pads(points: PackedVector2Array, tangents: PackedVector2Array) -> void:
		_points = points.duplicate()
		_tangents = tangents.duplicate()
		_rebuild_chevrons()
		var active := not _points.is_empty()
		visible = active
		set_process(active)
		queue_redraw()

	func shift_by(delta: Vector2) -> void:
		for i in _points.size():
			_points[i] = _points[i] + delta
		_rebuild_chevrons()
		queue_redraw()

	func _process(delta: float) -> void:
		_pulse = fposmod(_pulse + delta * 1.6, TAU)
		var step := int((_pulse / TAU) * 16.0)
		if step == _pulse_step:
			return
		_pulse_step = step
		queue_redraw()

	func _draw() -> void:
		var glow := 0.55 + 0.45 * sin(_pulse)
		var color := Color(0.25, 0.95, 0.85, glow)
		for chevron: PackedVector2Array in _chevrons:
			draw_polyline(chevron, color, 5.0, true)

	func _rebuild_chevrons() -> void:
		_chevrons.clear()
		for i in _points.size():
			var tangent := _tangents[i]
			var normal := Vector2(-tangent.y, tangent.x)
			var point := _points[i]
			for chevron in 3:
				var back := point - tangent * (10.0 + float(chevron) * 16.0)
				var left := back + normal * 22.0 - tangent * 12.0
				var right := back - normal * 22.0 - tangent * 12.0
				var tip := back + tangent * 8.0
				_chevrons.append(PackedVector2Array([left, tip, right]))


class ApexLayer extends Node2D:
	var _points: PackedVector2Array = PackedVector2Array()
	var _tangents: PackedVector2Array = PackedVector2Array()
	var _sides: PackedFloat32Array = PackedFloat32Array()
	var _fades: PackedFloat32Array = PackedFloat32Array()
	var _alpha: float = 0.42
	var _pulse: float = 0.0
	var _pulse_step: int = -1
	var _chevrons: Array[PackedVector2Array] = []

	func set_apexes(
		points: PackedVector2Array,
		tangents: PackedVector2Array,
		sides: PackedFloat32Array,
		alpha: float,
		fades: PackedFloat32Array
	) -> void:
		_points = points.duplicate()
		_tangents = tangents.duplicate()
		_sides = sides.duplicate()
		_fades = fades.duplicate()
		_alpha = alpha
		_rebuild_chevrons()
		var active := not _points.is_empty()
		visible = active
		set_process(active)
		queue_redraw()

	func shift_by(delta: Vector2) -> void:
		for i in _points.size():
			_points[i] = _points[i] + delta
		_rebuild_chevrons()
		queue_redraw()

	func _process(delta: float) -> void:
		_pulse = fposmod(_pulse + delta * 2.2, TAU)
		var step := int((_pulse / TAU) * 16.0)
		if step == _pulse_step:
			return
		_pulse_step = step
		queue_redraw()

	func _draw() -> void:
		var glow := 0.62 + 0.38 * sin(_pulse)
		for i in _chevrons.size():
			var fade := 1.0
			if i < _fades.size():
				fade = _fades[i]
			var color := Color(0.35, 0.95, 1.0, _alpha * glow * fade)
			draw_polyline(_chevrons[i], color, 3.2, true)

	func _rebuild_chevrons() -> void:
		_chevrons.clear()
		for i in _points.size():
			var tangent := _tangents[i]
			if tangent.length_squared() < 0.0001:
				tangent = Vector2.UP
			else:
				tangent = tangent.normalized()
			var side := 1.0
			if i < _sides.size() and not is_zero_approx(_sides[i]):
				side = signf(_sides[i])
			# Positive curvature is a right turn, so chevrons lean into that heading.
			var into_turn := tangent.rotated(side * 0.72)
			var normal := Vector2(-into_turn.y, into_turn.x)
			var point := _points[i]
			var left := point - into_turn * 8.0 + normal * 14.0
			var right := point - into_turn * 8.0 - normal * 14.0
			var tip := point + into_turn * 10.0
			_chevrons.append(PackedVector2Array([left, tip, right]))


class BarrierLayer extends Node2D:
	const HALF_ALONG := 18.0
	const HALF_ACROSS := 28.0
	const SHADOW_PAD := 2.0
	const SHADOW_OFFSET := Vector2(0.0, 5.0)
	const CAP_DEPTH := 6.0
	const STRIPE_HALF_ALONG := 17.0
	const STRIPE_HALF_ACROSS := 21.0
	const STRIPE_WIDTH := 8.0
	const STRIPE_GAP := 7.0
	const SHADOW := Color(0.02, 0.03, 0.05, 0.72)
	const BODY := Color(0.72, 0.06, 0.10, 0.98)
	const STRIPE_RED := Color(0.86, 0.08, 0.12, 1.0)
	const STRIPE_AMBER := Color(1.0, 0.78, 0.18, 1.0)
	const HIGHLIGHT := Color(1.0, 0.92, 0.62, 0.55)
	const CAP := Color(0.10, 0.11, 0.13, 1.0)
	const CAP_EDGE := Color(0.42, 0.45, 0.50, 0.9)
	const RIM_RED := Color(0.95, 0.16, 0.12, 1.0)
	const RIM_AMBER := Color(1.0, 0.74, 0.16, 1.0)

	var _shadows: Array[PackedVector2Array] = []
	var _bodies: Array[PackedVector2Array] = []
	var _stripes: Array[PackedVector2Array] = []
	var _stripe_amber: PackedByteArray = PackedByteArray()
	var _caps: Array[PackedVector2Array] = []
	var _cap_edges: Array[PackedVector2Array] = []
	var _highlight_from: PackedVector2Array = PackedVector2Array()
	var _highlight_to: PackedVector2Array = PackedVector2Array()
	var _rims: Array[PackedVector2Array] = []
	var _pulse: float = 0.0
	var _pulse_step: int = -1

	func clear() -> void:
		_shadows.clear()
		_bodies.clear()
		_stripes.clear()
		_stripe_amber.clear()
		_caps.clear()
		_cap_edges.clear()
		_highlight_from.clear()
		_highlight_to.clear()
		_rims.clear()
		visible = false
		set_process(false)

	func add_barrier(point: Vector2, tangent: Vector2, normal: Vector2) -> void:
		var along := tangent
		if along.length_squared() < 0.0001:
			along = Vector2.UP
		else:
			along = along.normalized()
		var across := normal
		if across.length_squared() < 0.0001:
			across = Vector2(-along.y, along.x)
		else:
			across = across.normalized()
		var body := _oriented_quad(point, along, across, HALF_ALONG, HALF_ACROSS, Vector2.ZERO)
		_bodies.append(body)
		_shadows.append(_oriented_quad(
			point,
			along,
			across,
			HALF_ALONG + SHADOW_PAD,
			HALF_ACROSS + SHADOW_PAD,
			SHADOW_OFFSET
		))
		_bake_stripes(point, along, across)
		_caps.append(_cap_quad(point, along, across, HALF_ACROSS - CAP_DEPTH, HALF_ACROSS))
		_caps.append(_cap_quad(point, along, across, -HALF_ACROSS, -(HALF_ACROSS - CAP_DEPTH)))
		_cap_edges.append(_closed_quad(_caps[_caps.size() - 2]))
		_cap_edges.append(_closed_quad(_caps[_caps.size() - 1]))
		_bake_highlight(body, point)
		_rims.append(_closed_quad(body))
		visible = true
		set_process(true)
		queue_redraw()

	func shift_by(delta: Vector2) -> void:
		_shift_polys(_shadows, delta)
		_shift_polys(_bodies, delta)
		_shift_polys(_stripes, delta)
		_shift_polys(_caps, delta)
		_shift_polys(_cap_edges, delta)
		_shift_polys(_rims, delta)
		for i in _highlight_from.size():
			_highlight_from[i] = _highlight_from[i] + delta
			_highlight_to[i] = _highlight_to[i] + delta
		queue_redraw()

	func _process(delta: float) -> void:
		_pulse = fposmod(_pulse + delta * 2.4, TAU)
		var step := int((_pulse / TAU) * 16.0)
		if step == _pulse_step:
			return
		_pulse_step = step
		queue_redraw()

	func _draw() -> void:
		var wave := 0.5 + 0.5 * sin(_pulse)
		var rim := RIM_RED.lerp(RIM_AMBER, wave)
		rim.a = lerpf(0.35, 0.75, wave)
		for shadow: PackedVector2Array in _shadows:
			draw_colored_polygon(shadow, SHADOW)
		for body: PackedVector2Array in _bodies:
			draw_colored_polygon(body, BODY)
		for i in _stripes.size():
			var stripe_color := STRIPE_AMBER if _stripe_amber[i] != 0 else STRIPE_RED
			draw_colored_polygon(_stripes[i], stripe_color)
		for cap: PackedVector2Array in _caps:
			draw_colored_polygon(cap, CAP)
		for edge: PackedVector2Array in _cap_edges:
			draw_polyline(edge, CAP_EDGE, 1.0, true)
		for i in _highlight_from.size():
			draw_line(_highlight_from[i], _highlight_to[i], HIGHLIGHT, 1.6, true)
		for rim_line: PackedVector2Array in _rims:
			draw_polyline(rim_line, rim, 2.0, true)

	func _bake_stripes(point: Vector2, along: Vector2, across: Vector2) -> void:
		var inset := _oriented_quad(
			point,
			along,
			across,
			STRIPE_HALF_ALONG,
			STRIPE_HALF_ACROSS,
			Vector2.ZERO
		)
		var s_min := -STRIPE_HALF_ALONG - STRIPE_HALF_ACROSS
		var s_max := STRIPE_HALF_ALONG + STRIPE_HALF_ACROSS
		var cursor := s_min
		var amber := false
		while cursor < s_max:
			var band := _clip_diag(inset, point, along, across, cursor, true)
			band = _clip_diag(band, point, along, across, cursor + STRIPE_WIDTH, false)
			if band.size() >= 3:
				_stripes.append(band)
				_stripe_amber.append(1 if amber else 0)
			cursor += STRIPE_WIDTH + STRIPE_GAP
			amber = not amber

	func _bake_highlight(body: PackedVector2Array, point: Vector2) -> void:
		var best_i := 0
		var best_y := INF
		for i in 4:
			var mid_y := (body[i].y + body[(i + 1) % 4].y) * 0.5
			if mid_y < best_y:
				best_y = mid_y
				best_i = i
		_highlight_from.append(body[best_i].lerp(point, 0.1))
		_highlight_to.append(body[(best_i + 1) % 4].lerp(point, 0.1))

	func _oriented_quad(
		point: Vector2,
		along: Vector2,
		across: Vector2,
		half_along: float,
		half_across: float,
		offset: Vector2
	) -> PackedVector2Array:
		var u := along * half_along
		var v := across * half_across
		return PackedVector2Array([
			point - u - v + offset,
			point - u + v + offset,
			point + u + v + offset,
			point + u - v + offset,
		])

	func _cap_quad(
		point: Vector2,
		along: Vector2,
		across: Vector2,
		v0: float,
		v1: float
	) -> PackedVector2Array:
		var u := along * HALF_ALONG
		return PackedVector2Array([
			point - u + across * v0,
			point - u + across * v1,
			point + u + across * v1,
			point + u + across * v0,
		])

	func _closed_quad(quad: PackedVector2Array) -> PackedVector2Array:
		var closed := PackedVector2Array()
		for point: Vector2 in quad:
			closed.append(point)
		if not quad.is_empty():
			closed.append(quad[0])
		return closed

	func _clip_diag(
		poly: PackedVector2Array,
		point: Vector2,
		along: Vector2,
		across: Vector2,
		bound: float,
		keep_ge: bool
	) -> PackedVector2Array:
		var clipped := PackedVector2Array()
		if poly.is_empty():
			return clipped
		var prev := poly[poly.size() - 1]
		var prev_s := (prev - point).dot(along) + (prev - point).dot(across)
		var prev_in := prev_s >= bound if keep_ge else prev_s <= bound
		for i in poly.size():
			var cur := poly[i]
			var cur_s := (cur - point).dot(along) + (cur - point).dot(across)
			var cur_in := cur_s >= bound if keep_ge else cur_s <= bound
			if cur_in:
				if not prev_in:
					clipped.append(_intersect_diag(prev, cur, prev_s, cur_s, bound))
				clipped.append(cur)
			elif prev_in:
				clipped.append(_intersect_diag(prev, cur, prev_s, cur_s, bound))
			prev = cur
			prev_s = cur_s
			prev_in = cur_in
		return clipped

	func _intersect_diag(
		a: Vector2,
		b: Vector2,
		sa: float,
		sb: float,
		bound: float
	) -> Vector2:
		var span := sb - sa
		if absf(span) < 0.0001:
			return a
		return a.lerp(b, clampf((bound - sa) / span, 0.0, 1.0))

	func _shift_polys(polys: Array[PackedVector2Array], delta: Vector2) -> void:
		for p in polys.size():
			var poly := polys[p]
			for i in poly.size():
				poly[i] = poly[i] + delta
			polys[p] = poly


class TrackDecor extends Node2D:
	const LIGHT := Vector2(-0.45, -0.85)
	const ROOF_MIN_EDGE := 18.0
	const WINDOW_MIN_SPAN := 28.0
	const ZONE_TEXT := "DRIFT ZONE"
	const ZONE_FONT_SIZE := 22
	const ZONE_CAR_CLEAR := 78.0
	const ZONE_SCREEN_MARGIN := 8.0
	const ZONE_HUD_TOP := 150.0

	var accent: Color = Color(0.2, 0.95, 1.0, 1.0)
	var ground: Color = Color(0.07, 0.09, 0.08, 1.0)
	var _buildings: Array[BuildingStamp] = []
	var _pylon_base: PackedVector2Array = PackedVector2Array()
	var _pylon_dir: PackedVector2Array = PackedVector2Array()
	var _strips: Array[PackedVector2Array] = []
	var _strip_outer: PackedByteArray = PackedByteArray()
	var _tick_from: PackedVector2Array = PackedVector2Array()
	var _tick_to: PackedVector2Array = PackedVector2Array()
	var _zone_points: PackedVector2Array = PackedVector2Array()
	var _zone_angles: PackedFloat32Array = PackedFloat32Array()
	var _sector_left: PackedVector2Array = PackedVector2Array()
	var _sector_right: PackedVector2Array = PackedVector2Array()
	var _sector_mid: PackedVector2Array = PackedVector2Array()
	var _sector_tangent: PackedVector2Array = PackedVector2Array()
	var _sector_index: PackedInt32Array = PackedInt32Array()
	var _zone_nodes: Array[Label] = []
	var _zone_text_size: Vector2 = Vector2.ZERO
	var _label_settings: LabelSettings
	var _pad_layer: PadLayer
	var _apex_layer: ApexLayer
	var _barrier_layer: BarrierLayer

	func _ready() -> void:
		_ensure_pad_layer()
		_ensure_apex_layer()
		_ensure_barrier_layer()
		_ensure_label_settings()

	func reset_frame(next_accent: Color, next_ground: Color) -> void:
		accent = next_accent
		ground = next_ground
		_buildings.clear()
		_pylon_base.clear()
		_pylon_dir.clear()
		_ensure_barrier_layer()
		_barrier_layer.clear()
		_strips.clear()
		_strip_outer.clear()
		_tick_from.clear()
		_tick_to.clear()
		_zone_points.clear()
		_zone_angles.clear()
		_sector_left.clear()
		_sector_right.clear()
		_sector_mid.clear()
		_sector_tangent.clear()
		_sector_index.clear()

	func shift_by(delta: Vector2) -> void:
		# Building stamps are shifted with the roadside cache before this call.
		_pylon_base = _shift_packed(_pylon_base, delta)
		_shift_strips(delta)
		_tick_from = _shift_packed(_tick_from, delta)
		_tick_to = _shift_packed(_tick_to, delta)
		_zone_points = _shift_packed(_zone_points, delta)
		_sector_left = _shift_packed(_sector_left, delta)
		_sector_right = _shift_packed(_sector_right, delta)
		_sector_mid = _shift_packed(_sector_mid, delta)
		if _pad_layer != null:
			_pad_layer.shift_by(delta)
		if _apex_layer != null:
			_apex_layer.shift_by(delta)
		if _barrier_layer != null:
			_barrier_layer.shift_by(delta)
		for i in _zone_points.size():
			if i >= _zone_nodes.size():
				break
			_place_zone_label(_zone_nodes[i], _zone_points[i], _zone_angles[i])
		queue_redraw()

	func _shift_packed(points: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
		for i in points.size():
			points[i] = points[i] + delta
		return points

	func add_pylon(base: Vector2, direction: Vector2) -> void:
		_pylon_base.append(base)
		_pylon_dir.append(direction)

	func add_barrier(point: Vector2, tangent: Vector2, normal: Vector2) -> void:
		_ensure_barrier_layer()
		_barrier_layer.add_barrier(point, tangent, normal)

	func add_strip(points: PackedVector2Array, outer: bool = false) -> void:
		_strips.append(points.duplicate())
		_strip_outer.append(1 if outer else 0)

	func add_zone_tick(from_point: Vector2, to_point: Vector2) -> void:
		_tick_from.append(from_point)
		_tick_to.append(to_point)

	func add_zone_label(at: Vector2, tangent: Vector2) -> void:
		_zone_points.append(at)
		_zone_angles.append(_upright_angle(tangent))

	func add_sector(
		left: Vector2,
		right: Vector2,
		mid: Vector2,
		tangent: Vector2,
		sector_index: int
	) -> void:
		_sector_left.append(left)
		_sector_right.append(right)
		_sector_mid.append(mid)
		_sector_tangent.append(tangent)
		_sector_index.append(sector_index)

	func add_skyline(quad: PackedVector2Array) -> void:
		_buildings.append(_bake_building(quad, true))

	func add_midground(quad: PackedVector2Array) -> void:
		_buildings.append(_bake_building(quad, false))

	func make_stamp(quad: PackedVector2Array, skyline: bool) -> BuildingStamp:
		return _bake_building(quad, skyline)

	func add_stamp(stamp: BuildingStamp) -> void:
		if stamp == null:
			return
		_buildings.append(stamp)

	func set_pads(points: PackedVector2Array, tangents: PackedVector2Array) -> void:
		_ensure_pad_layer()
		_pad_layer.set_pads(points, tangents)

	func set_apexes(
		points: PackedVector2Array,
		tangents: PackedVector2Array,
		sides: PackedFloat32Array,
		alpha: float,
		fades: PackedFloat32Array
	) -> void:
		_ensure_apex_layer()
		_apex_layer.set_apexes(points, tangents, sides, alpha, fades)

	func commit_zones() -> void:
		_ensure_label_settings()
		while _zone_nodes.size() < _zone_points.size():
			var label := _make_zone_label()
			add_child(label)
			_zone_nodes.append(label)
		for i in _zone_nodes.size():
			var label := _zone_nodes[i]
			if i >= _zone_points.size():
				label.visible = false
				continue
			_place_zone_label(label, _zone_points[i], _zone_angles[i])
			label.visible = _zone_label_visible(_zone_points[i], _zone_angles[i])

	func _process(_delta: float) -> void:
		if _zone_points.is_empty():
			return
		for i in _zone_points.size():
			var label := _zone_nodes[i]
			var show := _zone_label_visible(_zone_points[i], _zone_angles[i])
			if label.visible == show:
				continue
			label.visible = show

	func _draw() -> void:
		for stamp: BuildingStamp in _buildings:
			_draw_stamp(stamp)
		_draw_pylons()
		_draw_strips()
		_draw_sectors()

	func _bake_building(quad: PackedVector2Array, skyline: bool) -> BuildingStamp:
		var stamp := BuildingStamp.new()
		stamp.skyline = skyline
		stamp.face = quad
		var lit := _lit_half(quad)
		if lit.size() == 4 and not _bowtie(lit):
			stamp.lit = lit
		var cap := _roof_cap(quad)
		if cap.size() == 4:
			stamp.roof = cap
		stamp.windows = _collect_windows(quad, skyline)
		return stamp

	func _draw_stamp(stamp: BuildingStamp) -> void:
		draw_colored_polygon(stamp.face, _shade_color(stamp.skyline))
		_draw_base_shade(stamp)
		if stamp.lit.size() == 4:
			draw_colored_polygon(stamp.lit, _lit_color(stamp.skyline))
		if stamp.roof.size() == 4:
			draw_colored_polygon(stamp.roof, _roof_color(stamp.skyline))
		_draw_edge(stamp.face, stamp.skyline)
		var ink := Color(accent.r, accent.g, accent.b, 0.74 if stamp.skyline else 0.31)
		for window: PackedVector2Array in stamp.windows:
			draw_colored_polygon(window, ink)

	func _draw_base_shade(stamp: BuildingStamp) -> void:
		if stamp.face.size() < 4:
			return
		var shade := PackedVector2Array([
			stamp.face[0],
			stamp.face[1],
			stamp.face[1].lerp(stamp.face[2], 0.22),
			stamp.face[0].lerp(stamp.face[3], 0.22),
		])
		if _bowtie(shade):
			return
		var color := _shade_color(stamp.skyline).darkened(0.42)
		color.a = 0.72 if stamp.skyline else 0.33
		draw_colored_polygon(shade, color)

	func _draw_edge(quad: PackedVector2Array, skyline: bool) -> void:
		if quad.size() < 4:
			return
		var edge := accent.lerp(Color.WHITE, 0.42 if skyline else 0.28)
		edge.a = 0.64 if skyline else 0.23
		var closed := quad.duplicate()
		closed.append(quad[0])
		draw_polyline(closed, edge, 2.2, true)

	func _lit_half(quad: PackedVector2Array) -> PackedVector2Array:
		var mid_a := (quad[0] + quad[3]) * 0.5
		var mid_b := (quad[1] + quad[2]) * 0.5
		var center := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
		var light := LIGHT.normalized()
		var a_faces := (mid_a - center).dot(light) >= (mid_b - center).dot(light)
		const blend := 0.42
		if a_faces:
			return PackedVector2Array([
				quad[0],
				quad[0].lerp(quad[1], blend),
				quad[3].lerp(quad[2], blend),
				quad[3],
			])
		return PackedVector2Array([
			quad[1].lerp(quad[0], blend),
			quad[1],
			quad[2],
			quad[2].lerp(quad[3], blend),
		])

	func _roof_cap(quad: PackedVector2Array) -> PackedVector2Array:
		# Only an accepted quad reaches here. The cap is a shortened inset so a tight bend cannot fold it.
		var roof_a := quad[3]
		var roof_b := quad[2]
		var roof_edge := roof_b - roof_a
		var roof_len := roof_edge.length()
		if roof_len < ROOF_MIN_EDGE:
			return PackedVector2Array()
		var base_mid := (quad[0] + quad[1]) * 0.5
		var roof_mid := (roof_a + roof_b) * 0.5
		var inward := base_mid - roof_mid
		var span := inward.length()
		if span < 22.0:
			return PackedVector2Array()
		var shrink := clampf(roof_len * 0.28, 4.0, roof_len * 0.36)
		if roof_len - shrink * 2.0 < 10.0:
			return PackedVector2Array()
		var dir := roof_edge / roof_len
		var a := roof_a + dir * shrink
		var b := roof_b - dir * shrink
		var depth := clampf(span * 0.12, 3.0, 9.0)
		var inset := inward / span * depth
		var cap := PackedVector2Array([a, b, b + inset, a + inset])
		if _bowtie(cap):
			return PackedVector2Array()
		for point: Vector2 in cap:
			if not _point_in_quad(point, quad):
				return PackedVector2Array()
		return cap

	func _collect_windows(quad: PackedVector2Array, skyline: bool) -> Array[PackedVector2Array]:
		var windows: Array[PackedVector2Array] = []
		var base_mid := (quad[0] + quad[1]) * 0.5
		var roof_mid := (quad[2] + quad[3]) * 0.5
		if base_mid.distance_to(roof_mid) < WINDOW_MIN_SPAN:
			return windows
		var roof_len := quad[3].distance_to(quad[2])
		if roof_len < ROOF_MIN_EDGE:
			return windows
		var count := 2 if skyline else 1
		for i in count:
			var along := 0.5 if count == 1 else lerpf(0.32, 0.68, float(i))
			var roof_p := quad[3].lerp(quad[2], along)
			var base_p := quad[0].lerp(quad[1], along)
			var c0 := base_p.lerp(roof_p, 0.48)
			var c1 := base_p.lerp(roof_p, 0.72)
			if not _point_in_quad(c0, quad) or not _point_in_quad(c1, quad):
				continue
			var side := (quad[2] - quad[3]).normalized()
			var half := minf(roof_len * 0.06, 4.0)
			if half < 1.6:
				continue
			var tick := PackedVector2Array([
				c0 - side * half,
				c0 + side * half,
				c1 + side * half,
				c1 - side * half,
			])
			if _bowtie(tick):
				continue
			windows.append(tick)
		return windows

	func _shade_color(skyline: bool) -> Color:
		return _face_color(skyline).darkened(0.32)

	func _lit_color(skyline: bool) -> Color:
		return _face_color(skyline).lightened(0.2)

	func _roof_color(skyline: bool) -> Color:
		var tint := _face_color(skyline).lerp(accent, 0.4)
		tint.a = 0.82 if skyline else 0.45
		return tint.lightened(0.12)

	func _face_color(skyline: bool) -> Color:
		if skyline:
			return _sky_color()
		return _mid_color()

	func _bowtie(quad: PackedVector2Array) -> bool:
		if quad.size() < 4:
			return true
		return _edges_cross(quad[0], quad[1], quad[2], quad[3]) or _edges_cross(quad[1], quad[2], quad[3], quad[0])

	func _edges_cross(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
		var ab := b - a
		var cd := d - c
		var across_ab := ab.cross(c - a) * ab.cross(d - a)
		var across_cd := cd.cross(a - c) * cd.cross(b - c)
		return across_ab < 0.0 and across_cd < 0.0

	func _point_in_quad(point: Vector2, quad: PackedVector2Array) -> bool:
		var winding := 0.0
		for i in 4:
			var edge := quad[(i + 1) % 4] - quad[i]
			var cross := edge.cross(point - quad[i])
			if absf(cross) <= 0.75:
				continue
			var side := signf(cross)
			if winding == 0.0:
				winding = side
			elif side != winding:
				return false
		return true

	func _sky_color() -> Color:
		var dark := ground.lerp(Color(0.0, 0.0, 0.0, 1.0), 0.45)
		var tint := dark.lerp(accent, 0.35)
		tint.a = 0.82
		return tint

	func _mid_color() -> Color:
		var tint := ground.lerp(accent, 0.38)
		tint.a = 0.43
		return tint

	func _draw_pylons() -> void:
		var color := Color(accent.r, accent.g, accent.b, 0.43)
		for i in _pylon_base.size():
			var base := _pylon_base[i]
			var tip := base + _pylon_dir[i] * 26.0
			draw_line(base, tip, color, 3.0, true)
			draw_circle(tip, 3.5, color)

	func _draw_sectors() -> void:
		var font := ThemeDB.fallback_font
		var glow := Color(accent.r, accent.g, accent.b, 0.28)
		var core := Color(accent.r, accent.g, accent.b, 0.72)
		for i in _sector_left.size():
			draw_line(_sector_left[i], _sector_right[i], glow, 14.0, true)
			draw_line(_sector_left[i], _sector_right[i], core, 3.0, true)
			if font == null or i >= _sector_index.size():
				continue
			var text := "SECTOR %d" % _sector_index[i]
			var font_size := 20
			var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var tangent := _sector_tangent[i]
			if tangent.length_squared() < 0.0001:
				tangent = Vector2.UP
			else:
				tangent = tangent.normalized()
			var at := _sector_mid[i] - tangent * 18.0
			draw_string(
				font,
				at + Vector2(-text_size.x * 0.5, 6.0),
				text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				font_size,
				Color(accent.r, accent.g, accent.b, 0.78)
			)

	func _shift_strips(delta: Vector2) -> void:
		for s in _strips.size():
			var strip := _strips[s]
			for i in strip.size():
				strip[i] = strip[i] + delta
			_strips[s] = strip

	func _draw_strips() -> void:
		var inner_glow := Color(1.0, 0.78, 0.25, 0.36)
		var inner_core := Color(1.0, 0.9, 0.45, 0.82)
		var outer_glow := Color(1.0, 0.78, 0.25, 0.48)
		var outer_core := Color(1.0, 0.9, 0.45, 1.0)
		for i in _strips.size():
			var strip := _strips[i]
			if strip.size() < 2:
				continue
			var outer := i < _strip_outer.size() and _strip_outer[i] != 0
			draw_polyline(strip, outer_glow if outer else inner_glow, 14.0, true)
			draw_polyline(strip, outer_core if outer else inner_core, 3.0, true)
		for t in _tick_from.size():
			draw_line(_tick_from[t], _tick_to[t], outer_glow, 6.0, true)
			draw_line(_tick_from[t], _tick_to[t], outer_core, 2.2, true)

	func _ensure_pad_layer() -> void:
		if _pad_layer != null:
			return
		_pad_layer = PadLayer.new()
		_pad_layer.name = "Pads"
		add_child(_pad_layer)

	func _ensure_apex_layer() -> void:
		if _apex_layer != null:
			return
		_apex_layer = ApexLayer.new()
		_apex_layer.name = "ApexSightlines"
		_apex_layer.z_index = -1
		add_child(_apex_layer)

	func _ensure_barrier_layer() -> void:
		if _barrier_layer != null:
			return
		_barrier_layer = BarrierLayer.new()
		_barrier_layer.name = "Barriers"
		_barrier_layer.z_index = 1
		add_child(_barrier_layer)

	func _ensure_label_settings() -> void:
		var font := ThemeDB.fallback_font
		if font != null:
			_zone_text_size = font.get_string_size(ZONE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, ZONE_FONT_SIZE)
		if _label_settings != null:
			return
		var settings := LabelSettings.new()
		settings.font = font
		settings.font_size = ZONE_FONT_SIZE
		settings.font_color = Color(1.0, 0.9, 0.5, 1.0)
		settings.outline_size = 6
		settings.outline_color = Color(0.05, 0.03, 0.02, 1.0)
		_label_settings = settings

	func _make_zone_label() -> Label:
		var label := Label.new()
		label.text = ZONE_TEXT
		label.label_settings = _label_settings
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.focus_mode = Control.FOCUS_NONE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		label.z_index = 1
		label.size = _zone_text_size
		label.custom_minimum_size = _zone_text_size
		return label

	func _place_zone_label(label: Label, at: Vector2, angle: float) -> void:
		# Baseline sat 0.35 of the height below the anchor in the old draw_string call.
		label.size = _zone_text_size
		var pivot := Vector2(_zone_text_size.x * 0.5, _zone_text_size.y * 0.65)
		label.pivot_offset = pivot
		label.position = at - pivot
		label.rotation = angle

	func _upright_angle(tangent: Vector2) -> float:
		var angle := tangent.angle()
		if angle > PI * 0.5 or angle < -PI * 0.5:
			angle += PI
		return angle

	func _zone_label_visible(at: Vector2, angle: float) -> bool:
		var text_size := _zone_text_size
		if text_size.x < 1.0 or text_size.y < 1.0:
			return false
		var track := get_parent() as TrackGenerator
		if track != null and track.player != null:
			var car := to_local(track.player.global_position)
			if car.distance_to(at) < ZONE_CAR_CLEAR:
				return false
		var basis := Transform2D(angle, at)
		var top_left := Vector2(-text_size.x * 0.5, text_size.y * 0.35 - text_size.y)
		var canvas := get_global_transform_with_canvas()
		var view := get_viewport_rect()
		if not _corner_on_screen(canvas, basis, top_left, view):
			return false
		if not _corner_on_screen(canvas, basis, top_left + Vector2(text_size.x, 0.0), view):
			return false
		if not _corner_on_screen(canvas, basis, top_left + Vector2(0.0, text_size.y), view):
			return false
		return _corner_on_screen(canvas, basis, top_left + text_size, view)

	func _corner_on_screen(
		canvas: Transform2D,
		basis: Transform2D,
		corner: Vector2,
		view: Rect2
	) -> bool:
		var screen := canvas * (basis * corner)
		if screen.x < ZONE_SCREEN_MARGIN or screen.y < ZONE_HUD_TOP:
			return false
		if screen.x > view.size.x - ZONE_SCREEN_MARGIN or screen.y > view.size.y - ZONE_SCREEN_MARGIN:
			return false
		return true
