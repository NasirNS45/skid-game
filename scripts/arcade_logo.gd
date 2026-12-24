class_name ArcadeLogo
extends Control

## Drawn speed-lines plus the SKID wordmark. Sheen is a child so it paints over the type.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	custom_minimum_size = Vector2(0, 112)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", -4)
	add_child(box)
	var font := SystemFont.new()
	font.font_weight = 800
	box.add_child(_word(
		"SKID",
		font,
		64,
		Color("#ffc83d"),
		Color(0.08, 0.42, 0.55, 1),
		14,
		Color(0, 0, 0, 0.92),
		6
	))
	var sheen := SheenSweep.new()
	sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheen)


func _draw() -> void:
	if size.x < 16.0:
		return
	_draw_title_shadow()
	_slash(Vector2(6, 46), 78, 6, Color(0.25, 0.95, 1.0, 0.78))
	_slash(Vector2(20, 68), 48, 4, Color(0.25, 0.95, 1.0, 0.42))
	_slash(Vector2(size.x - 112, 36), 84, 6, Color(1.0, 0.78, 0.22, 0.7))
	_slash(Vector2(size.x - 82, 66), 50, 4, Color(1.0, 0.78, 0.22, 0.4))
	_slash(Vector2(size.x * 0.5 - 18, 14), 36, 3, Color(1, 1, 1, 0.32))


func _draw_title_shadow() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.52)
	for i: int in 7:
		var t := float(i) / 6.0
		var radius := Vector2(lerpf(168.0, 72.0, t), lerpf(52.0, 22.0, t))
		var alpha := lerpf(0.14, 0.48, t)
		var points := PackedVector2Array()
		for step: int in 28:
			var angle := TAU * float(step) / 28.0
			points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
		draw_colored_polygon(points, Color(0.01, 0.015, 0.03, alpha))


func _slash(origin: Vector2, length: float, thickness: float, color: Color) -> void:
	var dir := Vector2(1.0, -0.38).normalized()
	var normal := Vector2(-dir.y, dir.x) * thickness
	var tip := origin + dir * length
	draw_colored_polygon(PackedVector2Array([origin, tip, tip + normal, origin + normal]), color)


func _word(
	text: String,
	font: Font,
	font_size: int,
	color: Color,
	outline: Color,
	outline_size: int,
	shadow: Color,
	shadow_y: int
) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", outline)
	label.add_theme_constant_override(&"outline_size", outline_size)
	label.add_theme_color_override(&"font_shadow_color", shadow)
	label.add_theme_constant_override(&"shadow_offset_x", 0)
	label.add_theme_constant_override(&"shadow_offset_y", shadow_y)
	label.add_theme_constant_override(&"shadow_outline_size", 12)
	return label


class SheenSweep extends Control:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t = fposmod(_t + delta * 0.28, 1.0)
		queue_redraw()

	func _draw() -> void:
		var x := lerpf(-size.x * 0.35, size.x * 1.05, _t)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 0),
			Vector2(x + 26, 0),
			Vector2(x - 4, size.y),
			Vector2(x - 30, size.y),
		]), Color(1, 1, 1, 0.16))
