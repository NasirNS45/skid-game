class_name FloatingText
extends Node2D

signal finished

const LIFE_SECONDS := 0.7
const RISE := 78.0

@onready var _label: Label = $Label

var _age: float = 0.0
var _playing: bool = false


func show_message(text: String) -> void:
	if _label == null:
		_label = get_node_or_null("Label") as Label
	if _label != null:
		_label.text = text
		_label.modulate.a = 1.0
	_age = 0.0
	_playing = true
	visible = true
	set_process(true)


func sleep() -> void:
	_playing = false
	_age = 0.0
	visible = false
	set_process(false)
	if _label != null:
		_label.modulate.a = 1.0


func shift_by(delta: Vector2) -> void:
	position += delta


func _process(delta: float) -> void:
	if not _playing:
		return
	_age += delta
	position.y -= (RISE / LIFE_SECONDS) * delta
	var fade: float = clampf(_age / LIFE_SECONDS, 0.0, 1.0)
	_label.modulate.a = 1.0 - fade
	if _age >= LIFE_SECONDS:
		_playing = false
		finished.emit()


class ScreenCallout extends Control:
	var _title: Label
	var _points: Label
	var _age: float = 0.0
	var _fading: bool = false
	var _chip_gold: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override(&"separation", 0)
		add_child(box)
		_title = _make_label(28, Color(0.85, 0.97, 1.0, 1.0))
		_points = _make_label(20, Color(1.0, 0.84, 0.28, 1.0))
		box.add_child(_title)
		box.add_child(_points)

	func hold_lines(title: String, points: String) -> void:
		hold_drift(title if points.is_empty() else "%s  %s" % [title, points], 1)


	func hold_drift(text: String, tier: int) -> void:
		_fading = false
		_chip_gold = true
		visible = true
		modulate.a = 1.0
		var clamped_tier := clampi(tier, 1, 4)
		var title_size := 24 + clamped_tier * 3
		_title.text = text
		_title.add_theme_font_size_override(&"font_size", title_size)
		_title.add_theme_color_override(&"font_color", Color(1.0, 0.92, 0.45, 1.0))
		_points.visible = false
		scale = Vector2.ONE * (0.94 + float(clamped_tier) * 0.06)
		pivot_offset = size * 0.5
		queue_redraw()

	func flash(text: String) -> void:
		_fading = true
		_chip_gold = true
		_age = 0.0
		visible = true
		modulate.a = 1.0
		_title.text = text
		_title.add_theme_color_override(&"font_color", Color(1.0, 0.92, 0.45, 1.0))
		_points.visible = false
		queue_redraw()

	func hide_callout() -> void:
		_fading = false
		visible = false
		modulate.a = 1.0
		scale = Vector2.ONE

	func _process(delta: float) -> void:
		if not _fading:
			return
		_age += delta
		modulate.a = 1.0 - clampf(_age / FloatingText.LIFE_SECONDS, 0.0, 1.0)
		if _age >= FloatingText.LIFE_SECONDS:
			hide_callout()

	func _draw() -> void:
		if _title == null or size.x < 8.0:
			return
		var text_w := maxf(_title.size.x, _points.size.x if _points.visible else 0.0)
		var width := clampf(text_w + 36.0, 168.0, size.x - 8.0)
		var rect := Rect2((size.x - width) * 0.5, 2.0, width, maxf(size.y - 4.0, 24.0))
		var rim := Color(1.0, 0.78, 0.28, 0.92) if _chip_gold else Color(0.35, 0.95, 1.0, 0.88)
		UITheme.fill_round_rect(self, rect.grow(2.0), 14.0, rim)
		UITheme.fill_round_rect(self, rect, 12.0, Color(0.035, 0.05, 0.09, 0.9))

	func _make_label(font_size: int, color: Color) -> Label:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", font_size)
		label.add_theme_color_override(&"font_color", color)
		label.add_theme_constant_override(&"outline_size", 6)
		label.add_theme_color_override(&"font_outline_color", Color(0.02, 0.04, 0.08, 0.92))
		return label
