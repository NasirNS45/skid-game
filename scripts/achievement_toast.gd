class_name AchievementToast
extends Control

## Queues unlock banners without blocking steering or the top HUD pills.

const SHOW_SECONDS := 2.2
const FADE_SECONDS := 0.22

var _queue: Array[Dictionary] = []
var _showing: bool = false
var _title: Label
var _reward: Label
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 6
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -240.0
	offset_right = 240.0
	offset_top = 84.0
	offset_bottom = 128.0
	_build()


func enqueue(id: String, title: String, reward_coins: int) -> void:
	if id.is_empty() or title.is_empty():
		return
	_queue.append({
		"id": id,
		"title": title,
		"reward_coins": reward_coins,
	})
	if _showing:
		return
	_show_next()


func clear_queue() -> void:
	_queue.clear()
	_showing = false
	visible = false
	modulate.a = 1.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _show_next() -> void:
	if _queue.is_empty():
		_showing = false
		visible = false
		return
	_showing = true
	var item: Dictionary = _queue.pop_front()
	_title.text = str(item.get("title", "ACHIEVEMENT"))
	var coins := int(item.get("reward_coins", 0))
	_reward.text = "UNLOCKED  ·  Open Achievements to claim +%s" % UITheme.format_coins(coins)
	visible = true
	modulate.a = 0.0
	queue_redraw()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)
	_tween.tween_interval(SHOW_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(_show_next)


func _draw() -> void:
	UITheme.fill_round_rect(self, Rect2(Vector2.ZERO, size), 16.0, Color(0.05, 0.08, 0.14, 0.92))
	UITheme.fill_round_rect(
		self,
		Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0)),
		14.0,
		Color(0.08, 0.14, 0.22, 0.94)
	)


func _build() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 0)
	add_child(box)
	var caption := _make_label("ACHIEVEMENT UNLOCKED", 13, Color(0.72, 0.92, 1.0, 1.0))
	box.add_child(caption)
	_title = _make_label("LONG SLIDE", 20, Color(1.0, 0.92, 0.45, 1.0))
	box.add_child(_title)
	_reward = _make_label("CLAIM  +0", 14, Color("#ffc83d"))
	box.add_child(_reward)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label
