class_name TrackSelect
extends Control

## Lobby track picker. Selection is static so a retry keeps the same card.

signal closed
signal race_requested

const DEFAULT_ID := "neon"

static var selected_id: String = ""

var _index: int = 0
var _cards: Array[Button] = []
var _best_labels: Array[Label] = []
var _selected_badges: Array[PanelContainer] = []
var _race: Button
var _back: Button
var _dim: ColorRect
var _panel: PanelContainer


static func has_selection() -> bool:
	return not selected_id.is_empty()


static func clear_selection() -> void:
	selected_id = ""


static func palette_index() -> int:
	return _selected_track().palette_index


static func coin_multiplier() -> int:
	if not has_selection():
		return 1
	return maxi(_selected_track().coin_multiplier, 1)


static func speed_multiplier() -> float:
	if not has_selection():
		return 1.0
	return maxf(_selected_track().speed_multiplier, 0.01)


static func road_width() -> float:
	if not has_selection():
		return 250.0
	return maxf(_selected_track().road_width, 1.0)


static func curve_amp_mult() -> float:
	if not has_selection():
		return 1.0
	return maxf(_selected_track().curve_amp_mult, 0.01)


static func curve_freq_mult() -> float:
	if not has_selection():
		return 1.0
	return maxf(_selected_track().curve_freq_mult, 0.01)


static func tracks() -> Array[TrackInfo]:
	return _table()


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func open() -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	refresh_chrome()
	_index = _index_of(selected_id if has_selection() else DEFAULT_ID)
	_refresh()
	_cards[_index].grab_focus()


func refresh_chrome() -> void:
	UITheme.cover_overlay_dim(_dim, self)
	UITheme.apply_modal_width(_panel)


func close() -> void:
	if not visible:
		return
	_on_back()


func _on_back() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()


func _on_race() -> void:
	selected_id = _table()[_index].id
	SaveManager.set_selected_track(selected_id)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	race_requested.emit()


func _on_card(index: int) -> void:
	_index = index
	_refresh()


func _refresh() -> void:
	var list := _table()
	for i in _cards.size():
		var selected := i == _index
		var style := UITheme.glass_panel()
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = 12.0
		style.content_margin_bottom = 12.0
		style.shadow_size = 0
		if selected:
			style.border_color = Color("#ffc83d")
			style.border_width_left = 2
			style.border_width_top = 2
			style.border_width_right = 2
			style.border_width_bottom = 2
		_cards[i].add_theme_stylebox_override(&"normal", style)
		_cards[i].add_theme_stylebox_override(&"hover", style)
		_cards[i].add_theme_stylebox_override(&"pressed", style)
		_cards[i].add_theme_stylebox_override(&"focus", style)
		_selected_badges[i].visible = selected
		var meters := int(SaveManager.track_best(list[i].id) / 10.0)
		_best_labels[i].text = "BEST %s m" % UITheme.format_coins(meters)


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
	title.text = "SELECT TRACK"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 26)
	title.add_theme_color_override(&"font_color", Color("#ffc83d"))
	box.add_child(title)

	var list := _table()
	for i in list.size():
		var card := _make_card(list[i], i)
		box.add_child(card)
		_cards.append(card)

	_race = _make_button("RACE", UITheme.TAP_PRIMARY, &"GoldButton", 22)
	_back = _make_button("BACK", UITheme.TAP_PRIMARY, &"GhostButton", 22)
	box.add_child(_race)
	box.add_child(_back)
	_race.pressed.connect(_on_race)
	_back.pressed.connect(_on_back)
	_wire_focus()
	refresh_chrome()


func _make_card(info: TrackInfo, index: int) -> Button:
	var button := Button.new()
	button.text = ""
	button.clip_text = true
	button.custom_minimum_size = Vector2(0, 132)
	button.focus_mode = Control.FOCUS_ALL
	var body := VBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 14.0
	body.offset_top = 12.0
	body.offset_right = -14.0
	body.offset_bottom = -12.0
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", 8)
	button.add_child(body)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", 8)
	body.add_child(top)
	var name_label := Label.new()
	name_label.text = info.display_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override(&"font_size", 20)
	name_label.add_theme_color_override(&"font_color", Color(0.94, 0.97, 1, 1))
	top.add_child(name_label)
	var selected_fill := Color(0.18, 0.12, 0.03, 0.94)
	var selected_border := Color("#ffc83d")
	var badge := _make_badge("Selected", selected_fill, selected_border, selected_border)
	badge.visible = false
	top.add_child(badge)
	_selected_badges.append(badge)

	var mid := HBoxContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_theme_constant_override(&"separation", 10)
	body.add_child(mid)
	var difficulty_color := _difficulty_color(info.palette_index)
	var difficulty_fill := Color(0.05, 0.07, 0.11, 0.94)
	var difficulty := _make_badge(info.difficulty, difficulty_fill, difficulty_color, difficulty_color)
	mid.add_child(difficulty)
	var preview := MiniTrackPreview.new()
	preview.palette_index = info.palette_index
	preview.road_width = info.road_width
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_child(preview)

	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override(&"separation", 8)
	body.add_child(bottom)
	var best := Label.new()
	best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	best.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	best.add_theme_font_size_override(&"font_size", 15)
	best.add_theme_color_override(&"font_color", Color(0.78, 0.88, 0.95, 1))
	bottom.add_child(best)
	_best_labels.append(best)
	var payout_text := "2x COINS" if info.coin_multiplier > 1 else "1x"
	var payout_color := Color("#ffc83d") if info.coin_multiplier > 1 else Color(0.7, 0.82, 0.9, 1)
	var payout_fill := Color(0.18, 0.12, 0.03, 0.94) if info.coin_multiplier > 1 else Color(0.06, 0.09, 0.13, 0.94)
	var payout := _make_badge(payout_text, payout_fill, payout_color, payout_color)
	bottom.add_child(payout)

	var slot := index
	button.pressed.connect(func() -> void: _on_card(slot))
	UIEffects.attach_button_juice(button)
	return button


func _make_badge(text: String, fill: Color, border: Color, font_color: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override(&"panel", UITheme.badge_panel(fill, border))
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 15)
	label.add_theme_color_override(&"font_color", font_color)
	pill.add_child(label)
	return pill


func _make_button(text: String, height: float, variation: StringName, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, height)
	button.theme = UITheme.theme()
	button.theme_type_variation = variation
	button.add_theme_font_size_override(&"font_size", font_size)
	UIEffects.attach_button_juice(button)
	return button


func _wire_focus() -> void:
	for i in _cards.size():
		var card := _cards[i]
		card.focus_neighbor_left = NodePath("")
		card.focus_neighbor_right = NodePath("")
		card.focus_neighbor_top = _back.get_path() if i == 0 else _cards[i - 1].get_path()
		card.focus_neighbor_bottom = _race.get_path() if i == _cards.size() - 1 else _cards[i + 1].get_path()
	_race.focus_neighbor_top = _cards[_cards.size() - 1].get_path()
	_race.focus_neighbor_bottom = _back.get_path()
	_race.focus_neighbor_left = NodePath("")
	_race.focus_neighbor_right = NodePath("")
	_back.focus_neighbor_top = _race.get_path()
	_back.focus_neighbor_bottom = _cards[0].get_path()
	_back.focus_neighbor_left = NodePath("")
	_back.focus_neighbor_right = NodePath("")


func _index_of(id: String) -> int:
	var list := _table()
	for i in list.size():
		if list[i].id == id:
			return i
	return 0


static func _difficulty_color(index: int) -> Color:
	var colors: Array[Color] = [
		Color("#7aefff"),
		Color("#ffc83d"),
		Color("#ff8a3d"),
		Color("#ff5a6a"),
	]
	return colors[clampi(index, 0, colors.size() - 1)]


static func swatches(index: int) -> Array[Color]:
	var config := load("res://resources/track_config.tres") as TrackConfig
	var border := config.border_color if config != null else Color(0.2, 0.95, 1.0, 1.0)
	var dash := config.dash_color if config != null else Color(0.98, 0.96, 0.9, 0.95)
	var ground := config.grass_color if config != null else Color(0.07, 0.09, 0.08, 1.0)
	var borders: Array[Color] = [
		border,
		Color(0.95, 0.28, 0.72, 1.0),
		Color(0.62, 0.95, 0.22, 1.0),
		Color(1.0, 0.78, 0.28, 1.0),
	]
	var dashes: Array[Color] = [
		dash,
		Color(1.0, 0.82, 0.35, 0.95),
		Color(0.78, 1.0, 0.4, 0.95),
		Color(0.95, 0.28, 0.2, 0.95),
	]
	var grounds: Array[Color] = [
		ground,
		Color(0.1, 0.04, 0.11, 1.0),
		Color(0.04, 0.09, 0.05, 1.0),
		Color(0.11, 0.045, 0.03, 1.0),
	]
	var slot := clampi(index, 0, 3)
	return [borders[slot], dashes[slot], grounds[slot]]


static func asphalt_color() -> Color:
	var config := load("res://resources/track_config.tres") as TrackConfig
	if config != null:
		return config.asphalt_color
	return Color(0.05, 0.07, 0.11, 1.0)


static func _selected_track() -> TrackInfo:
	for info: TrackInfo in _table():
		if info.id == selected_id:
			return info
	return _table()[0]


static func _table() -> Array[TrackInfo]:
	var list: Array[TrackInfo] = []
	list.append(_info("neon", "Neon City", "EASY", 0, 1, 0.85, 275.0, 0.85, 0.85))
	list.append(_info("dusk", "Midnight Strip", "MEDIUM", 1, 1, 0.95, 250.0, 1.0, 1.0))
	list.append(_info("verge", "Verge Gardens", "HARD", 2, 2, 1.0, 235.0, 1.12, 1.12))
	list.append(_info("ember", "Ember Run", "EXPERT", 3, 1, 1.08, 220.0, 1.10, 1.18))
	return list


static func _info(
	id: String,
	display_name: String,
	difficulty: String,
	palette: int,
	multiplier: int,
	speed_multiplier: float,
	road_width: float = 250.0,
	curve_amp_mult: float = 1.0,
	curve_freq_mult: float = 1.0
) -> TrackInfo:
	var info := TrackInfo.new()
	info.id = id
	info.display_name = display_name
	info.difficulty = difficulty
	info.palette_index = palette
	info.coin_multiplier = multiplier
	info.speed_multiplier = speed_multiplier
	info.road_width = road_width
	info.curve_amp_mult = curve_amp_mult
	info.curve_freq_mult = curve_freq_mult
	return info


class TrackInfo:
	var id: String = ""
	var display_name: String = ""
	var difficulty: String = ""
	var palette_index: int = 0
	var coin_multiplier: int = 1
	var speed_multiplier: float = 1.0
	var road_width: float = 250.0
	var curve_amp_mult: float = 1.0
	var curve_freq_mult: float = 1.0


class MiniTrackPreview extends Control:
	var palette_index: int = 0
	var road_width: float = 250.0
	var _rail: Color = Color(0.2, 0.95, 1.0, 1.0)
	var _dash: Color = Color(0.98, 0.96, 0.9, 0.95)
	var _ground: Color = Color(0.07, 0.09, 0.08, 1.0)
	var _asphalt: Color = Color(0.05, 0.07, 0.11, 1.0)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		custom_minimum_size = Vector2(140, 48)
		var colors := TrackSelect.swatches(palette_index)
		_rail = colors[0]
		_dash = colors[1]
		_ground = colors[2]
		_asphalt = TrackSelect.asphalt_color()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		UITheme.fill_round_rect(self, Rect2(Vector2.ZERO, size), 8.0, _ground)
		var center := _centerline()
		var half_width := size.y * 0.28 * (road_width / 250.0)
		var left := _offset_curve(center, half_width)
		var right := _offset_curve(center, -half_width)
		var road := PackedVector2Array()
		for point: Vector2 in left:
			road.append(point)
		for i in range(right.size() - 1, -1, -1):
			road.append(right[i])
		if road.size() >= 3:
			draw_colored_polygon(road, _asphalt)
		var glow := _rail
		glow.a = 0.38
		draw_polyline(left, glow, 5.0, true)
		draw_polyline(right, glow, 5.0, true)
		draw_polyline(left, _rail, 2.0, true)
		draw_polyline(right, _rail, 2.0, true)
		_draw_center_dashes(center, _dash)

	func _centerline() -> PackedVector2Array:
		var points := PackedVector2Array()
		var steps := 18
		for i in steps:
			var t := float(i) / float(steps - 1)
			var x := lerpf(size.x * 0.10, size.x * 0.90, t)
			var y := size.y * 0.5 + sin(t * TAU) * size.y * 0.22
			points.append(Vector2(x, y))
		return points

	func _offset_curve(points: PackedVector2Array, offset: float) -> PackedVector2Array:
		var shifted := PackedVector2Array()
		for i in points.size():
			var prev := points[maxi(i - 1, 0)]
			var next := points[mini(i + 1, points.size() - 1)]
			var tangent := next - prev
			if tangent.length_squared() < 0.0001:
				tangent = Vector2.RIGHT
			else:
				tangent = tangent.normalized()
			var normal := Vector2(-tangent.y, tangent.x)
			shifted.append(points[i] + normal * offset)
		return shifted

	func _draw_center_dashes(points: PackedVector2Array, color: Color) -> void:
		const dash_len := 7.0
		const gap_len := 5.0
		var drawing := true
		var carry := 0.0
		for i in range(points.size() - 1):
			var start: Vector2 = points[i]
			var finish: Vector2 = points[i + 1]
			var segment := finish - start
			var length := segment.length()
			if length <= 0.001:
				continue
			var direction := segment / length
			var traveled := 0.0
			while traveled < length:
				var span := dash_len if drawing else gap_len
				var remain := span - carry
				var step := minf(remain, length - traveled)
				if drawing:
					draw_line(
						start + direction * traveled,
						start + direction * (traveled + step),
						color,
						1.6,
						true
					)
				traveled += step
				carry += step
				if carry + 0.001 >= span:
					drawing = not drawing
					carry = 0.0
