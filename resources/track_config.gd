class_name TrackConfig
extends Resource

@export var road_width: float = 250.0
@export var segment_length: float = 36.0
@export var lookahead_distance: float = 1700.0
@export var cleanup_distance: float = 900.0
@export var straight_runway: float = 600.0
@export var curve_ease_distance: float = 400.0
@export var curve_amplitude: float = 180.0
@export var curve_frequency: float = 0.0042
@export var difficulty_ramp_meters: float = 2500.0
@export var start_speed_scale: float = 0.80
@export var cruise_reach_meters: float = 525.0
@export var max_speed_scale: float = 1.35
@export var max_curve_amplitude_scale: float = 1.2
@export var max_curve_frequency_scale: float = 1.08
@export var graze_band: float = 40.0
@export var graze_enter_time: float = 0.18
@export var graze_reset_time: float = 0.45
@export var coin_spacing: float = 220.0
@export var coin_curve_threshold: float = 1.2
@export var asphalt_color: Color = Color(0.05, 0.07, 0.11, 1.0)
@export var border_color: Color = Color(0.2, 0.95, 1.0, 1.0)
@export var dash_color: Color = Color(0.98, 0.96, 0.9, 0.95)
@export var grass_color: Color = Color(0.07, 0.09, 0.08, 1.0)


func difficulty_t(distance: float) -> float:
	if difficulty_ramp_meters <= 0.0:
		return 1.0
	var meters: float = distance / 10.0
	var t: float = clampf(meters / difficulty_ramp_meters, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func speed_scale_for(distance: float) -> float:
	var meters: float = distance / 10.0
	if cruise_reach_meters <= 0.0:
		return lerpf(1.0, max_speed_scale, _late_speed_t(meters))
	if meters <= cruise_reach_meters:
		var early_t: float = _smoothstep(meters / cruise_reach_meters)
		return lerpf(start_speed_scale, 1.0, early_t)
	return lerpf(1.0, max_speed_scale, _late_speed_t(meters))


func _late_speed_t(meters: float) -> float:
	var span: float = difficulty_ramp_meters - cruise_reach_meters
	if span <= 0.0:
		return 1.0
	return _smoothstep((meters - cruise_reach_meters) / span)


func _smoothstep(t: float) -> float:
	var clamped: float = clampf(t, 0.0, 1.0)
	return clamped * clamped * (3.0 - 2.0 * clamped)


func curve_amplitude_scale_for(distance: float) -> float:
	return lerpf(1.0, max_curve_amplitude_scale, difficulty_t(distance))


func curve_frequency_scale_for(distance: float) -> float:
	return lerpf(1.0, max_curve_frequency_scale, difficulty_t(distance))
