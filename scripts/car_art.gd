class_name CarArt
extends RefCounted

## Shared top-down car draw so the run, lobby, and Garage use one silhouette.


static func draw(item: CanvasItem, skin_id: String, origin: Vector2, car_scale: float) -> Rect2:
	var parts := CarSkins.part_points(skin_id)
	var colors := CarSkins.part_colors(skin_id)
	var bounds := Rect2()
	var started := false
	for i in parts.size():
		var scaled := PackedVector2Array()
		for point: Vector2 in parts[i]:
			var placed := origin + point * car_scale
			scaled.append(placed)
			if not started:
				bounds = Rect2(placed, Vector2.ZERO)
				started = true
			else:
				bounds = bounds.expand(placed)
		item.draw_colored_polygon(scaled, colors[i])
	if not started:
		return Rect2()
	draw_accents(item, skin_id, origin, car_scale)
	return bounds


static func draw_rotated(
	item: CanvasItem,
	skin_id: String,
	origin: Vector2,
	car_scale: float,
	angle: float
) -> Rect2:
	if skin_id.is_empty() or car_scale <= 0.0:
		return Rect2()
	var parts := CarSkins.part_points(skin_id)
	var colors := CarSkins.part_colors(skin_id)
	var bounds := Rect2()
	var started := false
	for i in parts.size():
		var scaled := PackedVector2Array()
		for point: Vector2 in parts[i]:
			var placed := local_to_world(origin, point, car_scale, angle)
			scaled.append(placed)
			if not started:
				bounds = Rect2(placed, Vector2.ZERO)
				started = true
			else:
				bounds = bounds.expand(placed)
		item.draw_colored_polygon(scaled, colors[i])
	if not started:
		return Rect2()
	_draw_accents_rotated(item, origin, car_scale, angle)
	return bounds


static func local_to_world(
	origin: Vector2,
	local: Vector2,
	car_scale: float,
	angle: float
) -> Vector2:
	return origin + (local * car_scale).rotated(angle)


static func draw_accents(item: CanvasItem, skin_id: String, origin: Vector2, car_scale: float) -> void:
	if skin_id.is_empty() or car_scale <= 0.0:
		return
	_draw_accents(item, origin, car_scale)


static func _draw_accents(item: CanvasItem, origin: Vector2, car_scale: float) -> void:
	_draw_accents_rotated(item, origin, car_scale, 0.0)


static func _draw_accents_rotated(
	item: CanvasItem,
	origin: Vector2,
	car_scale: float,
	angle: float
) -> void:
	var rim := Color(0.92, 0.95, 1.0, 0.72)
	var lamp := Color(1.0, 0.96, 0.78, 0.22)
	var hubs: Array[Vector2] = [
		Vector2(-22.2, -24.2),
		Vector2(22.2, -24.2),
		Vector2(-22.2, 26.8),
		Vector2(22.2, 26.8),
	]
	for hub: Vector2 in hubs:
		var center := local_to_world(origin, hub, car_scale, angle)
		item.draw_arc(
			center,
			3.1 * car_scale,
			-2.4 + angle,
			-0.6 + angle,
			10,
			rim,
			maxf(1.1 * car_scale, 1.0),
			true
		)
	item.draw_circle(local_to_world(origin, Vector2(-12.0, -34.2), car_scale, angle), 1.8 * car_scale, lamp)
	item.draw_circle(local_to_world(origin, Vector2(12.0, -34.2), car_scale, angle), 1.8 * car_scale, lamp)


static func draw_fitted(item: CanvasItem, skin_id: String, dest: Rect2) -> void:
	if skin_id.is_empty() or dest.size.x < 4.0 or dest.size.y < 4.0:
		return
	var parts := CarSkins.part_points(skin_id)
	var bounds := Rect2()
	var started := false
	for poly: PackedVector2Array in parts:
		for point: Vector2 in poly:
			if not started:
				bounds = Rect2(point, Vector2.ZERO)
				started = true
			else:
				bounds = bounds.expand(point)
	if not started or bounds.size.x < 0.01 or bounds.size.y < 0.01:
		return
	var fitted := minf(dest.size.x / bounds.size.x, dest.size.y / bounds.size.y)
	var origin := dest.position + (dest.size - bounds.size * fitted) * 0.5 - bounds.position * fitted
	draw(item, skin_id, origin, fitted)
