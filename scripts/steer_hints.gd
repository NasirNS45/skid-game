class_name SteerHints
extends Control

## Visual-only left/right hold cues. IGNORE so half-screen steering still reaches the car.

const ZONE_SIZE := Vector2(168.0, 122.0)
const ZONE_INSET := 4.0
const GLOW_SPEED := 10.0
const IDLE_BORDER_ALPHA := 0.28
const ACTIVE_BORDER_ALPHA := 0.96
const LABEL_FADE_SECONDS := 0.6
const DRIFTS_BEFORE_LABEL_FADE := 3
const CYAN := Color(0.28, 0.95, 1.0, 1.0)
const GOLD := Color(1.0, 0.8, 0.28, 1.0)

var _left_glow: float = 0.0
var _right_glow: float = 0.0
var _target_steer: float = 0.0
var _label_alpha: float = 1.0
var _drift_count: int = 0
var _labels_fading: bool = false
var _tutorial_pulse_left: bool = false
var _tutorial_pulse_right: bool = false
var _tutorial_pulse_time: float = 0.0
var _tutorial_gold_side: float = 0.0
var _left_label: Label
var _right_label: Label
var _label_tween: Tween
var _zone_box: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_left_label = _make_label("HOLD LEFT")
	_right_label = _make_label("HOLD RIGHT")
	add_child(_left_label)
	add_child(_right_label)
	resized.connect(_layout_labels)
	EventBus.steer_changed.connect(_on_steer_changed)
	EventBus.drift_active_changed.connect(_on_drift_active_changed)
	visible = false
	_layout_labels()


func _process(delta: float) -> void:
	if not visible:
		return
	var left_target := 1.0 if _target_steer < -0.01 else 0.0
	var right_target := 1.0 if _target_steer > 0.01 else 0.0
	var follow := clampf(GLOW_SPEED * delta, 0.0, 1.0)
	var next_left := lerpf(_left_glow, left_target, follow)
	var next_right := lerpf(_right_glow, right_target, follow)
	var glow_changed := (
			not is_equal_approx(next_left, _left_glow)
			or not is_equal_approx(next_right, _right_glow)
	)
	_left_glow = next_left
	_right_glow = next_right
	if _tutorial_pulse_left or _tutorial_pulse_right:
		_tutorial_pulse_time += delta
		queue_redraw()
		return
	if not glow_changed:
		return
	queue_redraw()


func show_for_run() -> void:
	visible = true
	_target_steer = 0.0
	_left_glow = 0.0
	_right_glow = 0.0
	queue_redraw()
	_layout_labels()


func reset_for_run() -> void:
	if _label_tween != null and _label_tween.is_valid():
		_label_tween.kill()
	_label_tween = null
	_drift_count = 0
	_labels_fading = false
	_label_alpha = 1.0
	_set_label_alpha(1.0)
	hide_hints()


func hide_hints() -> void:
	visible = false
	_target_steer = 0.0
	_left_glow = 0.0
	_right_glow = 0.0
	_tutorial_pulse_left = false
	_tutorial_pulse_right = false
	_tutorial_pulse_time = 0.0
	_tutorial_gold_side = 0.0


func set_tutorial_pulse(left: bool, right: bool) -> void:
	_tutorial_pulse_left = left
	_tutorial_pulse_right = right
	if not left and not right:
		_tutorial_pulse_time = 0.0
	queue_redraw()


func set_tutorial_gold_side(side: float) -> void:
	_tutorial_gold_side = side
	_tutorial_pulse_left = side < -0.01
	_tutorial_pulse_right = side > 0.01
	if is_zero_approx(side):
		_tutorial_pulse_time = 0.0
	queue_redraw()


func _on_steer_changed(steer: float) -> void:
	_target_steer = steer


func _on_drift_active_changed(active: bool) -> void:
	if not active or _labels_fading or _drift_count >= DRIFTS_BEFORE_LABEL_FADE:
		return
	_drift_count += 1
	if _drift_count < DRIFTS_BEFORE_LABEL_FADE:
		return
	_fade_labels()


func _fade_labels() -> void:
	_labels_fading = true
	if _label_tween != null and _label_tween.is_valid():
		_label_tween.kill()
	_label_tween = create_tween()
	_label_tween.tween_method(_set_label_alpha, _label_alpha, 0.0, LABEL_FADE_SECONDS)


func _set_label_alpha(alpha: float) -> void:
	_label_alpha = alpha
	if _left_label != null:
		_left_label.modulate.a = alpha
	if _right_label != null:
		_right_label.modulate.a = alpha
	queue_redraw()


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 13)
	label.add_theme_color_override(&"font_color", Color(0.86, 0.96, 1.0, 0.88))
	label.add_theme_color_override(&"font_outline_color", Color(0.02, 0.04, 0.07, 0.9))
	label.add_theme_constant_override(&"outline_size", 4)
	return label


func _layout_labels() -> void:
	if _left_label == null or _right_label == null:
		return
	var left_rect := _zone_rect(false)
	var right_rect := _zone_rect(true)
	_left_label.position = Vector2(left_rect.position.x, left_rect.end.y - 28.0)
	_left_label.size = Vector2(left_rect.size.x, 22.0)
	_right_label.position = Vector2(right_rect.position.x, right_rect.end.y - 28.0)
	_right_label.size = Vector2(right_rect.size.x, 22.0)


func _draw() -> void:
	_draw_zone(_zone_rect(false), false, _zone_glow(false), _zone_accent(false))
	_draw_zone(_zone_rect(true), true, _zone_glow(true), _zone_accent(true))


func _zone_accent(is_right: bool) -> Color:
	if not is_zero_approx(_tutorial_gold_side):
		if _is_gold_side(is_right):
			return GOLD
		return Color(0.42, 0.52, 0.6, 1.0)
	if is_right:
		return GOLD
	return CYAN


func _zone_glow(is_right: bool) -> float:
	var glow := _right_glow if is_right else _left_glow
	if not is_zero_approx(_tutorial_gold_side) and not _is_gold_side(is_right):
		return glow * 0.35
	var pulsing := _tutorial_pulse_right if is_right else _tutorial_pulse_left
	if not pulsing:
		return glow
	var wave := (sin(_tutorial_pulse_time * 6.0) + 1.0) * 0.5
	return maxf(glow, lerpf(0.35, 1.0, wave))


func _is_gold_side(is_right: bool) -> bool:
	if is_right:
		return _tutorial_gold_side > 0.01
	return _tutorial_gold_side < -0.01


func _zone_rect(is_right: bool) -> Rect2:
	var y := size.y - ZONE_SIZE.y - ZONE_INSET
	if is_right:
		return Rect2(Vector2(size.x - ZONE_SIZE.x - ZONE_INSET, y), ZONE_SIZE)
	return Rect2(Vector2(ZONE_INSET, y), ZONE_SIZE)


func _draw_zone(rect: Rect2, points_right: bool, glow: float, accent: Color) -> void:
	if _zone_box == null:
		_zone_box = StyleBoxFlat.new()
		_zone_box.set_border_width_all(2)
		_zone_box.set_corner_radius_all(20)
	_zone_box.bg_color = Color(0.03, 0.05, 0.08, 0.16 + glow * 0.18)
	_zone_box.border_color = Color(accent.r, accent.g, accent.b, lerpf(IDLE_BORDER_ALPHA, ACTIVE_BORDER_ALPHA, glow))
	_zone_box.shadow_color = Color(accent.r, accent.g, accent.b, 0.08 + glow * 0.34)
	_zone_box.shadow_size = 4 + int(round(glow * 8.0))
	draw_style_box(_zone_box, rect)
	var chevron_color := Color(accent.r, accent.g, accent.b, lerpf(0.42, 1.0, glow))
	_draw_chevron(rect.get_center() + Vector2(0.0, -10.0), points_right, chevron_color)


func _draw_chevron(center: Vector2, points_right: bool, color: Color) -> void:
	var dir := 1.0 if points_right else -1.0
	var radius := 22.0
	var start := -0.85 if points_right else PI - 0.85
	var end := 0.85 if points_right else PI + 0.85
	draw_arc(center + Vector2(-6.0 * dir, 0.0), radius, start, end, 18, color, 3.4, true)
	var tip := center + Vector2(16.0 * dir, 0.0)
	draw_polyline(PackedVector2Array([
		tip + Vector2(-10.0 * dir, -11.0),
		tip,
		tip + Vector2(-10.0 * dir, 11.0),
	]), color, 3.4, true)
