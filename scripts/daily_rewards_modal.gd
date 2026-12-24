class_name DailyRewardsModal
extends Control

signal closed

var _dim: ColorRect
var _panel: PanelContainer
var _status: Label
var _countdown: Label
var _header_badge: PanelContainer
var _claim: Button
var _bonus: Button
var _close: Button
var _tiles: Array[Button] = []
var _tick: Timer
var _bonus_pending: bool = false
var _ad_unavailable: bool = false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 8
	_build()
	DailyRewardsManager.claim_availability_changed.connect(_on_availability_changed)
	DailyRewardsManager.reward_claimed.connect(_on_reward_claimed)
	DailyRewardsManager.bonus_claimed.connect(_on_bonus_claimed)
	AdManager.rewarded_ad_completed.connect(_on_rewarded)
	_tick = Timer.new()
	_tick.wait_time = 1.0
	_tick.timeout.connect(_refresh)
	add_child(_tick)


func open() -> void:
	DailyRewardsManager.evaluate()
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	refresh_chrome()
	_refresh()
	_tick.start()
	if _claim.visible and not _claim.disabled:
		_claim.grab_focus()
		return
	_close.grab_focus()


func close() -> void:
	if not visible:
		return
	_tick.stop()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bonus_pending = false
	_ad_unavailable = false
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


func _on_availability_changed(_can_claim: bool) -> void:
	if visible:
		_refresh()


func _on_reward_claimed(_day: int, _coins: int, _trail_id: String) -> void:
	if visible:
		_refresh()


func _on_bonus_claimed(_coins: int) -> void:
	_bonus_pending = false
	if visible:
		_refresh()


func _on_rewarded(reward_type: AdManager.Reward) -> void:
	if reward_type != AdManager.Reward.DAILY_BONUS:
		return
	_bonus_pending = false
	_ad_unavailable = false
	DailyRewardsManager.grant_bonus()
	if visible:
		_refresh()


func _on_claim_pressed() -> void:
	if AdManager.is_busy():
		return
	DailyRewardsManager.claim()
	_refresh()


func _on_tile_pressed(day: int) -> void:
	if DailyRewardsManager.tile_state(day) != DailyRewardsManager.TileState.CLAIMABLE:
		return
	_on_claim_pressed()


func _on_bonus_pressed() -> void:
	if AdManager.is_busy() or _bonus_pending:
		return
	if not DailyRewardsManager.can_claim_bonus():
		_refresh()
		return
	_bonus_pending = true
	_ad_unavailable = false
	_bonus.disabled = true
	if AdManager.show_rewarded(AdManager.Reward.DAILY_BONUS):
		return
	_bonus_pending = false
	_ad_unavailable = true
	_refresh()


func _refresh() -> void:
	if _claim == null:
		return
	var can_claim := DailyRewardsManager.can_claim()
	var claimed_today := DailyRewardsManager.claimed_today()
	_claim.visible = true
	_claim.disabled = not can_claim or AdManager.is_busy()
	_style_claim_button(claimed_today and not can_claim)
	_header_badge.visible = can_claim
	if DailyRewardsManager.clock_blocked():
		_claim.text = "CLOCK ERROR"
		_status.text = "Set the device clock forward to claim."
	elif can_claim:
		_claim.text = "CLAIM DAY %d" % DailyRewardsManager.streak_day
		_status.text = "Day %d of 7 is ready." % DailyRewardsManager.streak_day
	else:
		_claim.text = "CLAIMED"
		_status.text = "Come back tomorrow for the next reward."
	if _ad_unavailable:
		_status.text = "Ad Unavailable"
	_apply_countdown(can_claim, claimed_today)
	var bonus_ready := DailyRewardsManager.can_claim_bonus() and not AdManager.is_busy()
	_bonus.disabled = not bonus_ready or _bonus_pending
	if DailyRewardsManager.can_claim_bonus():
		_bonus.text = "BONUS AD  +100"
	else:
		_bonus.text = "BONUS CLAIMED"
	for i in _tiles.size():
		_paint_tile(_tiles[i], i + 1)


func _apply_countdown(can_claim: bool, claimed_today: bool) -> void:
	if claimed_today:
		_countdown.visible = true
		_countdown.text = "Resets in %s" % DailyRewardsManager.countdown_text()
		return
	if not can_claim and not DailyRewardsManager.clock_blocked():
		_countdown.visible = true
		_countdown.text = "Next reward in %s" % DailyRewardsManager.countdown_text()
		return
	_countdown.visible = false


func _paint_tile(tile: Button, day: int) -> void:
	var state := DailyRewardsManager.tile_state(day)
	var prize := _prize_text(day)
	var featured := day == DailyRewardsManager.DAY_COUNT
	tile.disabled = state != DailyRewardsManager.TileState.CLAIMABLE
	if state == DailyRewardsManager.TileState.CLAIMABLE:
		tile.text = "DAY %d\n%s\nCLAIM" % [day, prize]
	elif state == DailyRewardsManager.TileState.CLAIMED:
		tile.text = "DAY %d\n%s\nCLAIMED" % [day, prize]
	else:
		tile.text = "DAY %d\n%s" % [day, prize]
	_style_tile(tile, state, featured)


func _prize_text(day: int) -> String:
	if day == DailyRewardsManager.DAY_COUNT:
		var claimable := DailyRewardsManager.tile_state(day) == DailyRewardsManager.TileState.CLAIMABLE
		var trail_id := DailyRewardsManager.reward_trail_for_day(day)
		if claimable and trail_id.is_empty():
			return UITheme.format_coins(DailyRewardsManager.reward_coins_for_day(day))
		return "AURORA TRAIL"
	return UITheme.format_coins(DailyRewardsManager.reward_coins_for_day(day))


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

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override(&"separation", 10)
	box.add_child(header)
	var title := _make_label("DAILY REWARDS", 32, Color("#ffc83d"))
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.clip_text = false
	title.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size = Vector2(280, 40)
	header.add_child(title)
	_header_badge = _make_header_badge()
	header.add_child(_header_badge)

	_status = _make_label("Day 1 of 7 is ready.", 18, Color("#9af6ff"))
	box.add_child(_status)

	var days := VBoxContainer.new()
	days.add_theme_constant_override(&"separation", 8)
	box.add_child(days)
	var row := HBoxContainer.new()
	for day in range(1, DailyRewardsManager.DAY_COUNT + 1):
		if day == DailyRewardsManager.DAY_COUNT:
			days.add_child(row)
			row = HBoxContainer.new()
		elif day > 1 and (day - 1) % 2 == 0:
			days.add_child(row)
			row = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		var tile := _make_tile(day)
		row.add_child(tile)
		_tiles.append(tile)
	days.add_child(row)

	_countdown = _make_label("Next reward in 00:00:00", 18, Color(0.72, 0.84, 0.92, 1.0))
	box.add_child(_countdown)

	_claim = Button.new()
	_claim.custom_minimum_size = Vector2(0, UITheme.TAP_HERO)
	_claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_claim.theme_type_variation = &"GoldButton"
	_claim.add_theme_font_size_override(&"font_size", 24)
	UIEffects.attach_button_juice(_claim)
	_claim.pressed.connect(_on_claim_pressed)
	box.add_child(_claim)

	_bonus = Button.new()
	_bonus.custom_minimum_size = Vector2(0, UITheme.TAP_PRIMARY)
	_bonus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bonus.theme_type_variation = &"MintButton"
	_bonus.add_theme_font_size_override(&"font_size", 20)
	UIEffects.attach_button_juice(_bonus)
	_bonus.pressed.connect(_on_bonus_pressed)
	box.add_child(_bonus)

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


func _wire_focus() -> void:
	_claim.focus_neighbor_top = _tiles[0].get_path()
	_claim.focus_neighbor_bottom = _bonus.get_path()
	_bonus.focus_neighbor_top = _claim.get_path()
	_bonus.focus_neighbor_bottom = _close.get_path()
	_close.focus_neighbor_top = _bonus.get_path()
	_close.focus_neighbor_bottom = _claim.get_path()
	for tile: Button in _tiles:
		tile.focus_neighbor_bottom = _claim.get_path()
		tile.focus_neighbor_top = _close.get_path()


func _make_tile(day: int) -> Button:
	var tile := Button.new()
	var featured := day == DailyRewardsManager.DAY_COUNT
	tile.custom_minimum_size = Vector2(0, 84 if featured else 76)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_font_size_override(&"font_size", 18 if featured else 16)
	tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIEffects.attach_button_juice(tile)
	tile.pressed.connect(_on_tile_pressed.bind(day))
	return tile


func _make_header_badge() -> PanelContainer:
	var badge := PanelContainer.new()
	badge.visible = false
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override(&"panel", UITheme.alert_pill())
	var label := Label.new()
	label.text = "CLAIM"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 15)
	label.add_theme_color_override(&"font_color", Color("#ffd648"))
	badge.add_child(label)
	return badge


func _style_claim_button(checked: bool) -> void:
	if not checked:
		for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
			_claim.remove_theme_stylebox_override(state)
		_claim.remove_theme_color_override(&"font_color")
		_claim.remove_theme_color_override(&"font_disabled_color")
		return
	var fill := Color(0.14, 0.16, 0.2, 0.96)
	var ink := Color(0.78, 0.9, 0.84, 1.0)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		_claim.add_theme_stylebox_override(state, _checked_box(fill))
	_claim.add_theme_color_override(&"font_color", ink)
	_claim.add_theme_color_override(&"font_disabled_color", ink)


func _style_tile(tile: Button, state: DailyRewardsManager.TileState, featured: bool) -> void:
	var fill := Color(0.09, 0.13, 0.2, 0.96)
	var border := Color(0.45, 0.86, 1.0, 0.72)
	var ink := Color(0.9, 0.96, 1.0, 1.0)
	if featured:
		fill = Color(0.05, 0.16, 0.18, 0.98)
		border = Color(0.35, 0.95, 0.78, 0.95)
	if state == DailyRewardsManager.TileState.CLAIMABLE:
		fill = Color("#f5b942")
		border = Color("#8a5a08")
		ink = UITheme.TEXT_DARK
	elif state == DailyRewardsManager.TileState.CLAIMED:
		fill = Color(0.08, 0.14, 0.18, 0.96)
		border = Color(0.45, 0.95, 0.82, 0.85)
		ink = Color(0.72, 0.96, 0.88, 1.0)
	for state_name: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		tile.add_theme_stylebox_override(state_name, _tile_box(fill, border, featured))
	tile.add_theme_color_override(&"font_color", ink)
	tile.add_theme_color_override(&"font_hover_color", ink)
	tile.add_theme_color_override(&"font_pressed_color", ink)
	tile.add_theme_color_override(&"font_disabled_color", ink)


func _tile_box(fill: Color, border: Color, featured: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(16)
	box.border_color = border
	box.border_width_left = 2
	box.border_width_top = 2
	box.border_width_right = 2
	box.border_width_bottom = 2
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	box.anti_aliasing = true
	if featured:
		box.shadow_color = Color(0.25, 0.95, 0.78, 0.28)
		box.shadow_size = 6
		box.shadow_offset = Vector2(0, 1)
	return box


func _checked_box(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(16)
	box.border_color = Color(0.45, 0.9, 0.72, 0.9)
	box.border_width_left = 2
	box.border_width_top = 2
	box.border_width_right = 2
	box.border_width_bottom = 2
	box.content_margin_left = 16.0
	box.content_margin_right = 16.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	box.anti_aliasing = true
	return box


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label
