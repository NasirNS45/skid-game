class_name MultiplierBadge
extends Control

var _multiplier: int = 1
var _ratio: float = 1.0
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_bottom = -14.0
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 30)
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_outline_color", Color(0.15, 0.02, 0.12, 0.9))
	add_child(_label)


func set_multiplier(value: int) -> void:
	_multiplier = value
	if value <= 1:
		_ratio = 0.0
		visible = false
		queue_redraw()
		return
	if _ratio <= 0.0:
		_ratio = 1.0
	visible = true
	_label.text = "x%d" % value
	_label.add_theme_color_override(&"font_color", _tier_color())
	queue_redraw()


func set_ratio(ratio: float) -> void:
	_ratio = clampf(ratio, 0.0, 1.0)
	if _multiplier <= 1 or _ratio <= 0.0:
		visible = false
		queue_redraw()
		return
	visible = true
	queue_redraw()


func _draw() -> void:
	if size.x < 8.0:
		return
	var glow := _tier_color()
	var outer := Rect2(Vector2.ZERO, size).grow(3.0)
	UITheme.fill_round_rect(self, outer, 22.0, Color(glow.r, glow.g, glow.b, 0.9))
	var face := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	UITheme.fill_round_rect(self, face, 18.0, Color(0.04, 0.05, 0.09, 0.94))
	var track := Rect2(Vector2(12, size.y - 14), Vector2(size.x - 24, 8))
	UITheme.fill_round_rect(self, track, 4.0, Color(1, 1, 1, 0.14))
	var fill := track
	fill.size.x = track.size.x * _ratio
	UITheme.fill_round_rect(self, fill, 4.0, glow)


func _tier_color() -> Color:
	if _multiplier >= 4:
		return Color(1.0, 0.96, 0.75)
	if _multiplier == 3:
		return Color(1.0, 0.78, 0.25)
	return Color(1.0, 0.45, 0.85)
