class_name ResumeCountdown
extends Control

## Unscaled 3-2-1 gate after pause. Hold left/right to skip back into the run.

signal finished
signal skip_requested(touch_index: int, pointer_x: float, from_touch: bool)

const STEP_SECONDS := 1.0
const COUNT_FROM := 3
const NO_TOUCH_INDEX := -1
const POP_SCALE := 1.15
const POP_SECONDS := 0.16

var _active: bool = false
var _started_msec: int = 0
var _paused_msec: int = 0
var _frozen: bool = false
var _shown_digit: int = 0
var _label: Label
var _hint: Label
var _digit_pill: PanelContainer
var _pop_tween: Tween


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func _process(_delta: float) -> void:
	if not _active or _frozen:
		return
	if _hold_skips():
		_emit_skip(NO_TOUCH_INDEX, 0.0, false)
		return
	var elapsed: float = float(Time.get_ticks_msec() - _started_msec) / 1000.0
	if elapsed >= float(COUNT_FROM) * STEP_SECONDS:
		_finish()
		return
	var digit: int = COUNT_FROM - int(elapsed / STEP_SECONDS)
	_set_digit(digit)


func _gui_input(event: InputEvent) -> void:
	if not _active or event.is_echo():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed or touch.canceled:
			return
		_emit_skip(touch.index, touch.position.x, true)
		accept_event()
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed:
			return
		_emit_skip(0, mouse.position.x, true)
		accept_event()


func start() -> void:
	_active = true
	_frozen = false
	_started_msec = Time.get_ticks_msec()
	_paused_msec = 0
	_shown_digit = 0
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_set_digit(COUNT_FROM)


func freeze() -> void:
	if not _active or _frozen:
		return
	_frozen = true
	_paused_msec = Time.get_ticks_msec()
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.pause()


func unfreeze() -> void:
	if not _active or not _frozen:
		return
	_started_msec += Time.get_ticks_msec() - _paused_msec
	_frozen = false
	_paused_msec = 0
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.play()


func cancel() -> void:
	_active = false
	_frozen = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown_digit = 0
	_paused_msec = 0
	_kill_pop()
	if _digit_pill != null:
		_digit_pill.scale = Vector2.ONE


func is_counting() -> bool:
	return _active


func _hold_skips() -> bool:
	var key_axis: float = Input.get_axis("ui_left", "ui_right")
	return absf(key_axis) > 0.01


func _emit_skip(touch_index: int, pointer_x: float, from_touch: bool) -> void:
	if not _active:
		return
	cancel()
	skip_requested.emit(touch_index, pointer_x, from_touch)


func _finish() -> void:
	if not _active:
		return
	cancel()
	finished.emit()


func _set_digit(digit: int) -> void:
	if digit == _shown_digit or _label == null:
		return
	_shown_digit = digit
	_label.text = str(digit)
	_pop_digit()


func _pop_digit() -> void:
	if _digit_pill == null:
		return
	_kill_pop()
	_digit_pill.pivot_offset = _digit_pill.size * 0.5
	_digit_pill.scale = Vector2(POP_SCALE, POP_SCALE)
	_pop_tween = create_tween()
	_pop_tween.tween_property(_digit_pill, "scale", Vector2.ONE, POP_SECONDS).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_OUT)


func _kill_pop() -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop_tween = null


func _build() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.28)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Lift the stack so the lane immediately ahead of the car stays readable.
	center.offset_bottom = -180.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 10)
	center.add_child(box)

	_digit_pill = PanelContainer.new()
	_digit_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_digit_pill.add_theme_stylebox_override(&"panel", UITheme.resume_pill())
	_digit_pill.resized.connect(_on_digit_pill_resized)
	box.add_child(_digit_pill)

	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.custom_minimum_size = Vector2(72.0, 72.0)
	_label.add_theme_font_size_override(&"font_size", 72)
	_label.add_theme_color_override(&"font_color", Color("#ffc83d"))
	_label.add_theme_color_override(&"font_outline_color", Color(0.12, 0.06, 0.0, 0.92))
	_label.add_theme_constant_override(&"outline_size", 8)
	_digit_pill.add_child(_label)

	var hint_pill := PanelContainer.new()
	hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_pill.add_theme_stylebox_override(&"panel", UITheme.resume_pill())
	box.add_child(hint_pill)

	_hint = Label.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.text = "HOLD LEFT OR RIGHT"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override(&"font_size", 24)
	_hint.add_theme_color_override(&"font_color", Color("#7aefff"))
	_hint.add_theme_color_override(&"font_outline_color", Color(0.02, 0.04, 0.07, 0.94))
	_hint.add_theme_constant_override(&"outline_size", 6)
	hint_pill.add_child(_hint)


func _on_digit_pill_resized() -> void:
	if _digit_pill == null:
		return
	_digit_pill.pivot_offset = _digit_pill.size * 0.5
