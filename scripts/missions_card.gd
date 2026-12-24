class_name MissionsCard
extends Control

signal claim_requested(slot: int, doubled: bool)

const CARD_HEIGHT := 230.0
const PAD := 14.0
const TITLE_HEIGHT := 22.0
const ROW_HEIGHT := 52.0
const ROW_GAP := 8.0

var _rows: Array[MissionRow] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	custom_minimum_size = Vector2(0, CARD_HEIGHT)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var title := Label.new()
	title.anchor_right = 1.0
	title.offset_left = PAD
	title.offset_top = PAD
	title.offset_right = -PAD
	title.offset_bottom = PAD + TITLE_HEIGHT
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text = "DAILY CHALLENGES"
	title.add_theme_font_size_override(&"font_size", 16)
	title.add_theme_color_override(&"font_color", Color("#9af6ff"))
	add_child(title)
	var row_top := PAD + TITLE_HEIGHT + 8.0
	for slot in 3:
		var row := MissionRow.new()
		row.slot = slot
		row.anchor_right = 1.0
		row.offset_left = PAD
		row.offset_right = -PAD
		row.offset_top = row_top + float(slot) * (ROW_HEIGHT + ROW_GAP)
		row.offset_bottom = row.offset_top + ROW_HEIGHT
		row.claim_requested.connect(_on_row_claim)
		add_child(row)
		_rows.append(row)
	EventBus.missions_changed.connect(refresh)
	refresh()


func refresh() -> void:
	for row: MissionRow in _rows:
		row.bind(
			SaveManager.mission_label(row.slot),
			SaveManager.mission_progress(row.slot),
			SaveManager.mission_target(row.slot),
			SaveManager.mission_reward(row.slot)
		)
	queue_redraw()


func focus_targets() -> Array[Button]:
	var buttons: Array[Button] = []
	for row: MissionRow in _rows:
		if not row.claim_button.visible:
			continue
		buttons.append(row.claim_button)
		buttons.append(row.double_button)
	return buttons


func _draw() -> void:
	var panel := UITheme.glass_panel()
	panel.content_margin_left = PAD
	panel.content_margin_right = PAD
	panel.content_margin_top = PAD
	panel.content_margin_bottom = PAD
	draw_style_box(panel, Rect2(Vector2.ZERO, size))


func _on_row_claim(slot: int, doubled: bool) -> void:
	claim_requested.emit(slot, doubled)


class MissionRow extends Control:
	signal claim_requested(slot: int, doubled: bool)

	var slot: int = 0
	var claim_button: Button
	var double_button: Button
	var _title: Label
	var _reward: Label
	var _bar: RangeBar
	var _progress: int = 0
	var _target: int = 1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false
		var box := HBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.add_theme_constant_override(&"separation", 8)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)
		var title_slot := Control.new()
		title_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_slot.custom_minimum_size = Vector2(0, 36)
		title_slot.clip_contents = true
		title_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(title_slot)
		_title = Label.new()
		_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_title.clip_text = true
		_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_title.add_theme_font_size_override(&"font_size", 16)
		_title.add_theme_color_override(&"font_color", Color(0.9, 0.95, 1, 1))
		title_slot.add_child(_title)
		_bar = RangeBar.new()
		_bar.custom_minimum_size = Vector2(96, 10)
		_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(_bar)
		_reward = Label.new()
		_reward.custom_minimum_size = Vector2(48, 0)
		_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_reward.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_reward.add_theme_font_size_override(&"font_size", 16)
		_reward.add_theme_color_override(&"font_color", Color("#ffc83d"))
		box.add_child(_reward)
		claim_button = _make_button("CLAIM", Color(0.18, 0.72, 0.42, 1))
		double_button = _make_button("2x AD", Color(0.95, 0.72, 0.22, 1))
		claim_button.pressed.connect(_on_claim)
		double_button.pressed.connect(_on_double)
		box.add_child(claim_button)
		box.add_child(double_button)

	func bind(title: String, progress: int, target: int, reward: int) -> void:
		_progress = progress
		_target = maxi(target, 1)
		_reward.text = "+%d" % reward
		_bar.ratio = clampf(float(progress) / float(_target), 0.0, 1.0)
		var ready := progress >= _target
		_title.text = _compact_label(title) if ready else title
		_bar.visible = not ready
		_reward.visible = not ready
		claim_button.visible = ready
		double_button.visible = ready

	func _compact_label(title: String) -> String:
		match title:
			"Collect 30 Coins":
				return "30 Coins"
			"Get 3 Near Misses":
				return "3 Near Misses"
			"Clear 2 Drift Zones":
				return "2 Drift Zones"
			"Reach 300 m in one run":
				return "300 m Run"
			"Trigger 2 Turbo Pads":
				return "2 Turbo Pads"
			"Score 2 Close Calls":
				return "2 Close Calls"
			_:
				return title

	func _on_claim() -> void:
		claim_requested.emit(slot, false)

	func _on_double() -> void:
		claim_requested.emit(slot, true)

	func _make_button(text: String, color: Color) -> Button:
		var button := Button.new()
		button.text = text
		button.visible = false
		button.custom_minimum_size = Vector2(88, UITheme.TAP_MIN)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override(&"font_size", 16)
		button.add_theme_color_override(&"font_color", Color("#062026"))
		var box := StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(10)
		box.content_margin_left = 8.0
		box.content_margin_right = 8.0
		box.content_margin_top = 4.0
		box.content_margin_bottom = 4.0
		for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
			button.add_theme_stylebox_override(state, box)
		return button


class RangeBar extends Control:
	var ratio: float = 0.0:
		set(value):
			ratio = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(96, 10)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var track := Rect2(Vector2.ZERO, size)
		UITheme.fill_round_rect(self, track, 5.0, Color(0.16, 0.34, 0.42, 1.0))
		var fill := track
		fill.size.x = track.size.x * clampf(ratio, 0.0, 1.0)
		if fill.size.x <= 0.0:
			return
		UITheme.fill_round_rect(self, fill, 5.0, Color(0.28, 0.92, 1.0, 1.0))
		var tip := fill
		tip.size.x = minf(fill.size.x, 10.0)
		tip.position.x = fill.end.x - tip.size.x
		UITheme.fill_round_rect(self, tip, 5.0, Color(1.0, 0.84, 0.32, 0.95))
