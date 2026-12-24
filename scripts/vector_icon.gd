class_name VectorIcon
extends Control

enum Kind { TROPHY, COIN }

@export var kind: Kind = Kind.TROPHY


func _ready() -> void:
	custom_minimum_size = Vector2(40, 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if kind == Kind.TROPHY:
		_draw_trophy()
		return
	_draw_coin()


func _draw_trophy() -> void:
	var center := size * 0.5
	var gold := Color("#ffc83d")
	var deep := Color("#b86a08")
	var shine := Color("#fff0b0")
	draw_rect(Rect2(center.x - 11, size.y - 8, 22, 5), deep, true)
	draw_rect(Rect2(center.x - 6, size.y - 15, 12, 7), gold, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-12, -14),
		center + Vector2(-14, 1),
		center + Vector2(-7, 8),
		center + Vector2(7, 8),
		center + Vector2(14, 1),
		center + Vector2(12, -14),
	]), gold)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-7, -12),
		center + Vector2(-8, -1),
		center + Vector2(-3, 4),
		center + Vector2(5, 3),
		center + Vector2(7, -2),
		center + Vector2(6, -12),
	]), shine)
	draw_arc(center + Vector2(-13, -6), 6.0, PI * 0.45, PI * 1.45, 8, deep, 2.5, true)
	draw_arc(center + Vector2(13, -6), 6.0, -PI * 0.45, PI * 0.55, 8, deep, 2.5, true)


func _draw_coin() -> void:
	var center := size * 0.5
	draw_set_transform(center + Vector2(1.5, 3.0), 0.0, Vector2(1, 0.78))
	draw_circle(Vector2.ZERO, 13.0, Color("#8a4e08"))
	draw_set_transform(center, 0.0, Vector2(1, 0.78))
	draw_circle(Vector2.ZERO, 13.0, Color("#ffc83d"))
	draw_arc(Vector2.ZERO, 11.0, 0.4, PI - 0.2, 16, Color("#fff3b0"), 2.0, true)
	draw_set_transform(center + Vector2(-2.0, -3.0), 0.0, Vector2(1, 0.62))
	draw_circle(Vector2.ZERO, 6.0, Color(1, 0.95, 0.7, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
