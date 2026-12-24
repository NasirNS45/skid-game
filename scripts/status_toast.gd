class_name StatusToast
extends Control

## Short non-blocking message for ad and billing failures.

const SHOW_SECONDS := 1.8
const FADE_SECONDS := 0.18

var _label: Label
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 20
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -280.0
	offset_right = 280.0
	offset_top = -160.0
	offset_bottom = -96.0
	_build()


func show_message(text: String) -> void:
	if text.is_empty():
		return
	_label.text = text
	visible = true
	modulate.a = 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)
	_tween.tween_interval(SHOW_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(_hide)


func _hide() -> void:
	visible = false
	modulate.a = 1.0
	_tween = null


func _build() -> void:
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override(&"font_size", 18)
	_label.add_theme_color_override(&"font_color", Color("#e8fbff"))
	add_child(_label)


func _draw() -> void:
	UITheme.fill_round_rect(self, Rect2(Vector2.ZERO, size), 14.0, Color(0.05, 0.08, 0.14, 0.92))
