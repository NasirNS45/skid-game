class_name SplashFade
extends Control

## Full-screen branded cover that dissolves into the live lobby road.

const FADE_SECONDS := 0.7
const BG := Color("#0A0F18")
const LOGO_PATH := "res://assets/splash/arcade_drift_logo.png"

var _fade_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.color = BG
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fill)
	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(LOGO_PATH):
		logo.texture = load(LOGO_PATH) as Texture2D
	add_child(logo)


func play() -> void:
	visible = true
	modulate.a = 1.0
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_fade_tween.tween_callback(_finish)


func skip() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_finish()


func _finish() -> void:
	visible = false
	modulate.a = 1.0
