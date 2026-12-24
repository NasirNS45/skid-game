class_name SettingsOverlay
extends Control

signal closed
signal tutorial_replay_requested
signal reset_requested

var _sound: CheckButton
var _haptics: CheckButton
var _music: HSlider
var _sfx: HSlider
var _replay: Button
var _reset: Button
var _restore: Button
var _privacy: Button
var _privacy_options: Button
var _reset_armed: bool = false
var _close: Button
var _dim: ColorRect
var _panel: PanelContainer
var _privacy_sheet: Control
var _privacy_open: bool = false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func open() -> void:
	_sync_from_save()
	_disarm_reset()
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	refresh_chrome()
	_sound.grab_focus()


func refresh_chrome() -> void:
	UITheme.cover_overlay_dim(_dim, self)
	UITheme.apply_modal_width(_panel)


func close() -> void:
	if not visible:
		return
	_hide_privacy_sheet()
	_disarm_reset()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _privacy_open:
		_hide_privacy_sheet()
		get_viewport().set_input_as_handled()
		return
	close()
	get_viewport().set_input_as_handled()


func _on_sound_toggled(enabled: bool) -> void:
	if enabled:
		SaveManager.set_sfx_enabled(true)
		AudioManager.play_ui_tap()
		return
	AudioManager.play_ui_tap()
	SaveManager.set_sfx_enabled(false)


func _on_haptics_toggled(enabled: bool) -> void:
	SaveManager.set_haptics_enabled(enabled)


func _on_music_changed(value: float) -> void:
	SaveManager.set_music_volume(value)


func _on_sfx_changed(value: float) -> void:
	SaveManager.set_sfx_volume(value)


func _on_replay_pressed() -> void:
	SaveManager.request_tutorial_replay()
	tutorial_replay_requested.emit()
	close()


func _on_restore_pressed() -> void:
	AdManager.restore_purchases()


func _on_privacy_pressed() -> void:
	if not LegalLinks.PRIVACY_POLICY_URL.is_empty():
		OS.shell_open(LegalLinks.PRIVACY_POLICY_URL)
		return
	_show_privacy_sheet()


func _on_privacy_options_pressed() -> void:
	AdManager.show_privacy_options()


func _build_privacy_sheet() -> void:
	_privacy_sheet = Control.new()
	_privacy_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_privacy_sheet.visible = false
	_privacy_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_privacy_sheet.z_index = 4
	add_child(_privacy_sheet)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = UITheme.OVERLAY_DIM
	_privacy_sheet.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_privacy_sheet.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	panel.add_theme_stylebox_override(&"panel", UITheme.glass_panel())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	panel.add_child(box)
	box.add_child(_make_label("PRIVACY", 30, Color("#ffc83d")))
	var body := _make_body(
		"Skid stores progress on this device. Ads may use a device advertising ID after you grant consent where required. Remove Ads is a one-time Play purchase that skips forced interstitial ads; optional rewarded ads remain. Resetting the game clears local progress and restores the purchase from Google Play."
	)
	box.add_child(body)
	var back := Button.new()
	back.text = "CLOSE"
	back.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	back.theme_type_variation = &"GhostButton"
	back.add_theme_font_size_override(&"font_size", 22)
	UIEffects.attach_button_juice(back)
	back.pressed.connect(_hide_privacy_sheet)
	box.add_child(back)


func _show_privacy_sheet() -> void:
	if _privacy_sheet == null:
		return
	_privacy_open = true
	_privacy_sheet.visible = true


func _hide_privacy_sheet() -> void:
	_privacy_open = false
	if _privacy_sheet != null:
		_privacy_sheet.visible = false


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset.text = "CONFIRM RESET"
		return
	reset_requested.emit()


func _disarm_reset() -> void:
	_reset_armed = false
	if _reset != null:
		_reset.text = "RESET GAME"


func _sync_from_save() -> void:
	_sound.set_pressed_no_signal(SaveManager.sfx_enabled)
	_haptics.set_pressed_no_signal(SaveManager.haptics_enabled)
	_music.set_value_no_signal(SaveManager.music_volume)
	_sfx.set_value_no_signal(SaveManager.sfx_volume)


func _build() -> void:
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.color = UITheme.OVERLAY_DIM
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(655, 0)
	_panel.add_theme_stylebox_override(&"panel", UITheme.glass_panel())
	center.add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	_panel.add_child(box)

	var title := _make_label("SETTINGS", 34, Color("#ffc83d"))
	box.add_child(title)

	_sound = _make_toggle("Sound")
	_haptics = _make_toggle("Haptics")
	_music = _make_slider()
	_sfx = _make_slider()
	box.add_child(_sound)
	box.add_child(_make_slider_row("Music", _music))
	box.add_child(_make_slider_row("SFX", _sfx))
	box.add_child(_haptics)
	_sync_from_save()
	_sound.toggled.connect(_on_sound_toggled)
	_haptics.toggled.connect(_on_haptics_toggled)
	_haptics.button_down.connect(AudioManager.play_ui_tap)
	_music.value_changed.connect(_on_music_changed)
	_sfx.value_changed.connect(_on_sfx_changed)

	var tip_block := VBoxContainer.new()
	tip_block.add_theme_constant_override(&"separation", 4)
	tip_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tip_block)
	var tip_title := _make_label("HOW TO DRIFT", 22, Color("#7aefff"))
	tip_block.add_child(tip_title)
	var tip := DriftTip.new()
	tip_block.add_child(tip)
	tip.custom_minimum_size = Vector2(0, 88)
	tip_block.add_child(_make_body("Hold either side of the screen to drift."))
	tip_block.add_child(_make_body("Graze the edge for combos. Don't hit the barrier."))

	_replay = Button.new()
	_replay.text = "REPLAY TUTORIAL"
	_replay.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	_replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_replay.theme_type_variation = &"CyanButton"
	_replay.add_theme_font_size_override(&"font_size", 22)
	UIEffects.attach_button_juice(_replay)
	_replay.pressed.connect(_on_replay_pressed)
	box.add_child(_replay)

	var ads_note := _make_body(LegalLinks.REMOVE_ADS_DISCLOSURE)
	ads_note.add_theme_font_size_override(&"font_size", 16)
	box.add_child(ads_note)

	_restore = Button.new()
	_restore.text = "RESTORE PURCHASES"
	_restore.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	_restore.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restore.theme_type_variation = &"GhostButton"
	_restore.add_theme_font_size_override(&"font_size", 20)
	UIEffects.attach_button_juice(_restore)
	_restore.pressed.connect(_on_restore_pressed)
	box.add_child(_restore)

	_privacy = Button.new()
	_privacy.text = "PRIVACY POLICY"
	_privacy.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	_privacy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_privacy.theme_type_variation = &"GhostButton"
	_privacy.add_theme_font_size_override(&"font_size", 20)
	UIEffects.attach_button_juice(_privacy)
	_privacy.pressed.connect(_on_privacy_pressed)
	box.add_child(_privacy)

	_privacy_options = Button.new()
	_privacy_options.text = "PRIVACY OPTIONS"
	_privacy_options.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	_privacy_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_privacy_options.theme_type_variation = &"GhostButton"
	_privacy_options.add_theme_font_size_override(&"font_size", 20)
	UIEffects.attach_button_juice(_privacy_options)
	_privacy_options.pressed.connect(_on_privacy_options_pressed)
	box.add_child(_privacy_options)

	_reset = Button.new()
	_reset.text = "RESET GAME"
	_reset.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset.theme_type_variation = &"GhostButton"
	_reset.add_theme_font_size_override(&"font_size", 22)
	UIEffects.attach_button_juice(_reset)
	_reset.pressed.connect(_on_reset_pressed)
	box.add_child(_reset)

	_close = Button.new()
	_close.text = "CLOSE"
	_close.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close.theme_type_variation = &"GhostButton"
	_close.add_theme_font_size_override(&"font_size", 24)
	UIEffects.attach_button_juice(_close)
	_close.pressed.connect(close)
	box.add_child(_close)
	_build_privacy_sheet()
	refresh_chrome()

	_lock_focus(_sound, _close, _music)
	_lock_slider_focus(_music, _sound, _sfx)
	_lock_slider_focus(_sfx, _music, _haptics)
	_lock_focus(_haptics, _sfx, _replay)
	_lock_focus(_replay, _haptics, _restore)
	_lock_focus(_restore, _replay, _privacy)
	_lock_focus(_privacy, _restore, _privacy_options)
	_lock_focus(_privacy_options, _privacy, _reset)
	_lock_focus(_reset, _privacy_options, _close)
	_lock_focus(_close, _reset, _sound)


func _make_slider_row(caption: String, slider: HSlider) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := _make_label(caption, 22, UITheme.TEXT_LIGHT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size = Vector2(92, UITheme.TAP_MIN)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.add_child(slider)
	return row


func _make_slider() -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, UITheme.TAP_MIN)
	slider.focus_mode = Control.FOCUS_ALL
	slider.scrollable = false
	_style_slider(slider)
	return slider


func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.12, 0.16, 0.24, 0.95)
	track.set_corner_radius_all(6)
	track.content_margin_top = 8.0
	track.content_margin_bottom = 8.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ffc83d")
	fill.set_corner_radius_all(6)
	slider.add_theme_stylebox_override(&"slider", track)
	slider.add_theme_stylebox_override(&"grabber_area", fill)
	slider.add_theme_stylebox_override(&"grabber_area_highlight", fill)


func _make_toggle(text: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = text
	toggle.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.focus_mode = Control.FOCUS_ALL
	toggle.add_theme_font_size_override(&"font_size", 24)
	toggle.add_theme_color_override(&"font_color", UITheme.TEXT_LIGHT)
	toggle.add_theme_color_override(&"font_hover_color", UITheme.TEXT_LIGHT)
	toggle.add_theme_color_override(&"font_pressed_color", Color("#ffd56a"))
	toggle.add_theme_color_override(&"font_focus_color", Color("#ffd56a"))
	UITheme.style_check_button(toggle)
	return toggle


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label


func _make_body(text: String) -> Label:
	var label := _make_label(text, 20, Color(0.75, 0.86, 0.95, 1.0))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _lock_focus(control: Control, above: Control, below: Control) -> void:
	control.focus_neighbor_top = above.get_path()
	control.focus_neighbor_bottom = below.get_path()
	control.focus_neighbor_left = control.get_path()
	control.focus_neighbor_right = control.get_path()


func _lock_slider_focus(control: Control, above: Control, below: Control) -> void:
	control.focus_neighbor_top = above.get_path()
	control.focus_neighbor_bottom = below.get_path()


class DriftTip extends Control:
	func _ready() -> void:
		custom_minimum_size = Vector2(0, 112)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var road := Rect2(size.x * 0.28, 8.0, size.x * 0.44, size.y - 16.0)
		draw_rect(road, Color(0.05, 0.07, 0.11, 1.0), true)
		draw_rect(road, Color(0.2, 0.95, 1.0, 0.85), false, 3.0)
		var mid_x := road.position.x + road.size.x * 0.5
		var dash_y := road.position.y + 10.0
		while dash_y < road.end.y - 8.0:
			draw_line(
				Vector2(mid_x, dash_y),
				Vector2(mid_x, dash_y + 10.0),
				Color(0.95, 0.95, 0.9, 0.8),
				3.0,
				true
			)
			dash_y += 22.0
		var car := road.position + Vector2(road.size.x * 0.5, road.size.y * 0.62)
		draw_colored_polygon(PackedVector2Array([
			car + Vector2(0, -16),
			car + Vector2(12, 14),
			car + Vector2(-12, 14),
		]), Color(1.0, 0.84, 0.28, 1.0))
		_arrow(Vector2(road.position.x - 36.0, car.y), true)
		_arrow(Vector2(road.end.x + 36.0, car.y), false)

	func _arrow(origin: Vector2, points_left: bool) -> void:
		var dir := -1.0 if points_left else 1.0
		var tip := origin + Vector2(dir * 18.0, 0.0)
		var tail := origin + Vector2(-dir * 16.0, 0.0)
		var ink := Color(0.93, 0.97, 1.0, 1.0)
		draw_line(tail, tip, ink, 4.0, true)
		draw_colored_polygon(PackedVector2Array([
			tip,
			tip + Vector2(-dir * 10.0, -8.0),
			tip + Vector2(-dir * 10.0, 8.0),
		]), ink)
