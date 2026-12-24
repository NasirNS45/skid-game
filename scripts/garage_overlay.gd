class_name GarageOverlay
extends Control

signal closed

var _ids: PackedStringArray = PackedStringArray()
var _index: int = 0
var _coins: Label
var _name_label: Label
var _detail: Label
var _fx_pill: PanelContainer
var _fx_label: Label
var _preview: SkinPreview
var _strip: CarStrip
var _bars: ShowroomStats
var _prev: Button
var _action: Button
var _next: Button
var _back: Button
var _free_coins: Button
var _cars_tab: Button
var _trails_tab: Button
var _on_trails: bool = false
var _dim: ColorRect
var _panel: PanelContainer


func _ready() -> void:
	_ids = CarSkins.ids()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	AdManager.rewarded_ad_completed.connect(_on_rewarded)
	AdManager.rewarded_ad_abandoned.connect(_on_rewarded_abandoned)
	EventBus.wallet_changed.connect(_on_wallet_changed)


func open() -> void:
	_open_catalog(false)


func open_trails() -> void:
	_open_catalog(true)


func _open_catalog(trails: bool) -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_catalog(trails)
	_action.grab_focus()


func close() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.cosmetic_preview_cleared.emit()
	closed.emit()


func refresh_chrome() -> void:
	UITheme.cover_overlay_dim(_dim, self)
	UITheme.apply_modal_width(_panel)


func refresh_state() -> void:
	_refresh()


func _on_rewarded(reward_type: AdManager.Reward) -> void:
	if reward_type == AdManager.Reward.FREE_COINS:
		_refresh()
		return
	if reward_type == AdManager.Reward.SKIN_UNLOCK:
		var skin_id := AdManager.reward_context
		var progress := SaveManager.add_ad_progress(skin_id)
		if progress >= CarSkins.ads_required_of(skin_id):
			SaveManager.unlock_skin(skin_id)
			SaveManager.select_skin(skin_id)
			EventBus.skin_equipped.emit(skin_id)
		_refresh()
		return
	if reward_type == AdManager.Reward.TRAIL_UNLOCK:
		var trail_id := AdManager.reward_context
		var watched := SaveManager.add_ad_progress(trail_id)
		if watched >= DriftTrails.ads_required_of(trail_id):
			SaveManager.unlock_trail(trail_id)
			SaveManager.select_trail(trail_id)
			EventBus.trail_equipped.emit(trail_id)
		_refresh()
		return
	_refresh()


func _on_wallet_changed(_total_coins: int) -> void:
	if not visible:
		return
	_refresh()


func _on_rewarded_abandoned(_reward_type: AdManager.Reward) -> void:
	if visible:
		_refresh()


func _on_prev() -> void:
	if _ids.is_empty():
		return
	_index = (_index - 1 + _ids.size()) % _ids.size()
	_refresh()


func _on_next() -> void:
	if _ids.is_empty():
		return
	_index = (_index + 1) % _ids.size()
	_refresh()


func _on_free_coins() -> void:
	if AdManager.is_busy() or not SaveManager.can_claim_free_ad_coins():
		_refresh()
		return
	_free_coins.disabled = true
	if not AdManager.show_rewarded(AdManager.Reward.FREE_COINS):
		_refresh()


func _on_cars_tab() -> void:
	if _on_trails:
		_apply_catalog(false)


func _on_trails_tab() -> void:
	if not _on_trails:
		_apply_catalog(true)


func _apply_catalog(trails: bool) -> void:
	_on_trails = trails
	_ids = DriftTrails.ids() if trails else CarSkins.ids()
	_index = 0
	var selected := SaveManager.selected_trail if trails else SaveManager.selected_skin
	for i in _ids.size():
		if _ids[i] == selected:
			_index = i
			break
	_cars_tab.theme_type_variation = &"GhostButton" if trails else &"CyanButton"
	_trails_tab.theme_type_variation = &"CyanButton" if trails else &"GhostButton"
	_refresh()


func _on_action() -> void:
	if AdManager.is_busy():
		return
	if _on_trails:
		_act_on_trail()
		return
	var skin_id := _current_id()
	if SaveManager.is_skin_unlocked(skin_id):
		_equip(skin_id)
		return
	if CarSkins.unlock_rule_of(skin_id) == CarSkins.UnlockRule.COINS:
		if not SaveManager.spend_coins(CarSkins.price_of(skin_id)):
			_refresh()
			return
		SaveManager.unlock_skin(skin_id)
		_equip(skin_id)
		return
	AdManager.reward_context = skin_id
	_action.disabled = true
	if not AdManager.show_rewarded(AdManager.Reward.SKIN_UNLOCK):
		_refresh()


func _act_on_trail() -> void:
	var trail_id := _current_id()
	if SaveManager.is_trail_unlocked(trail_id):
		SaveManager.select_trail(trail_id)
		EventBus.trail_equipped.emit(trail_id)
		_refresh()
		return
	if DriftTrails.unlock_rule_of(trail_id) == DriftTrails.UnlockRule.COINS:
		if not SaveManager.spend_coins(DriftTrails.price_of(trail_id)):
			_refresh()
			return
		SaveManager.unlock_trail(trail_id)
		SaveManager.select_trail(trail_id)
		EventBus.trail_equipped.emit(trail_id)
		_refresh()
		return
	if DriftTrails.unlock_rule_of(trail_id) == DriftTrails.UnlockRule.DAILY:
		_refresh()
		return
	AdManager.reward_context = trail_id
	_action.disabled = true
	if not AdManager.show_rewarded(AdManager.Reward.TRAIL_UNLOCK):
		_refresh()


func _equip(skin_id: String) -> void:
	SaveManager.select_skin(skin_id)
	EventBus.skin_equipped.emit(skin_id)
	_refresh()


func _current_id() -> String:
	return _ids[_index]


func _refresh() -> void:
	if _action == null or _ids.is_empty():
		return
	var item_id := _current_id()
	_coins.text = "%s COINS" % UITheme.format_coins(SaveManager.total_coins)
	if _on_trails:
		_name_label.text = DriftTrails.display_name_of(item_id)
		_detail.text = _trail_detail(item_id)
		_preview.set_preview(SaveManager.selected_skin, item_id, true)
		_apply_trail_action(item_id)
		_bars.visible = false
		_set_fx_pill(item_id, true)
		if visible:
			EventBus.cosmetic_previewed.emit(SaveManager.selected_skin, item_id, true)
	else:
		_name_label.text = CarSkins.display_name_of(item_id)
		_detail.text = _detail_text(item_id)
		_preview.set_preview(item_id, SaveManager.selected_trail, false)
		_apply_action(item_id)
		_bars.visible = true
		_bars.set_ratings(CarSkins.showroom_ratings(item_id))
		_set_fx_pill("", false)
		if visible:
			EventBus.cosmetic_previewed.emit(item_id, SaveManager.selected_trail, false)
	var unlocked: Array[bool] = []
	for id: String in _ids:
		if _on_trails:
			unlocked.append(SaveManager.is_trail_unlocked(id))
		else:
			unlocked.append(SaveManager.is_skin_unlocked(id))
	_strip.set_page(_ids, _index, _on_trails, unlocked)
	_wire_strip_focus()
	if _free_coins != null:
		var remaining := SaveManager.free_ad_coins_remaining()
		_free_coins.disabled = AdManager.is_busy() or remaining <= 0
		if remaining <= 0:
			_free_coins.text = "COIN ADS DONE"
		else:
			_free_coins.text = "+%d COINS (Ad %d/%d)" % [
				SaveManager.FREE_AD_COINS,
				SaveManager.FREE_AD_COINS_DAILY_CAP - remaining + 1,
				SaveManager.FREE_AD_COINS_DAILY_CAP,
			]


func _detail_text(skin_id: String) -> String:
	if SaveManager.is_skin_unlocked(skin_id):
		if SaveManager.selected_skin == skin_id:
			return "Equipped"
		return "Unlocked"
	if CarSkins.unlock_rule_of(skin_id) == CarSkins.UnlockRule.COINS:
		return "%d coins" % CarSkins.price_of(skin_id)
	var required := CarSkins.ads_required_of(skin_id)
	var progress := SaveManager.get_ad_progress(skin_id)
	return "Watch %d ads (%d/%d)" % [required, mini(progress, required), required]


func _apply_action(skin_id: String) -> void:
	var busy := AdManager.is_busy()
	if SaveManager.is_skin_unlocked(skin_id):
		var equipped := SaveManager.selected_skin == skin_id
		_action.text = "EQUIPPED" if equipped else "EQUIP"
		_action.theme_type_variation = &"GhostButton" if equipped else &"CyanButton"
		_action.disabled = equipped or busy
		_sync_action_chrome()
		return
	if CarSkins.unlock_rule_of(skin_id) == CarSkins.UnlockRule.COINS:
		_action.text = "UPGRADE"
		_action.theme_type_variation = &"GoldButton"
		_action.disabled = busy or SaveManager.total_coins < CarSkins.price_of(skin_id)
		_sync_action_chrome()
		return
	_action.text = "UPGRADE"
	_action.theme_type_variation = &"MintButton"
	_action.disabled = busy
	_sync_action_chrome()


func _trail_detail(trail_id: String) -> String:
	if SaveManager.is_trail_unlocked(trail_id):
		if SaveManager.selected_trail == trail_id:
			return "Equipped"
		return "Unlocked"
	if DriftTrails.unlock_rule_of(trail_id) == DriftTrails.UnlockRule.COINS:
		return "%d coins" % DriftTrails.price_of(trail_id)
	if DriftTrails.unlock_rule_of(trail_id) == DriftTrails.UnlockRule.DAILY:
		return "DAY 7"
	var required := DriftTrails.ads_required_of(trail_id)
	var progress := SaveManager.get_ad_progress(trail_id)
	return "Watch %d ads (%d/%d)" % [required, mini(progress, required), required]


func _apply_trail_action(trail_id: String) -> void:
	var busy := AdManager.is_busy()
	if SaveManager.is_trail_unlocked(trail_id):
		var equipped := SaveManager.selected_trail == trail_id
		_action.text = "EQUIPPED" if equipped else "EQUIP"
		_action.theme_type_variation = &"GhostButton" if equipped else &"CyanButton"
		_action.disabled = equipped or busy
		_sync_action_chrome()
		return
	if DriftTrails.unlock_rule_of(trail_id) == DriftTrails.UnlockRule.COINS:
		_action.text = "UPGRADE"
		_action.theme_type_variation = &"GoldButton"
		_action.disabled = busy or SaveManager.total_coins < DriftTrails.price_of(trail_id)
		_sync_action_chrome()
		return
	if DriftTrails.unlock_rule_of(trail_id) == DriftTrails.UnlockRule.DAILY:
		_action.text = "DAY 7"
		_action.theme_type_variation = &"GhostButton"
		_action.disabled = true
		_sync_action_chrome()
		return
	_action.text = "UPGRADE"
	_action.theme_type_variation = &"MintButton"
	_action.disabled = busy
	_sync_action_chrome()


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

	var title := _make_label("GARAGE", 42, Color("#ffc83d"))
	title.add_theme_constant_override(&"outline_size", 6)
	title.add_theme_color_override(&"font_outline_color", Color(0.45, 0.25, 0.02, 0.9))
	box.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override(&"separation", 12)
	box.add_child(tabs)
	_cars_tab = _make_button("CARS", Vector2(200, UITheme.TAP_MIN), &"CyanButton", 18)
	_trails_tab = _make_button("TRAILS", Vector2(200, UITheme.TAP_MIN), &"GhostButton", 18)
	tabs.add_child(_cars_tab)
	tabs.add_child(_trails_tab)
	_cars_tab.pressed.connect(_on_cars_tab)
	_trails_tab.pressed.connect(_on_trails_tab)
	_coins = _make_label("0 COINS", 26, Color("#ffc83d"))
	box.add_child(_coins)
	_free_coins = _make_button("+100 COINS (Ad)", Vector2(0, UITheme.TAP_PRIMARY), &"MintButton", 22)
	_free_coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_free_coins)
	_free_coins.pressed.connect(_on_free_coins)
	_clear_button_shadow(_free_coins)

	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 220)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(stage)
	var pad := ShowroomPad.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(pad)
	_preview = SkinPreview.new()
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_preview)

	_strip = CarStrip.new()
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_strip)
	_strip.picked.connect(_on_strip_picked)

	_name_label = _make_label("", 32, Color(0.93, 0.97, 1.0, 1.0))
	box.add_child(_name_label)
	_detail = _make_label("", 20, Color(0.7, 0.82, 0.92, 1.0))
	box.add_child(_detail)
	_fx_pill = PanelContainer.new()
	_fx_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fx_pill.custom_minimum_size = Vector2(0, 38)
	_fx_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_pill.add_theme_stylebox_override(&"panel", UITheme.pill_panel())
	_fx_label = _make_label("", 16, Color(0.78, 0.94, 1.0, 1.0))
	_fx_pill.add_child(_fx_label)
	box.add_child(_fx_pill)
	_fx_pill.visible = false
	_bars = ShowroomStats.new()
	_bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_bars)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 16)
	box.add_child(row)

	_prev = _make_chevron(false)
	_action = _make_button("EQUIP", Vector2(240, UITheme.TAP_PRIMARY), &"CyanButton", 22)
	_next = _make_chevron(true)
	row.add_child(_prev)
	row.add_child(_action)
	row.add_child(_next)

	var action_gap := Control.new()
	action_gap.custom_minimum_size = Vector2(0, 16)
	action_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(action_gap)

	_back = _make_button("BACK", Vector2(0, UITheme.TAP_PRIMARY), &"GhostButton", 22)
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_back)
	refresh_chrome()

	_prev.pressed.connect(_on_prev)
	_next.pressed.connect(_on_next)
	_action.pressed.connect(_on_action)
	_back.pressed.connect(close)
	_wire_focus()


func _wire_focus() -> void:
	_free_coins.focus_neighbor_top = _back.get_path()
	_free_coins.focus_neighbor_bottom = _cars_tab.get_path()
	_cars_tab.focus_neighbor_top = _free_coins.get_path()
	_cars_tab.focus_neighbor_bottom = _action.get_path()
	_cars_tab.focus_neighbor_left = _trails_tab.get_path()
	_cars_tab.focus_neighbor_right = _trails_tab.get_path()
	_trails_tab.focus_neighbor_top = _free_coins.get_path()
	_trails_tab.focus_neighbor_bottom = _action.get_path()
	_trails_tab.focus_neighbor_left = _cars_tab.get_path()
	_trails_tab.focus_neighbor_right = _cars_tab.get_path()
	_free_coins.focus_neighbor_left = NodePath("")
	_free_coins.focus_neighbor_right = NodePath("")
	_prev.focus_neighbor_right = _action.get_path()
	_prev.focus_neighbor_left = _next.get_path()
	_prev.focus_neighbor_top = _cars_tab.get_path()
	_prev.focus_neighbor_bottom = _back.get_path()
	_action.focus_neighbor_left = _prev.get_path()
	_action.focus_neighbor_right = _next.get_path()
	_action.focus_neighbor_top = _cars_tab.get_path()
	_action.focus_neighbor_bottom = _back.get_path()
	_next.focus_neighbor_left = _action.get_path()
	_next.focus_neighbor_right = _prev.get_path()
	_next.focus_neighbor_top = _cars_tab.get_path()
	_next.focus_neighbor_bottom = _back.get_path()
	_back.focus_neighbor_top = _action.get_path()
	_back.focus_neighbor_bottom = _free_coins.get_path()
	_back.focus_neighbor_left = NodePath("")
	_back.focus_neighbor_right = NodePath("")
	_wire_strip_focus()


func _on_strip_picked(index: int) -> void:
	if index < 0 or index >= _ids.size() or index == _index:
		return
	_index = index
	_refresh()


func _wire_strip_focus() -> void:
	var buttons := _strip.focus_buttons()
	if buttons.is_empty():
		_cars_tab.focus_neighbor_bottom = _action.get_path()
		_trails_tab.focus_neighbor_bottom = _action.get_path()
		return
	var selected := buttons[clampi(_index, 0, buttons.size() - 1)]
	_cars_tab.focus_neighbor_bottom = selected.get_path()
	_trails_tab.focus_neighbor_bottom = selected.get_path()
	_prev.focus_neighbor_top = selected.get_path()
	_action.focus_neighbor_top = selected.get_path()
	_next.focus_neighbor_top = selected.get_path()
	for i in buttons.size():
		var button := buttons[i]
		button.focus_neighbor_top = _cars_tab.get_path()
		button.focus_neighbor_bottom = _action.get_path()
		button.focus_neighbor_left = buttons[i - 1].get_path() if i > 0 else NodePath("")
		button.focus_neighbor_right = buttons[i + 1].get_path() if i + 1 < buttons.size() else NodePath("")


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label


func _set_fx_pill(trail_id: String, show_pill: bool) -> void:
	if _fx_pill == null or _fx_label == null:
		return
	_fx_pill.visible = show_pill
	if not show_pill:
		return
	var style := DriftTrails.get_trail(trail_id)
	_fx_label.text = DriftTrails.fx_label_of(trail_id)
	var ink := style.head
	if ink.a < 0.8:
		ink = Color(0.78, 0.82, 0.88, 1.0)
	else:
		ink.a = 1.0
	_fx_label.add_theme_color_override(&"font_color", ink)


static func paint_trail_streak(
	item: CanvasItem,
	style: DriftTrails.TrailStyle,
	points: PackedVector2Array,
	width_scale: float,
	flow: float = -1.0
) -> void:
	var steps := points.size() - 1
	if steps < 1:
		return
	var smoky := style.head.a < 0.8
	var halo := style.halo_head if smoky else _lit_trail(style.halo_head, style.head)
	var core := style.head if smoky else _lit_trail(style.head, Color.WHITE)
	for i in steps:
		var t := float(i) / float(steps)
		var fade := 1.0 - t
		var pulse := 1.0
		if flow >= 0.0:
			pulse = 0.72 + 0.28 * (0.5 + 0.5 * sin(flow * 2.4 - t * TAU * 1.6))
		var halo_ink := halo
		halo_ink.a = lerpf(0.18 if smoky else 0.22, halo.a, fade) * pulse
		var core_ink := core
		core_ink.a = lerpf(0.28 if smoky else 0.4, core.a, fade) * pulse
		var halo_w := style.halo_width * width_scale
		var core_w := style.width * width_scale * 0.55
		if smoky:
			halo_w = maxf(halo_w, 8.0)
			core_w = maxf(core_w, 2.6)
		else:
			halo_w = maxf(halo_w, 10.0)
			core_w = maxf(core_w, 3.5)
		item.draw_line(points[i], points[i + 1], halo_ink, halo_w, true)
		item.draw_line(points[i], points[i + 1], core_ink, core_w, true)


static func diagonal_s_curve(area: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var start := Vector2(
		area.position.x + area.size.x * 0.14,
		area.position.y + area.size.y * 0.84
	)
	var finish := Vector2(
		area.position.x + area.size.x * 0.70,
		area.position.y + area.size.y * 0.22
	)
	var delta := finish - start
	var normal := Vector2(-delta.y, delta.x)
	if normal.length_squared() > 0.0001:
		normal = normal.normalized()
	var bend := minf(area.size.x, area.size.y) * 0.20
	for i in 13:
		var t := float(i) / 12.0
		points.append(start.lerp(finish, t) + normal * sin(t * TAU) * bend)
	# paint_trail_streak treats index 0 as the bright head, so end the curve at the car.
	points.reverse()
	return points


static func drift_ribbon(
	origin: Vector2,
	car_scale: float,
	yaw: float,
	wheel_local: Vector2,
	side_sign: float
) -> PackedVector2Array:
	var points := PackedVector2Array()
	var start := CarArt.local_to_world(origin, wheel_local, car_scale, yaw)
	# Dense samples keep the Line2D ribbon smooth instead of reading as short segments.
	for i in 33:
		var t := float(i) / 32.0
		var along := t * 50.0
		var snake := sin(t * TAU) * 34.0
		var spread := side_sign * lerpf(0.0, 11.0, t)
		points.append(start + Vector2(snake + spread, along))
	return points


static func make_preview_ribbon(halo: bool) -> Line2D:
	var line := Line2D.new()
	line.antialiased = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.z_index = -1 if halo else 0
	return line


static func paint_preview_ribbon(
	line: Line2D,
	style: DriftTrails.TrailStyle,
	points: PackedVector2Array,
	halo: bool,
	width_scale: float
) -> void:
	line.points = points
	line.width = (style.halo_width if halo else style.width) * width_scale
	var gradient := Gradient.new()
	# Point 0 sits on the rear tire, so the bright head color starts there and fades to the tail.
	if halo:
		gradient.set_color(0, _lit_trail(style.halo_head, style.head) if style.head.a >= 0.8 else style.halo_head)
		gradient.set_color(1, style.halo_tail)
	else:
		gradient.set_color(0, _lit_trail(style.head, Color.WHITE) if style.head.a >= 0.8 else style.head)
		gradient.set_color(1, style.tail)
	line.gradient = gradient


static func paint_corner_sparks(
	item: CanvasItem,
	style: DriftTrails.TrailStyle,
	points: PackedVector2Array,
	phase: float
) -> void:
	if points.size() < 6:
		return
	var apex := points[int(points.size() * 0.28)]
	var glow := style.halo_head if style.head.a < 0.8 else _lit_trail(style.halo_head, style.head)
	glow.a = 0.28 if style.head.a < 0.8 else 0.5
	item.draw_circle(apex, 16.0, glow)
	var spark_n := 4 if style.head.a < 0.8 else 8
	var spark := style.head
	spark.a = 0.7 if style.head.a < 0.8 else 1.0
	for i in spark_n:
		var flicker := 0.4 + 0.6 * absf(sin(phase * 8.0 + float(i) * 1.7))
		var offset := Vector2(
			cos(phase * 1.8 + float(i) * 1.1) * (10.0 + float(i) * 1.4),
			sin(phase * 2.2 + float(i) * 0.9) * (7.0 + float(i) * 0.9)
		)
		var tip := apex + offset
		var ink := spark
		ink.a *= flicker
		item.draw_line(apex, tip, ink, 2.0, true)
		item.draw_circle(tip, 2.2, ink)


static func _lit_trail(color: Color, lift: Color) -> Color:
	var ink := color
	if ink.a >= 0.75:
		return ink
	ink = ink.lerp(lift, 0.55)
	ink.a = 0.95
	return ink


func _clear_button_shadow(button: Button) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var style := button.get_theme_stylebox(state)
		if not (style is StyleBoxFlat):
			continue
		var flat := style.duplicate() as StyleBoxFlat
		flat.shadow_size = 0
		flat.shadow_offset = Vector2.ZERO
		button.add_theme_stylebox_override(state, flat)


func _sync_action_chrome() -> void:
	if _action == null:
		return
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		_action.remove_theme_stylebox_override(state)
	if _action.text != "EQUIPPED":
		return
	# EQUIPPED keeps the cyan outline, but the theme halo must not spill onto the chevrons.
	_clear_button_shadow(_action)


func _make_button(
	text: String,
	min_size: Vector2,
	variation: StringName,
	font_size: int
) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.theme_type_variation = variation
	button.add_theme_font_size_override(&"font_size", font_size)
	UIEffects.attach_button_juice(button)
	return button


func _make_chevron(points_right: bool) -> Button:
	var button := _make_button("", Vector2(68, UITheme.TAP_PRIMARY), &"CyanButton", 22)
	var icon := ChevronMark.new()
	icon.points_right = points_right
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	return button


class ShowroomPad extends Control:
	var _spin: float = 0.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_spin += delta * 0.35
		queue_redraw()

	func _draw() -> void:
		var vanish := Vector2(size.x * 0.5, size.y * 0.22)
		var floor_y := size.y * 0.78
		var center := Vector2(size.x * 0.5, floor_y)
		var disc := PackedVector2Array()
		for i in 40:
			var angle := TAU * float(i) / 40.0
			disc.append(center + Vector2(cos(angle) * size.x * 0.40, sin(angle) * size.y * 0.11))
		draw_colored_polygon(disc, Color(0.04, 0.16, 0.22, 0.55))
		var grid := Color(0.3, 0.9, 1.0, 0.32)
		var sway := sin(_spin) * 0.08
		for i in 6:
			var t := float(i) / 5.0
			var y := lerpf(floor_y, vanish.y, pow(t, 1.35))
			var half := lerpf(size.x * 0.46, 18.0, t)
			var shift := sin(_spin + t * 2.0) * 8.0 * (1.0 - t)
			draw_line(
				Vector2(vanish.x - half + shift, y),
				Vector2(vanish.x + half + shift, y),
				grid,
				1.5,
				true
			)
		for i in 7:
			var side := lerpf(-1.0, 1.0, float(i) / 6.0) + sway
			draw_line(
				Vector2(vanish.x + side * size.x * 0.46, floor_y),
				Vector2(vanish.x + side * 16.0, vanish.y),
				grid,
				1.5,
				true
			)
		_ellipse(center, size.x * 0.40, size.y * 0.11, Color(0.25, 0.95, 1.0, 0.9), 3.0)
		_ellipse(center, size.x * 0.24, size.y * 0.065, Color(1.0, 0.78, 0.28, 0.8), 2.0)

	func _ellipse(center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
		var points := PackedVector2Array()
		for i in 48:
			var angle := TAU * float(i) / 48.0 + _spin
			points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
		points.append(points[0])
		draw_polyline(points, color, width, true)


class CarStrip extends HBoxContainer:
	signal picked(index: int)

	const CELL_H := 100.0

	var _ids: PackedStringArray = PackedStringArray()
	var _trails: bool = false
	var _buttons: Array[Button] = []
	var _cells: Array[ThumbCell] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, CELL_H)
		add_theme_constant_override(&"separation", 8)
		alignment = BoxContainer.ALIGNMENT_CENTER

	func focus_buttons() -> Array[Button]:
		return _buttons

	func set_page(ids: PackedStringArray, index: int, trails: bool, unlocked: Array[bool]) -> void:
		if ids != _ids or trails != _trails:
			_ids = ids.duplicate()
			_trails = trails
			_rebuild()
		for i in _cells.size():
			var caption := ""
			if i < unlocked.size() and not unlocked[i]:
				caption = _lock_caption(_ids[i])
			_cells[i].configure(_ids[i], _trails, i == index, caption)

	func _lock_caption(item_id: String) -> String:
		if _trails:
			if DriftTrails.unlock_rule_of(item_id) == DriftTrails.UnlockRule.COINS and DriftTrails.price_of(item_id) > 0:
				return str(DriftTrails.price_of(item_id))
			if DriftTrails.unlock_rule_of(item_id) == DriftTrails.UnlockRule.DAILY:
				return "DAY 7"
			return "AD"
		if CarSkins.unlock_rule_of(item_id) == CarSkins.UnlockRule.COINS and CarSkins.price_of(item_id) > 0:
			return str(CarSkins.price_of(item_id))
		if CarSkins.unlock_rule_of(item_id) == CarSkins.UnlockRule.REWARDED_ADS:
			return "AD"
		return ""

	func _rebuild() -> void:
		for child in get_children():
			remove_child(child)
			child.free()
		_buttons.clear()
		_cells.clear()
		for i in _ids.size():
			var button := Button.new()
			button.text = ""
			button.focus_mode = Control.FOCUS_ALL
			button.clip_contents = true
			button.custom_minimum_size = Vector2(72, CELL_H)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
				button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			var cell := ThumbCell.new()
			cell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(cell)
			button.focus_entered.connect(cell.queue_redraw)
			button.focus_exited.connect(cell.queue_redraw)
			var slot := i
			button.pressed.connect(func() -> void: picked.emit(slot))
			UIEffects.attach_button_juice(button)
			add_child(button)
			_buttons.append(button)
			_cells.append(cell)


class ThumbCell extends Control:
	var item_id: String = ""
	var trails: bool = false
	var selected: bool = false
	var caption: String = ""
	var _font: SystemFont

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_font = SystemFont.new()
		_font.font_weight = 700

	func configure(id: String, on_trails: bool, is_selected: bool, lock_caption: String) -> void:
		item_id = id
		trails = on_trails
		selected = is_selected
		caption = lock_caption
		queue_redraw()

	func _draw() -> void:
		# Same inset on every cell so selected and locked thumbs share one art frame.
		var box := Rect2(Vector2(3, 2), size - Vector2(6, 4))
		if box.size.x < 8.0 or box.size.y < 8.0:
			return
		var fill := Color(0.06, 0.08, 0.12, 1.0)
		var border := Color(0.14, 0.18, 0.24, 1.0)
		var parent_button := get_parent() as Button
		if selected:
			border = Color("#ffc83d")
		elif parent_button != null and parent_button.has_focus():
			border = Color(0.2, 0.85, 0.95, 0.9)
		UITheme.fill_round_rect(self, box, 8.0, border)
		var inner := box.grow(-2.0)
		UITheme.fill_round_rect(self, inner, 6.0, fill)
		const footer_h := 22.0
		var art := Rect2(
			inner.position + Vector2(4, 3),
			Vector2(inner.size.x - 8.0, inner.size.y - footer_h - 4.0)
		)
		if trails:
			var style := DriftTrails.get_trail(item_id)
			var curve := GarageOverlay.diagonal_s_curve(art)
			GarageOverlay.paint_trail_streak(self, style, curve, 0.72)
			var head := curve[curve.size() - 1]
			var car_box := Rect2(head - Vector2(11.0, 13.0), Vector2(22.0, 26.0))
			car_box.position.x = clampf(car_box.position.x, art.position.x, art.end.x - car_box.size.x)
			car_box.position.y = clampf(car_box.position.y, art.position.y, art.end.y - car_box.size.y)
			CarArt.draw_fitted(self, SaveManager.selected_skin, car_box)
		else:
			CarArt.draw_fitted(self, item_id, art)
		if caption.is_empty() or _font == null:
			return
		_draw_lock_badge(inner, caption)

	func _draw_lock_badge(inner: Rect2, cost: String) -> void:
		var gold := Color("#ffc83d")
		var caption_w := _font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var lock_w := 12.0
		var gap := 4.0
		var total := lock_w + gap + caption_w
		var start_x := inner.position.x + (inner.size.x - total) * 0.5
		var lock_at := Vector2(start_x + lock_w * 0.5, inner.end.y - 11.0)
		draw_arc(lock_at + Vector2(0.0, -2.0), 3.4, PI, TAU, 8, gold, 1.6, true)
		UITheme.fill_round_rect(self, Rect2(lock_at.x - 4.4, lock_at.y - 0.4, 8.8, 6.6), 1.4, gold)
		_font.draw_string(
			get_canvas_item(),
			Vector2(start_x + lock_w + gap, inner.end.y - 4.0),
			cost,
			HORIZONTAL_ALIGNMENT_LEFT,
			caption_w + 2.0,
			14,
			gold
		)

class ShowroomStats extends Control:
	var _display := Vector3.ZERO
	var _tween: Tween
	var _font: SystemFont

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 120)
		_font = SystemFont.new()
		_font.font_weight = 700

	func set_ratings(next: Vector3) -> void:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		var from := _display
		if from.is_equal_approx(next):
			_display = next
			queue_redraw()
			return
		_tween = create_tween()
		_tween.tween_method(_blend.bind(from, next), 0.0, 1.0, 0.28)

	func _blend(weight: float, from: Vector3, next: Vector3) -> void:
		_display = from.lerp(next, weight)
		queue_redraw()

	func _draw() -> void:
		if _font == null:
			return
		const label_w := 148.0
		const percent_w := 52.0
		const percent_pad := 10.0
		const segments := 10
		const gap := 2.0
		var names: Array[String] = ["SPEED", "DRIFT CONTROL", "BOOST"]
		var colors: Array[Color] = [Color("#1ad4e6"), Color("#ffc83d"), Color("#2ee6a6")]
		var values: Array[float] = [_display.x, _display.y, _display.z]
		var row_h := size.y / 3.0
		var bar_left := label_w
		var bar_width := maxf(size.x - label_w - percent_w - percent_pad, 0.0)
		var segment_w := (bar_width - gap * float(segments - 1)) / float(segments)
		for i in 3:
			var y := row_h * float(i)
			var value := clampf(values[i], 0.0, 1.0)
			_font.draw_string(
				get_canvas_item(),
				Vector2(0, y + 18.0),
				names[i],
				HORIZONTAL_ALIGNMENT_LEFT,
				label_w,
				14,
				Color(0.78, 0.88, 0.95, 1.0)
			)
			if segment_w > 1.0:
				var filled := value * float(segments)
				for segment in segments:
					var rect := Rect2(
						Vector2(bar_left + float(segment) * (segment_w + gap), y + 10.0),
						Vector2(segment_w, 12.0)
					)
					UITheme.fill_round_rect(self, rect, 2.0, Color(0.08, 0.1, 0.14, 1.0))
					var amount := clampf(filled - float(segment), 0.0, 1.0)
					if amount <= 0.0:
						continue
					var lit := rect
					lit.size.x = maxf(rect.size.x * amount, 1.0)
					UITheme.fill_round_rect(self, lit, 2.0, colors[i])
			_font.draw_string(
				get_canvas_item(),
				Vector2(size.x - percent_w, y + 18.0),
				"%d%%" % int(round(value * 100.0)),
				HORIZONTAL_ALIGNMENT_RIGHT,
				percent_w,
				14,
				Color(0.93, 0.97, 1.0, 1.0)
			)


class ChevronMark extends Control:
	var points_right: bool = true

	func _draw() -> void:
		var mid := size * 0.5
		var dir := 1.0 if points_right else -1.0
		var ink := Color("#062026")
		draw_polyline(PackedVector2Array([
			mid + Vector2(-7.0 * dir, -12.0),
			mid + Vector2(9.0 * dir, 0.0),
			mid + Vector2(-7.0 * dir, 12.0),
		]), ink, 5.0, true)


class SkinPreview extends Control:
	const PREVIEW_SCALE := 2.05
	const TRAILS_SCALE := PREVIEW_SCALE * 0.9
	const TRAILS_DROP_PX := 14.0

	var skin_id: String = ""
	var trail_id: String = ""
	var show_ribbon: bool = false
	var _phase: float = 0.0
	var _bob: float = 0.0
	var _halo_left: Line2D
	var _halo_right: Line2D
	var _core_left: Line2D
	var _core_right: Line2D
	var _car_layer: PreviewCarLayer

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_halo_left = GarageOverlay.make_preview_ribbon(true)
		_halo_right = GarageOverlay.make_preview_ribbon(true)
		_core_left = GarageOverlay.make_preview_ribbon(false)
		_core_right = GarageOverlay.make_preview_ribbon(false)
		add_child(_halo_left)
		add_child(_halo_right)
		add_child(_core_left)
		add_child(_core_right)
		_car_layer = PreviewCarLayer.new()
		_car_layer.host = self
		_car_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_car_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_car_layer)
		_set_ribbons_visible(false)

	func set_preview(next_skin: String, next_trail: String, ribbon: bool) -> void:
		skin_id = next_skin
		trail_id = next_trail
		show_ribbon = ribbon
		_sync_ribbons()
		queue_redraw()
		if _car_layer != null:
			_car_layer.queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_phase += delta * 2.0
		_bob = sin(_phase) * 4.0
		_sync_ribbons()
		if _car_layer != null:
			_car_layer.queue_redraw()

	func _sync_ribbons() -> void:
		if _halo_left == null:
			return
		if skin_id.is_empty() or not show_ribbon:
			_set_ribbons_visible(false)
			return
		_set_ribbons_visible(true)
		var yaw := deg_to_rad(20.0) + sin(_phase * 0.65) * 0.045
		var origin := _trails_origin()
		var style := DriftTrails.get_trail(trail_id)
		var left := GarageOverlay.drift_ribbon(
			origin,
			TRAILS_SCALE,
			yaw,
			Vector2(-16.0, 38.0),
			-1.0
		)
		var right := GarageOverlay.drift_ribbon(
			origin,
			TRAILS_SCALE,
			yaw,
			Vector2(16.0, 38.0),
			1.0
		)
		GarageOverlay.paint_preview_ribbon(_halo_left, style, left, true, 1.2)
		GarageOverlay.paint_preview_ribbon(_halo_right, style, right, true, 1.2)
		GarageOverlay.paint_preview_ribbon(_core_left, style, left, false, 1.2)
		GarageOverlay.paint_preview_ribbon(_core_right, style, right, false, 1.2)
		var pulse := 0.86 + 0.14 * (0.5 + 0.5 * sin(_phase * 2.4))
		_halo_left.modulate.a = pulse
		_halo_right.modulate.a = pulse
		_core_left.modulate.a = pulse
		_core_right.modulate.a = pulse

	func _set_ribbons_visible(show_lines: bool) -> void:
		if _halo_left == null:
			return
		_halo_left.visible = show_lines
		_halo_right.visible = show_lines
		_core_left.visible = show_lines
		_core_right.visible = show_lines

	func _trails_origin() -> Vector2:
		return Vector2(size.x * 0.5, size.y * 0.32 + TRAILS_DROP_PX + _bob)

	func trails_yaw() -> float:
		return deg_to_rad(20.0) + sin(_phase * 0.65) * 0.045


class PreviewCarLayer extends Control:
	var host: SkinPreview

	func _draw() -> void:
		if host == null or host.skin_id.is_empty():
			return
		if not host.show_ribbon:
			var idle_origin := Vector2(size.x * 0.5, size.y * 0.5 + host._bob)
			CarArt.draw(self, host.skin_id, idle_origin, SkinPreview.PREVIEW_SCALE)
			return
		var origin := host._trails_origin()
		var yaw := host.trails_yaw()
		var style := DriftTrails.get_trail(host.trail_id)
		var left := GarageOverlay.drift_ribbon(
			origin,
			SkinPreview.TRAILS_SCALE,
			yaw,
			Vector2(-16.0, 38.0),
			-1.0
		)
		var right := GarageOverlay.drift_ribbon(
			origin,
			SkinPreview.TRAILS_SCALE,
			yaw,
			Vector2(16.0, 38.0),
			1.0
		)
		GarageOverlay.paint_corner_sparks(self, style, left, host._phase)
		GarageOverlay.paint_corner_sparks(self, style, right, host._phase + 0.4)
		CarArt.draw_rotated(self, host.skin_id, origin, SkinPreview.TRAILS_SCALE, yaw)
