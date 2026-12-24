class_name AchievementsModal
extends Control

signal closed

var _dim: ColorRect
var _panel: PanelContainer
var _rank_label: Label
var _xp_label: Label
var _rank_bar: ProgressBar
var _list: VBoxContainer
var _close: Button
var _rows: Dictionary = {}


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 8
	_build()
	AchievementsManager.progress_changed.connect(_on_progress_changed)
	AchievementsManager.achievement_claimed.connect(_on_claimed)
	EventBus.rank_changed.connect(_on_rank_changed)


func open() -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	refresh_chrome()
	_refresh()
	var claim_button := _first_claim_button()
	if claim_button != null:
		claim_button.grab_focus()
		return
	_close.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()


func refresh_chrome() -> void:
	UITheme.cover_overlay_dim(_dim, self)
	UITheme.apply_modal_width(_panel)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if not event.is_action_pressed(&"ui_cancel"):
		return
	close()
	get_viewport().set_input_as_handled()


func _on_progress_changed() -> void:
	if visible:
		_refresh()


func _on_claimed(_id: String, _coins: int, _xp: int) -> void:
	if visible:
		_refresh()


func _on_rank_changed() -> void:
	if visible:
		_refresh_rank()


func _on_claim_pressed(id: String) -> void:
	if AdManager.is_busy():
		return
	AchievementsManager.claim(id)
	_refresh()


func _refresh() -> void:
	if _rank_label == null:
		return
	_refresh_rank()
	for entry: Dictionary in AchievementsManager.catalog():
		var id := str(entry.get("id", ""))
		_paint_row(id)


func _refresh_rank() -> void:
	var current := SaveManager.rank_name().to_upper()
	var nxt := SaveManager.rank_next_name()
	if nxt.is_empty():
		_rank_label.text = current
		_xp_label.text = "%d XP" % SaveManager.driver_xp
	else:
		_rank_label.text = "%s  →  %s" % [current, nxt.to_upper()]
		_xp_label.text = "%d / %d XP" % [SaveManager.driver_xp, SaveManager.rank_next_xp()]
	_rank_bar.max_value = 1.0
	_rank_bar.value = SaveManager.rank_ratio()


func _paint_row(id: String) -> void:
	if not _rows.has(id):
		return
	var row: Dictionary = _rows[id]
	var title: Label = row["title"] as Label
	var detail: Label = row["detail"] as Label
	var bar: ProgressBar = row["bar"] as ProgressBar
	var claim: Button = row["claim"] as Button
	var state := AchievementsManager.milestone_state(id)
	var progress := AchievementsManager.progress_of(id)
	var target := AchievementsManager.target_of(id)
	title.text = AchievementsManager.title_of(id)
	detail.text = "%s  ·  %d / %d" % [AchievementsManager.description_of(id), progress, target]
	bar.max_value = float(target)
	bar.value = float(progress)
	_style_progress_bar(bar, state == AchievementsManager.MilestoneState.LOCKED)
	claim.visible = state == AchievementsManager.MilestoneState.CLAIMABLE
	claim.disabled = state != AchievementsManager.MilestoneState.CLAIMABLE or AdManager.is_busy()
	if state == AchievementsManager.MilestoneState.CLAIMED:
		claim.visible = false
		detail.text = "%s  ·  CLAIMED" % AchievementsManager.description_of(id)
	elif state == AchievementsManager.MilestoneState.LOCKED:
		claim.visible = false
	else:
		claim.text = "CLAIM  +%s" % UITheme.format_coins(AchievementsManager.reward_coins_of(id))
	_style_row(row["panel"] as PanelContainer, state)


func _first_claim_button() -> Button:
	for entry: Dictionary in AchievementsManager.catalog():
		var id := str(entry.get("id", ""))
		if not _rows.has(id):
			continue
		var claim: Button = _rows[id]["claim"] as Button
		if claim.visible and not claim.disabled:
			return claim
	return null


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
	var panel_style := UITheme.glass_panel()
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	_panel.add_theme_stylebox_override(&"panel", panel_style)
	center.add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	_panel.add_child(box)

	var title := _make_label("ACHIEVEMENTS", 32, Color("#ffc83d"))
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(title)

	_rank_label = _make_label("ROOKIE", 18, Color("#9af6ff"))
	box.add_child(_rank_label)
	_xp_label = _make_label("0 / 150 XP", 16, Color(0.72, 0.84, 0.92, 1.0))
	box.add_child(_xp_label)
	_rank_bar = ProgressBar.new()
	_rank_bar.custom_minimum_size = Vector2(0, 12)
	_rank_bar.max_value = 1.0
	_rank_bar.step = 0.001
	_rank_bar.show_percentage = false
	UITheme.style_progress(_rank_bar)
	var rank_bar_pad := MarginContainer.new()
	rank_bar_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_bar_pad.add_theme_constant_override(&"margin_bottom", 4)
	rank_bar_pad.add_child(_rank_bar)
	box.add_child(rank_bar_pad)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	var list_pad := MarginContainer.new()
	list_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_pad.add_theme_constant_override(&"margin_bottom", 16)
	scroll.add_child(list_pad)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 6)
	list_pad.add_child(_list)

	for entry: Dictionary in AchievementsManager.catalog():
		_list.add_child(_make_row(str(entry.get("id", ""))))

	_close = Button.new()
	_close.text = "CLOSE"
	_close.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close.theme_type_variation = &"GhostButton"
	_close.add_theme_font_size_override(&"font_size", 22)
	UIEffects.attach_button_juice(_close)
	_close.pressed.connect(close)
	box.add_child(_close)
	refresh_chrome()
	_wire_focus()


func _make_row(id: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	panel.add_child(box)
	var title := _make_label(AchievementsManager.title_of(id), 18, Color("#edf4ff"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(title)
	var detail := _make_label(AchievementsManager.description_of(id), 14, Color(0.72, 0.84, 0.92, 1.0))
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(detail)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 10)
	bar.show_percentage = false
	_style_progress_bar(bar, true)
	box.add_child(bar)
	var claim := Button.new()
	claim.custom_minimum_size = Vector2(0, UITheme.TAP_MIN)
	claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	claim.theme_type_variation = &"GoldButton"
	claim.add_theme_font_size_override(&"font_size", 18)
	claim.visible = false
	UIEffects.attach_button_juice(claim)
	claim.pressed.connect(_on_claim_pressed.bind(id))
	box.add_child(claim)
	_rows[id] = {
		"panel": panel,
		"title": title,
		"detail": detail,
		"bar": bar,
		"claim": claim,
	}
	return panel


func _style_progress_bar(bar: ProgressBar, locked: bool) -> void:
	UITheme.style_progress(bar)
	if not locked:
		return
	var background := StyleBoxFlat.new()
	# Locked tracks sit on a dark card, so lift the slate enough to read empty and partial fills.
	background.bg_color = Color(0.46, 0.52, 0.62, 1.0)
	background.set_corner_radius_all(8)
	background.anti_aliasing = true
	bar.add_theme_stylebox_override(&"background", background)


func _style_row(panel: PanelContainer, state: AchievementsManager.MilestoneState) -> void:
	var fill := Color(0.09, 0.13, 0.2, 0.96)
	var border := Color(0.45, 0.86, 1.0, 0.72)
	if state == AchievementsManager.MilestoneState.CLAIMABLE:
		fill = Color(0.16, 0.12, 0.04, 0.96)
		border = Color("#f5b942")
	elif state == AchievementsManager.MilestoneState.CLAIMED:
		fill = Color(0.08, 0.14, 0.18, 0.96)
		border = Color(0.45, 0.95, 0.82, 0.85)
	panel.add_theme_stylebox_override(&"panel", UITheme.badge_panel(fill, border))


func _wire_focus() -> void:
	_close.focus_neighbor_top = _close.get_path()
	_close.focus_neighbor_bottom = _close.get_path()


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label
