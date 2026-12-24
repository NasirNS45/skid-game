class_name SpeedLines
extends Control

const LINE_COUNT := 16
const FADE_IN_SCALE := 1.02
const FADE_FULL_SCALE := 1.15

var _alpha: float = 0.0
var _target: float = 0.0
var _scroll: float = 0.0
var _seeds: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in LINE_COUNT:
		_seeds.append(randf())
	EventBus.speed_scale_changed.connect(_on_speed_scale_changed)
	EventBus.run_started.connect(_on_run_started)


func reset_for_run() -> void:
	_alpha = 0.0
	_target = 0.0
	visible = false
	queue_redraw()


func _on_run_started() -> void:
	reset_for_run()


func _on_speed_scale_changed(scale: float) -> void:
	_target = clampf(inverse_lerp(FADE_IN_SCALE, FADE_FULL_SCALE, scale), 0.0, 1.0)


func _process(delta: float) -> void:
	_alpha = lerpf(_alpha, _target, 4.0 * delta)
	if _alpha <= 0.02 and _target <= 0.02:
		_alpha = 0.0
		visible = false
		return
	visible = true
	_scroll = fposmod(_scroll + delta * lerpf(0.55, 1.35, _alpha), 1.0)
	queue_redraw()


func _draw() -> void:
	var view := size
	if view.x < 2.0 or view.y < 2.0:
		return
	var margin: float = view.x * 0.28
	for i in _seeds.size():
		var seed: float = _seeds[i]
		var x: float = seed * margin
		if i % 2 == 1:
			x = view.x - x
		var length: float = lerpf(48.0, 150.0, _alpha) * lerpf(0.7, 1.15, seed)
		var y: float = fposmod(seed * view.y + _scroll * (view.y + length), view.y + length) - length
		var color := Color(0.75, 0.95, 1.0, 0.28 * _alpha)
		draw_line(Vector2(x, y), Vector2(x, y + length), color, 2.0)
