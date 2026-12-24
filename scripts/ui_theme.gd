class_name UITheme
extends RefCounted

## Procedural arcade theme. Cached because it is data, not a node.

const GLASS := Color(0.04, 0.055, 0.09, 0.94)
const TEXT_DARK := Color("#1a1204")
const TEXT_LIGHT := Color("#edf4ff")
const DESIGN_WIDTH := 720.0
const TAP_MIN := 54.0
const TAP_PRIMARY := 56.0
const TAP_HERO := 58.0
const STACK_GAP := 12.0
const HUD_CHROME := 68.0
const MODAL_WIDTH_RATIO := 0.91
const MODAL_MAX_WIDTH := 660.0
const SAFE_TOP := 60
const SAFE_SIDE := 28
const SAFE_BOTTOM := 56
const OVERLAY_DIM := Color(0.02, 0.03, 0.06, 0.75)
const BUTTON_FONT := 24
const BADGE_FONT := 15

static var _theme: Theme
static var _check_on: ImageTexture
static var _check_off: ImageTexture


static func theme() -> Theme:
	if _theme == null:
		_theme = _build_theme()
	return _theme


static func modal_width(view_width: float) -> float:
	return minf(view_width * MODAL_WIDTH_RATIO, MODAL_MAX_WIDTH)


static func apply_modal_width(panel: Control) -> void:
	if panel == null:
		return
	var view_width := DESIGN_WIDTH
	var viewport := panel.get_viewport()
	if viewport != null:
		view_width = viewport.get_visible_rect().size.x
	panel.custom_minimum_size.x = modal_width(view_width)


static func cover_overlay_dim(dim: ColorRect, overlay: Control) -> void:
	if dim == null or overlay == null:
		return
	dim.color = OVERLAY_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var host := overlay.get_parent() as Control
	if host == null:
		dim.offset_left = 0.0
		dim.offset_top = 0.0
		dim.offset_right = 0.0
		dim.offset_bottom = 0.0
		return
	# SafeRoot is inset; push the dim back out so notches stay covered.
	dim.offset_left = -host.offset_left
	dim.offset_top = -host.offset_top
	dim.offset_right = -host.offset_right
	dim.offset_bottom = -host.offset_bottom


static func style_check_button(toggle: CheckButton) -> void:
	if toggle == null:
		return
	toggle.custom_minimum_size.y = TAP_PRIMARY
	toggle.add_theme_font_size_override(&"font_size", BUTTON_FONT)
	toggle.add_theme_constant_override(&"h_separation", 16)
	toggle.add_theme_constant_override(&"check_v_offset", 0)
	toggle.add_theme_icon_override(&"checked", _switch_icon(true))
	toggle.add_theme_icon_override(&"unchecked", _switch_icon(false))
	toggle.add_theme_icon_override(&"checked_disabled", _switch_icon(true))
	toggle.add_theme_icon_override(&"unchecked_disabled", _switch_icon(false))
	var clear := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		toggle.add_theme_stylebox_override(state, clear)


static func glass_panel() -> StyleBoxFlat:
	return _glass(18, 20.0, 18.0)


static func pill_panel() -> StyleBoxFlat:
	return _glass(22, 14.0, 10.0)


static func resume_pill() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.08, 0.13, 0.86)
	box.set_corner_radius_all(22)
	# StyleBoxFlat borders are integer pixels; 2px is the nearest HUD match to 1.5px.
	box.border_color = Color(0.78, 0.9, 0.62, 0.95)
	box.border_width_left = 2
	box.border_width_top = 2
	box.border_width_right = 2
	box.border_width_bottom = 2
	box.content_margin_left = 18.0
	box.content_margin_right = 18.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 4)
	box.anti_aliasing = true
	return box


static func badge_panel(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(12)
	box.border_color = border
	box.border_width_left = 1
	box.border_width_top = 1
	box.border_width_right = 1
	box.border_width_bottom = 1
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	box.anti_aliasing = true
	return box


static func format_meters(amount: int) -> String:
	return "%s m" % format_coins(amount)


static func format_coins(amount: int) -> String:
	var negative := amount < 0
	var digits := str(absi(amount))
	var grouped := ""
	var counted := 0
	for i in range(digits.length() - 1, -1, -1):
		if counted > 0 and counted % 3 == 0:
			grouped = "," + grouped
		grouped = digits.substr(i, 1) + grouped
		counted += 1
	if negative:
		return "-" + grouped
	return grouped


static func lobby_scrim_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.62, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.02, 0.03, 0.06, 0.0),
		Color(0.02, 0.03, 0.06, 0.28),
		Color(0.015, 0.022, 0.045, 0.72),
		Color(0.01, 0.014, 0.03, 0.94),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 16
	texture.height = 256
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	return texture


static func tile_panel() -> StyleBoxFlat:
	return _glass(14, 12.0, 12.0)


static func total_panel() -> StyleBoxFlat:
	var box := _glass(12, 12.0, 6.0)
	box.bg_color = Color(0.18, 0.12, 0.03, 0.94)
	box.border_color = Color("#f5b942")
	box.border_width_left = 2
	box.border_width_top = 2
	box.border_width_right = 2
	box.border_width_bottom = 2
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 2)
	return box


static func alert_pill() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#ff4d5a")
	box.set_corner_radius_all(11)
	box.border_color = Color("#ffd056")
	box.border_width_bottom = 3
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	box.anti_aliasing = true
	return box


static func style_progress(bar: ProgressBar) -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.28, 0.33, 0.42, 1.0)
	background.set_corner_radius_all(8)
	background.anti_aliasing = true
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#f5b942")
	fill.set_corner_radius_all(8)
	fill.anti_aliasing = true
	bar.add_theme_stylebox_override(&"background", background)
	bar.add_theme_stylebox_override(&"fill", fill)
	bar.show_percentage = false


static func fill_round_rect(item: CanvasItem, rect: Rect2, radius: float, color: Color) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	item.draw_rect(
		Rect2(rect.position.x + r, rect.position.y, rect.size.x - r * 2.0, rect.size.y),
		color
	)
	item.draw_rect(
		Rect2(rect.position.x, rect.position.y + r, rect.size.x, rect.size.y - r * 2.0),
		color
	)
	item.draw_circle(rect.position + Vector2(r, r), r, color)
	item.draw_circle(rect.position + Vector2(rect.size.x - r, r), r, color)
	item.draw_circle(rect.position + Vector2(r, rect.size.y - r), r, color)
	item.draw_circle(rect.position + Vector2(rect.size.x - r, rect.size.y - r), r, color)


static func _build_theme() -> Theme:
	var built := Theme.new()
	var font := SystemFont.new()
	font.font_weight = 700
	built.default_font = font
	built.default_font_size = BUTTON_FONT
	built.set_color(&"font_color", &"Label", TEXT_LIGHT)
	_add_button(
		built,
		&"Button",
		Color(0.102, 0.133, 0.200, 0.78),
		Color(0.16, 0.21, 0.30, 0.94),
		Color(0.07, 0.09, 0.13, 0.96),
		Color("#070910"),
		TEXT_LIGHT,
		Color(0.75, 0.86, 1.0, 0.4)
	)
	_add_button(
		built,
		&"GhostButton",
		Color(0.05, 0.12, 0.18, 0.94),
		Color(0.1, 0.22, 0.3, 0.98),
		Color(0.04, 0.09, 0.14, 0.98),
		Color(0.4, 0.92, 1.0, 0.95),
		TEXT_LIGHT,
		Color(0.35, 0.95, 1.0, 0.55),
		true
	)
	_add_button(
		built,
		&"GoldButton",
		Color("#f5b942"),
		Color("#ffd56a"),
		Color("#d9a01a"),
		Color("#8a5a08"),
		TEXT_DARK,
		Color(1.0, 0.78, 0.28, 0.65)
	)
	_add_button(
		built,
		&"CyanButton",
		Color("#1ad4e6"),
		Color("#7aefff"),
		Color("#12b0c4"),
		Color("#0a6e7a"),
		Color("#062026"),
		Color(0.35, 0.95, 1.0, 0.55)
	)
	_add_button(
		built,
		&"MintButton",
		Color("#2ee6a6"),
		Color("#7fffd0"),
		Color("#1cbf88"),
		Color("#0e7a52"),
		Color("#062018"),
		Color(0.45, 1.0, 0.78, 0.5)
	)
	_add_button(
		built,
		&"VioletButton",
		Color("#6d3dff"),
		Color("#8b63ff"),
		Color("#5429d6"),
		Color("#2d1578"),
		TEXT_LIGHT,
		Color(0.62, 0.42, 1.0, 0.5)
	)
	return built


static func _add_button(
	built: Theme,
	type_name: StringName,
	fill: Color,
	hover_fill: Color,
	pressed_fill: Color,
	bevel: Color,
	text_color: Color,
	glow: Color,
	outline: bool = false
) -> void:
	if type_name != &"Button":
		built.set_type_variation(type_name, &"Button")
	var normal := _bevel_box(fill, bevel, 6, 10.0, Color(0, 0, 0, 0))
	var hover := _bevel_box(hover_fill, bevel, 6, 10.0, glow)
	var pressed := _bevel_box(pressed_fill, bevel, 2, 14.0, Color(0, 0, 0, 0))
	var focus := hover.duplicate() as StyleBoxFlat
	focus.shadow_color = glow
	focus.shadow_size = 8
	focus.shadow_offset = Vector2(0, 2)
	var disabled_fill := fill.darkened(0.45)
	disabled_fill.a = fill.a
	var disabled := _bevel_box(disabled_fill, bevel.darkened(0.3), 6, 10.0, Color(0, 0, 0, 0))
	if outline:
		for box: StyleBoxFlat in [normal, hover, pressed, focus, disabled]:
			box.border_width_left = 2
			box.border_width_top = 2
			box.border_width_right = 2
			if box.border_width_bottom < 2:
				box.border_width_bottom = 2
	built.set_stylebox(&"normal", type_name, normal)
	built.set_stylebox(&"hover", type_name, hover)
	built.set_stylebox(&"pressed", type_name, pressed)
	built.set_stylebox(&"focus", type_name, focus)
	built.set_stylebox(&"disabled", type_name, disabled)
	built.set_color(&"font_color", type_name, text_color)
	built.set_color(&"font_hover_color", type_name, text_color)
	built.set_color(&"font_pressed_color", type_name, text_color)
	built.set_color(&"font_focus_color", type_name, text_color)
	var muted := text_color
	muted.a = 0.45
	built.set_color(&"font_disabled_color", type_name, muted)
	built.set_font_size(&"font_size", type_name, BUTTON_FONT)


static func _bevel_box(
	fill: Color,
	bevel: Color,
	bottom: int,
	top_margin: float,
	glow: Color
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(16)
	box.border_color = bevel
	box.border_width_bottom = bottom
	# Top margin grows as the lip shrinks so the label sinks without resizing the button.
	box.content_margin_left = 16.0
	box.content_margin_right = 16.0
	box.content_margin_top = top_margin
	box.content_margin_bottom = 10.0
	box.anti_aliasing = true
	if glow.a > 0.0:
		box.shadow_color = glow
		box.shadow_size = 8
		box.shadow_offset = Vector2(0, 2)
	return box


static func _switch_icon(enabled: bool) -> ImageTexture:
	if enabled and _check_on != null:
		return _check_on
	if not enabled and _check_off != null:
		return _check_off
	var image := Image.create(56, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var track := Color("#2ee6a6") if enabled else Color(0.28, 0.33, 0.42, 1.0)
	_paint_switch_track(image, track)
	var knob_x := 40 if enabled else 16
	_paint_switch_knob(image, knob_x)
	var texture := ImageTexture.create_from_image(image)
	if enabled:
		_check_on = texture
	else:
		_check_off = texture
	return texture


static func _paint_switch_track(image: Image, color: Color) -> void:
	for y in 32:
		for x in 56:
			var px := float(x) + 0.5
			var py := float(y) + 0.5
			var inside := false
			if px >= 16.0 and px <= 40.0 and py >= 4.0 and py <= 28.0:
				inside = true
			elif Vector2(px, py).distance_to(Vector2(16.0, 16.0)) <= 12.0:
				inside = true
			elif Vector2(px, py).distance_to(Vector2(40.0, 16.0)) <= 12.0:
				inside = true
			if inside:
				image.set_pixel(x, y, color)


static func _paint_switch_knob(image: Image, center_x: int) -> void:
	var center := Vector2(float(center_x), 16.0)
	for y in 32:
		for x in 56:
			var dist := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center)
			if dist <= 11.0:
				image.set_pixel(x, y, Color(0.95, 0.98, 1.0, 1.0))
			elif dist <= 12.0:
				image.set_pixel(x, y, Color(0.75, 0.82, 0.9, 1.0))


static func _glass(radius: int, side_margin: float, vertical_margin: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = GLASS
	box.set_corner_radius_all(radius)
	box.border_color = Color(0.45, 0.9, 1.0, 0.72)
	box.border_width_left = 1
	box.border_width_top = 1
	box.border_width_right = 1
	box.border_width_bottom = 1
	box.content_margin_left = side_margin
	box.content_margin_right = side_margin
	box.content_margin_top = vertical_margin
	box.content_margin_bottom = vertical_margin
	box.shadow_color = Color(0, 0, 0, 0.55)
	box.shadow_size = 18
	box.shadow_offset = Vector2(0, 10)
	box.anti_aliasing = true
	return box
