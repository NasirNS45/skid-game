class_name RoadGrid
extends Node2D

const CELL := 80.0
const VIEW_MARGIN := 1.35
const PATCH_SCALE := 3.0
const PATCH_REBUILD_RATIO := 0.5

var _camera: Camera2D
var _shift: Vector2 = Vector2.ZERO
var _color: Color = Color(0.2, 0.95, 1.0, 0.16)
var _patch_rect: Rect2 = Rect2()
var _patch_ready: bool = false


func bind_camera(camera: Camera2D) -> void:
	_camera = camera
	_patch_ready = false


func add_shift(delta: Vector2) -> void:
	_shift += delta
	if not _patch_ready:
		return
	# Slide the cached lines with the world so a recenter does not retessellate the grid.
	position += delta
	_patch_rect.position += delta


func reset_shift() -> void:
	_shift = Vector2.ZERO
	position = Vector2.ZERO
	_patch_ready = false
	queue_redraw()


func set_line_color(color: Color) -> void:
	if _patch_ready and _color.is_equal_approx(color):
		return
	_color = color
	_patch_ready = false
	position = Vector2.ZERO
	queue_redraw()


func _process(_delta: float) -> void:
	if _camera == null or _patch_covers_camera():
		return
	position = Vector2.ZERO
	queue_redraw()


func _patch_covers_camera() -> bool:
	if not _patch_ready or _camera == null:
		return false
	var cam := _camera.global_position
	var center := _patch_rect.get_center()
	var reach := _patch_rect.size * PATCH_REBUILD_RATIO * 0.5
	return absf(cam.x - center.x) <= reach.x and absf(cam.y - center.y) <= reach.y


func _draw() -> void:
	if _camera == null:
		return
	var view := get_viewport().get_visible_rect().size
	if view.x < 2.0 or view.y < 2.0:
		return
	var zoom := _camera.zoom
	var zoom_x := zoom.x if zoom.x > 0.01 else 1.0
	var zoom_y := zoom.y if zoom.y > 0.01 else 1.0
	var half := Vector2(view.x / zoom_x, view.y / zoom_y) * 0.5 * VIEW_MARGIN * PATCH_SCALE
	var cam := _camera.global_position
	var left := cam.x - half.x
	var right := cam.x + half.x
	var top := cam.y - half.y
	var bottom := cam.y + half.y
	_patch_rect = Rect2(cam - half, half * 2.0)
	_patch_ready = true
	var ink := _color
	ink.a *= 0.62
	var x: float = _shift.x + floorf((left - _shift.x) / CELL) * CELL
	while x <= right:
		draw_line(Vector2(x, top), Vector2(x, bottom), ink, 1.5, false)
		x += CELL
	var y: float = _shift.y + floorf((top - _shift.y) / CELL) * CELL
	while y <= bottom:
		draw_line(Vector2(left, y), Vector2(right, y), ink, 1.5, false)
		y += CELL
