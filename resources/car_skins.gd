class_name CarSkins
extends RefCounted

enum UnlockRule { FREE, COINS, REWARDED_ADS }

static var _all: Array[CarDesign] = []


static func all() -> Array[CarDesign]:
	if _all.is_empty():
		_all = _build()
	return _all


static func get_skin(id: String) -> CarDesign:
	for skin: CarDesign in all():
		if skin.id == id:
			return skin
	return all()[0]


static func ids() -> PackedStringArray:
	var result := PackedStringArray()
	for skin: CarDesign in all():
		result.append(skin.id)
	return result


static func display_name_of(id: String) -> String:
	return get_skin(id).display_name


static func unlock_rule_of(id: String) -> UnlockRule:
	return get_skin(id).unlock_rule


static func price_of(id: String) -> int:
	return get_skin(id).price


static func ads_required_of(id: String) -> int:
	return get_skin(id).ads_required


static func skid_color_of(id: String) -> Color:
	return get_skin(id).skid_color


static func part_points(id: String) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for part: Part in get_skin(id).parts:
		result.append(part.points)
	return result


static func part_colors(id: String) -> Array[Color]:
	var result: Array[Color] = []
	for part: Part in get_skin(id).parts:
		result.append(part.color)
	return result


static func showroom_ratings(id: String) -> Vector3:
	var skin := get_skin(id)
	return Vector3(skin.speed_rating, skin.drift_rating, skin.style_rating)


static func _build() -> Array[CarDesign]:
	var skins: Array[CarDesign] = []
	skins.append(_starter())
	skins.append(_crimson())
	skins.append(_solar())
	skins.append(_phantom())
	skins.append(_apex())
	return skins


static func _make(
	id: String,
	display_name: String,
	rule: UnlockRule,
	price: int,
	ads_required: int,
	skid_color: Color,
	parts: Array[Part],
	speed_rating: float,
	drift_rating: float,
	style_rating: float
) -> CarDesign:
	var skin := CarDesign.new()
	skin.id = id
	skin.display_name = display_name
	skin.unlock_rule = rule
	skin.price = price
	skin.ads_required = ads_required
	skin.skid_color = skid_color
	skin.parts = parts
	skin.speed_rating = speed_rating
	skin.drift_rating = drift_rating
	skin.style_rating = style_rating
	return skin


static func _part(coords: PackedFloat32Array, color: Color) -> Part:
	var part := Part.new()
	var points := PackedVector2Array()
	var i := 0
	while i + 1 < coords.size():
		points.append(Vector2(coords[i], coords[i + 1]))
		i += 2
	part.points = points
	part.color = color
	return part


static func _starter() -> CarDesign:
	var parts := _auto_parts(
		Color(0.1, 0.82, 0.78, 1.0),
		Color(0.04, 0.32, 0.36, 1.0),
		Color(0.72, 0.96, 1.0, 0.95),
		Color(0.18, 0.62, 0.64, 1.0),
		Color(0.96, 0.28, 0.68, 1.0),
		Color(1.0, 0.95, 0.62, 1.0),
		Color(0.96, 0.22, 0.28, 1.0)
	)
	parts.append(_part(PackedFloat32Array([-17, 33, -17, 38, 17, 38, 17, 33]), Color(0.96, 0.28, 0.68, 1.0)))
	return _make(
		"starter",
		"Starter Cyber",
		UnlockRule.FREE,
		0,
		0,
		Color(1.0, 0.25, 0.85, 0.95),
		parts,
		0.42,
		0.48,
		0.40
	)


static func _crimson() -> CarDesign:
	var gold := Color(1.0, 0.8, 0.24, 1.0)
	var parts := _auto_parts(
		Color(0.78, 0.08, 0.14, 1.0),
		Color(0.32, 0.03, 0.06, 1.0),
		Color(0.42, 0.12, 0.16, 0.95),
		Color(0.62, 0.16, 0.18, 1.0),
		gold,
		gold,
		Color(1.0, 0.28, 0.18, 1.0)
	)
	parts.append(_part(PackedFloat32Array([-16, 34, -16, 39, 16, 39, 16, 34]), gold))
	return _make(
		"crimson",
		"Crimson Interceptor",
		UnlockRule.COINS,
		150,
		0,
		Color(1.0, 0.32, 0.16, 0.95),
		parts,
		0.58,
		0.62,
		0.55
	)


static func _solar() -> CarDesign:
	var orange := Color(1.0, 0.4, 0.04, 1.0)
	var parts := _auto_parts(
		Color(1.0, 0.82, 0.08, 1.0),
		Color(0.62, 0.32, 0.02, 1.0),
		Color(0.55, 0.28, 0.06, 0.96),
		Color(1.0, 0.9, 0.42, 1.0),
		orange,
		Color(1.0, 0.98, 0.86, 1.0),
		Color(0.92, 0.18, 0.08, 1.0)
	)
	parts.append(_part(PackedFloat32Array([-15, 33, -15, 38, 15, 38, 15, 33]), orange))
	return _make(
		"solar",
		"Solar Wasp",
		UnlockRule.COINS,
		350,
		0,
		Color(1.0, 0.48, 0.08, 0.95),
		parts,
		0.72,
		0.55,
		0.70
	)


static func _phantom() -> CarDesign:
	var blue := Color(0.22, 0.58, 1.0, 1.0)
	var parts := _auto_parts(
		Color(0.9, 0.94, 0.98, 1.0),
		Color(0.55, 0.64, 0.74, 1.0),
		Color(0.28, 0.52, 0.82, 0.96),
		Color(0.78, 0.86, 0.94, 1.0),
		blue,
		Color(0.86, 0.96, 1.0, 1.0),
		Color(0.95, 0.22, 0.28, 1.0)
	)
	parts.append(_part(PackedFloat32Array([-16, 33, -16, 38, 16, 38, 16, 33]), blue))
	return _make(
		"phantom",
		"Phantom GT",
		UnlockRule.COINS,
		700,
		0,
		Color(0.35, 0.82, 1.0, 0.95),
		parts,
		0.84,
		0.78,
		0.82
	)


static func _apex() -> CarDesign:
	var mint := Color(0.45, 1.0, 0.78, 1.0)
	var parts := _auto_parts(
		Color(0.52, 0.12, 0.98, 1.0),
		Color(0.22, 0.04, 0.42, 1.0),
		Color(0.28, 0.16, 0.52, 0.96),
		Color(0.62, 0.32, 0.92, 1.0),
		mint,
		Color(0.78, 1.0, 0.9, 1.0),
		Color(1.0, 0.28, 0.42, 1.0)
	)
	parts.append(_part(PackedFloat32Array([-16, 33, -16, 38, 16, 38, 16, 33]), mint))
	return _make(
		"apex",
		"Apex Hyper",
		UnlockRule.REWARDED_ADS,
		0,
		2,
		Color(0.45, 1.0, 0.78, 0.95),
		parts,
		0.96,
		0.92,
		0.95
	)


static func _auto_parts(
	body: Color,
	shade: Color,
	glass: Color,
	roof: Color,
	accent: Color,
	headlight: Color,
	taillight: Color
) -> Array[Part]:
	var tire := Color(0.07, 0.08, 0.1, 1.0)
	var hub := Color(0.58, 0.62, 0.68, 1.0)
	var rim := Color(0.86, 0.9, 0.96, 1.0)
	var shine := Color(0.98, 0.99, 1.0, 0.9)
	# Darken the skin glass so the cabin reads as tinted windows, not a painted slab.
	var cabin_glass := glass.lerp(Color(0.03, 0.06, 0.1, glass.a), 0.68)
	cabin_glass.a = 0.94
	var rear_glass := cabin_glass.darkened(0.12)
	var lamp_glow_head := headlight
	lamp_glow_head.a = 0.28
	var lamp_glow_tail := taillight
	lamp_glow_tail.a = 0.26
	var parts: Array[Part] = [
		_part(_shadow_outline(), Color(0.0, 0.0, 0.0, 0.34)),
		_oval(-22.2, -24.2, 6.4, 9.2, tire),
		_oval(22.2, -24.2, 6.4, 9.2, tire),
		_oval(-22.2, 26.8, 6.4, 9.2, tire),
		_oval(22.2, 26.8, 6.4, 9.2, tire),
		_part(_body_outline(true), shade),
		_part(_body_outline(false), body),
		_oval(-22.2, -24.2, 3.3, 4.3, hub),
		_oval(22.2, -24.2, 3.3, 4.3, hub),
		_oval(-22.2, 26.8, 3.3, 4.3, hub),
		_oval(22.2, 26.8, 3.3, 4.3, hub),
		_oval(-22.2, -24.2, 1.9, 2.4, rim),
		_oval(22.2, -24.2, 1.9, 2.4, rim),
		_oval(-22.2, 26.8, 1.9, 2.4, rim),
		_oval(22.2, 26.8, 1.9, 2.4, rim),
		_oval(-23.0, -25.2, 1.2, 1.5, shine),
		_oval(21.4, -25.2, 1.2, 1.5, shine),
		_oval(-23.0, 25.8, 1.2, 1.5, shine),
		_oval(21.4, 25.8, 1.2, 1.5, shine),
		_part(PackedFloat32Array([-9.6, -4.8, -6.0, -23.8, 6.0, -23.8, 9.6, -4.8]), cabin_glass),
		_part(PackedFloat32Array([-9.4, 5.0, -9.8, -3.8, 9.8, -3.8, 9.4, 5.0]), roof),
		_part(PackedFloat32Array([-8.8, 15.0, -8.0, 6.0, 8.0, 6.0, 8.8, 15.0]), rear_glass),
		_part(PackedFloat32Array([-1.7, 29.5, -1.1, -17.5, 1.1, -17.5, 1.7, 29.5]), accent),
		_part(PackedFloat32Array([-14.2, -35.0, -10.0, -36.4, -9.4, -33.0, -13.6, -31.8]), lamp_glow_head),
		_part(PackedFloat32Array([14.2, -35.0, 10.0, -36.4, 9.4, -33.0, 13.6, -31.8]), lamp_glow_head),
		_part(PackedFloat32Array([-13.8, -34.6, -10.4, -35.8, -10.0, -33.4, -13.4, -32.4]), headlight),
		_part(PackedFloat32Array([13.8, -34.6, 10.4, -35.8, 10.0, -33.4, 13.4, -32.4]), headlight),
		_part(PackedFloat32Array([-14.0, 34.8, -9.6, 34.8, -9.4, 37.8, -13.8, 37.8]), lamp_glow_tail),
		_part(PackedFloat32Array([9.6, 34.8, 14.0, 34.8, 13.8, 37.8, 9.4, 37.8]), lamp_glow_tail),
		_part(PackedFloat32Array([-13.4, 35.2, -10.0, 35.2, -9.8, 37.2, -13.2, 37.2]), taillight),
		_part(PackedFloat32Array([10.0, 35.2, 13.4, 35.2, 13.2, 37.2, 9.8, 37.2]), taillight),
	]
	return parts


static func _shadow_outline() -> PackedFloat32Array:
	return PackedFloat32Array([
		-12.0, 43.5, -18.0, 40.5, -23.0, 36.5, -26.0, 32.0,
		-18.5, 32.5, -16.5, 29.0, -16.5, 24.5, -18.5, 21.0, -26.0, 21.5,
		-24.0, 15.0, -20.5, 7.0, -19.5, 0.0, -20.5, -7.0, -24.0, -15.0,
		-26.0, -20.0, -18.5, -20.5, -16.5, -23.5, -16.5, -27.5, -18.5, -31.0, -26.0, -30.5,
		-23.0, -35.5, -16.0, -40.0, -9.0, -43.0, 9.0, -43.0, 16.0, -40.0, 23.0, -35.5,
		26.0, -30.5, 18.5, -31.0, 16.5, -27.5, 16.5, -23.5, 18.5, -20.5, 26.0, -20.0,
		24.0, -15.0, 20.5, -7.0, 19.5, 0.0, 20.5, 7.0, 24.0, 15.0,
		26.0, 21.5, 18.5, 21.0, 16.5, 24.5, 16.5, 29.0, 18.5, 32.5, 26.0, 32.0,
		23.0, 36.5, 18.0, 40.5, 12.0, 43.5,
	])


static func _body_outline(shade: bool) -> PackedFloat32Array:
	# Concave notches are wheel arches; tires are drawn first so they show through.
	if shade:
		return PackedFloat32Array([
			-10.5, 39.2, -15.5, 37.0, -19.5, 34.2, -21.6, 31.0,
			-16.4, 31.2, -14.8, 28.4, -14.8, 25.0, -16.4, 22.4, -21.6, 22.2,
			-20.4, 16.8, -17.6, 8.4, -16.6, 0.0, -17.6, -8.4, -20.4, -16.8,
			-21.6, -20.4, -16.4, -20.6, -14.8, -23.0, -14.8, -26.4, -16.4, -29.0, -21.6, -29.2,
			-19.5, -33.0, -14.0, -36.8, -8.0, -39.0, 8.0, -39.0, 14.0, -36.8, 19.5, -33.0,
			21.6, -29.2, 16.4, -29.0, 14.8, -26.4, 14.8, -23.0, 16.4, -20.6, 21.6, -20.4,
			20.4, -16.8, 17.6, -8.4, 16.6, 0.0, 17.6, 8.4, 20.4, 16.8,
			21.6, 22.2, 16.4, 22.4, 14.8, 25.0, 14.8, 28.4, 16.4, 31.2, 21.6, 31.0,
			19.5, 34.2, 15.5, 37.0, 10.5, 39.2,
		])
	return PackedFloat32Array([
		-11.5, 40.6, -17.0, 38.2, -21.4, 35.2, -23.6, 31.6,
		-17.2, 31.8, -15.4, 28.6, -15.4, 24.8, -17.2, 21.8, -23.6, 21.6,
		-22.2, 16.2, -19.0, 8.0, -18.0, 0.0, -19.0, -8.0, -22.2, -16.2,
		-23.6, -20.0, -17.2, -20.2, -15.4, -22.8, -15.4, -26.6, -17.2, -29.4, -23.6, -29.6,
		-21.4, -33.8, -15.2, -37.8, -8.6, -40.4, 8.6, -40.4, 15.2, -37.8, 21.4, -33.8,
		23.6, -29.6, 17.2, -29.4, 15.4, -26.6, 15.4, -22.8, 17.2, -20.2, 23.6, -20.0,
		22.2, -16.2, 19.0, -8.0, 18.0, 0.0, 19.0, 8.0, 22.2, 16.2,
		23.6, 21.6, 17.2, 21.8, 15.4, 24.8, 15.4, 28.6, 17.2, 31.8, 23.6, 31.6,
		21.4, 35.2, 17.0, 38.2, 11.5, 40.6,
	])


static func _oval(cx: float, cy: float, rx: float, ry: float, color: Color) -> Part:
	var coords := PackedFloat32Array()
	for i in 14:
		var angle := TAU * float(i) / 14.0
		coords.append(cx + cos(angle) * rx)
		coords.append(cy + sin(angle) * ry)
	return _part(coords, color)


class Part extends RefCounted:
	var points: PackedVector2Array = PackedVector2Array()
	var color: Color = Color.WHITE


class CarDesign extends RefCounted:
	var id: String = ""
	var display_name: String = ""
	var unlock_rule: UnlockRule = UnlockRule.FREE
	var price: int = 0
	var ads_required: int = 0
	var skid_color: Color = Color.WHITE
	var parts: Array[Part] = []
	# Garage bars only. Driving still uses CarStats.
	var speed_rating: float = 0.5
	var drift_rating: float = 0.5
	var style_rating: float = 0.5
