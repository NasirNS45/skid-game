class_name CenterDashes
extends Node2D

const DASH_LENGTH := 16.0
const GAP_LENGTH := 16.0

var _points: PackedVector2Array = PackedVector2Array()
var _dash_from: PackedVector2Array = PackedVector2Array()
var _dash_to: PackedVector2Array = PackedVector2Array()
var _color: Color = Color(0.98, 0.96, 0.9, 0.95)
var _accent: Color = Color(0.2, 0.95, 1.0, 0.28)


func set_centerline(points: PackedVector2Array, color: Color) -> void:
	# Packed arrays are shared by assignment. Keep an independent copy so recenter
	# can shift the dash cache without moving the live centerline a second time.
	_points = points.duplicate()
	_color = color
	_rebuild_dashes()
	queue_redraw()


func set_color(color: Color) -> void:
	if _color.is_equal_approx(color):
		return
	_color = color
	queue_redraw()


func set_accent(color: Color) -> void:
	var next := color
	next.a = 0.28
	if _accent.is_equal_approx(next):
		return
	_accent = next
	queue_redraw()


func shift_by(delta: Vector2) -> void:
	for i in _points.size():
		_points[i] = _points[i] + delta
	for i in _dash_from.size():
		_dash_from[i] = _dash_from[i] + delta
		_dash_to[i] = _dash_to[i] + delta
	queue_redraw()


func _draw() -> void:
	for i in _dash_from.size():
		draw_line(_dash_from[i], _dash_to[i], _accent, 9.0, false)
		draw_line(_dash_from[i], _dash_to[i], _color, 5.0, true)


func _rebuild_dashes() -> void:
	_dash_from.clear()
	_dash_to.clear()
	if _points.size() < 2:
		return
	var drawing: bool = true
	var carry: float = 0.0
	for i in range(_points.size() - 1):
		var start: Vector2 = _points[i]
		var finish: Vector2 = _points[i + 1]
		var segment: Vector2 = finish - start
		var length: float = segment.length()
		if length < 0.001:
			continue
		var direction: Vector2 = segment / length
		var traveled: float = 0.0
		while traveled < length:
			var span: float = DASH_LENGTH if drawing else GAP_LENGTH
			var room: float = span - carry
			var step: float = minf(room, length - traveled)
			if drawing and step > 0.4:
				_dash_from.append(start + direction * traveled)
				_dash_to.append(start + direction * (traveled + step))
			traveled += step
			carry += step
			if carry >= span - 0.05:
				carry = 0.0
				drawing = not drawing
