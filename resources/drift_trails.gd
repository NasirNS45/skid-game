class_name DriftTrails
extends RefCounted

enum UnlockRule { FREE, COINS, REWARDED_ADS, DAILY }

const STARTER_ID := "classic"


static func all() -> Array[TrailStyle]:
	if _all.is_empty():
		_all = _build()
	return _all


static func ids() -> PackedStringArray:
	var result := PackedStringArray()
	for trail: TrailStyle in all():
		result.append(trail.id)
	return result


static func get_trail(id: String) -> TrailStyle:
	for trail: TrailStyle in all():
		if trail.id == id:
			return trail
	return all()[0]


static func display_name_of(id: String) -> String:
	return get_trail(id).display_name


static func unlock_rule_of(id: String) -> UnlockRule:
	return get_trail(id).unlock_rule


static func price_of(id: String) -> int:
	return get_trail(id).price


static func ads_required_of(id: String) -> int:
	return get_trail(id).ads_required


static func fx_label_of(id: String) -> String:
	return get_trail(id).fx_label


static var _all: Array[TrailStyle] = []


static func _build() -> Array[TrailStyle]:
	var trails: Array[TrailStyle] = []
	trails.append(_make(
		"classic",
		"Classic Smoke",
		UnlockRule.FREE,
		0,
		0,
		7.0,
		Color(0.46, 0.64, 0.74, 0.48),
		Color(0.68, 0.84, 0.92, 0.78),
		18.0,
		Color(0.32, 0.52, 0.62, 0.16),
		Color(0.5, 0.74, 0.84, 0.36),
		"Grey Smoke Ribbon"
	))
	trails.append(_make(
		"cyan",
		"Neon Cyan",
		UnlockRule.COINS,
		200,
		0,
		7.0,
		Color(0.55, 1.0, 1.0, 0.0),
		Color(0.92, 1.0, 1.0, 0.98),
		22.0,
		Color(0.08, 0.72, 1.0, 0.0),
		Color(0.2, 0.9, 1.0, 0.55),
		"Cyan Plasma Ribbon + Sparks"
	))
	trails.append(_make(
		"solar",
		"Solar Blaze",
		UnlockRule.COINS,
		450,
		0,
		7.0,
		Color(1.0, 0.72, 0.16, 0.0),
		Color(1.0, 0.96, 0.62, 0.98),
		22.0,
		Color(1.0, 0.32, 0.04, 0.0),
		Color(1.0, 0.55, 0.08, 0.55),
		"Solar Ember Ribbon + Sparks"
	))
	trails.append(_make(
		"phantom",
		"Phantom Violet",
		UnlockRule.REWARDED_ADS,
		0,
		2,
		7.0,
		Color(1.0, 0.55, 0.98, 0.0),
		Color(1.0, 0.86, 1.0, 0.98),
		22.0,
		Color(0.48, 0.1, 1.0, 0.0),
		Color(0.72, 0.22, 1.0, 0.55),
		"Violet Phantom Ribbon + Sparks"
	))
	trails.append(_make(
		"aurora",
		"Aurora Drift",
		UnlockRule.DAILY,
		0,
		0,
		7.0,
		Color(0.18, 1.0, 0.72, 0.0),
		Color(0.78, 1.0, 0.92, 0.98),
		22.0,
		Color(0.42, 0.18, 1.0, 0.0),
		Color(0.35, 0.95, 0.78, 0.55),
		"Aurora Ribbon + Sparks"
	))
	return trails


static func _make(
	id: String,
	display_name: String,
	rule: UnlockRule,
	price: int,
	ads_required: int,
	width: float,
	tail: Color,
	head: Color,
	halo_width: float,
	halo_tail: Color,
	halo_head: Color,
	fx_label: String
) -> TrailStyle:
	var trail := TrailStyle.new()
	trail.id = id
	trail.display_name = display_name
	trail.unlock_rule = rule
	trail.price = price
	trail.ads_required = ads_required
	trail.width = width
	trail.tail = tail
	trail.head = head
	trail.halo_width = halo_width
	trail.halo_tail = halo_tail
	trail.halo_head = halo_head
	trail.fx_label = fx_label
	return trail


class TrailStyle:
	var id: String = ""
	var display_name: String = ""
	var unlock_rule: UnlockRule = UnlockRule.FREE
	var price: int = 0
	var ads_required: int = 0
	var width: float = 8.0
	var tail: Color = Color(0.2, 0.2, 0.22, 0.2)
	var head: Color = Color(0.15, 0.15, 0.17, 0.9)
	var halo_width: float = 16.0
	var halo_tail: Color = Color(0.2, 0.2, 0.22, 0.0)
	var halo_head: Color = Color(0.35, 0.35, 0.4, 0.35)
	var fx_label: String = ""
