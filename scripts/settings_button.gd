class_name SettingsButton
extends Control

signal pressed


func _ready() -> void:
	custom_minimum_size = Vector2(68, 68)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	pivot_offset = size * 0.5
	resized.connect(func() -> void:
		pivot_offset = size * 0.5
	)


func _gui_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _is_release(event):
		UIEffects.release(self)
		return
	if not _is_press(event):
		return
	UIEffects.press(self)
	AudioManager.play_ui_tap()
	pressed.emit()
	accept_event()


func _is_press(event: InputEvent) -> bool:
	if _uses_touch_only() and event is InputEventMouseButton:
		return false
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		return mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_pressed(&"ui_accept")


func _is_release(event: InputEvent) -> bool:
	if _uses_touch_only() and event is InputEventMouseButton:
		return false
	if event is InputEventScreenTouch:
		return not (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		return not mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_released(&"ui_accept")


func _uses_touch_only() -> bool:
	return bool(ProjectSettings.get_setting(
		"input_devices/pointing/emulate_touch_from_mouse",
		false
	))


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.38
	draw_circle(center + Vector2(0, 4), radius, Color(0.03, 0.04, 0.07, 1.0))
	draw_circle(center + Vector2(0, -1), radius, Color(0.16, 0.20, 0.28, 1.0))
	var ink := Color(0.93, 0.97, 1.0, 1.0)
	var hub := center + Vector2(0, -2)
	for i in 8:
		var dir := Vector2.from_angle(TAU * float(i) / 8.0)
		draw_line(hub + dir * 12.0, hub + dir * 18.0, ink, 4.0, true)
	draw_circle(hub, 11.0, ink)
	draw_circle(hub, 5.0, Color(0.16, 0.20, 0.28, 1.0))
