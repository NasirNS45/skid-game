class_name PauseOverlay
extends Control

signal resume_requested
signal settings_requested
signal home_requested

var _resume: Button
var _settings: Button
var _home: Button
var _dim: ColorRect
var _panel: PanelContainer


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func open() -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _home != null:
		_home.disabled = false
	refresh_chrome()
	_resume.grab_focus()


func set_home_enabled(enabled: bool) -> void:
	if _home == null:
		return
	_home.disabled = not enabled


func refresh_chrome() -> void:
	UITheme.cover_overlay_dim(_dim, self)
	UITheme.apply_modal_width(_panel)


func close() -> void:
	if not visible:
		return
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if not event.is_action_pressed(&"ui_cancel"):
		return
	# Android Back is owned by the HUD so a run stays paused instead of resuming.
	if OS.has_feature("mobile"):
		get_viewport().set_input_as_handled()
		return
	resume_requested.emit()
	get_viewport().set_input_as_handled()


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
	box.add_theme_constant_override(&"separation", 12)
	_panel.add_child(box)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 34)
	title.add_theme_color_override(&"font_color", Color("#ffc83d"))
	box.add_child(title)

	_resume = _make_button("RESUME", &"CyanButton")
	_settings = _make_button("SETTINGS", &"GhostButton")
	_home = _make_button("HOME", &"GhostButton")
	box.add_child(_resume)
	box.add_child(_settings)
	box.add_child(_home)
	_resume.pressed.connect(func() -> void:
		resume_requested.emit()
	)
	_settings.pressed.connect(func() -> void:
		settings_requested.emit()
	)
	_home.pressed.connect(func() -> void:
		home_requested.emit()
	)
	_quiet_resume_glow()
	refresh_chrome()
	_lock_focus(_resume, _home, _settings)
	_lock_focus(_settings, _resume, _home)
	_lock_focus(_home, _settings, _resume)


func _make_button(text: String, variation: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, UITheme.TAP_HERO)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.theme_type_variation = variation
	button.add_theme_font_size_override(&"font_size", 24)
	UIEffects.attach_button_juice(button)
	return button


func _quiet_resume_glow() -> void:
	for state: StringName in [&"hover", &"focus"]:
		var style := _resume.get_theme_stylebox(state)
		if not (style is StyleBoxFlat):
			continue
		var flat := style.duplicate() as StyleBoxFlat
		flat.shadow_size = 4
		flat.shadow_color = Color(0.35, 0.95, 1.0, 0.28)
		_resume.add_theme_stylebox_override(state, flat)


func _lock_focus(control: Control, top: Control, bottom: Control) -> void:
	control.focus_neighbor_top = top.get_path()
	control.focus_neighbor_bottom = bottom.get_path()
	control.focus_neighbor_left = NodePath("")
	control.focus_neighbor_right = NodePath("")
