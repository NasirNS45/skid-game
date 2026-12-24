extends Node

signal crashed
signal run_recorded(distance: float, is_record: bool)
signal distance_changed(distance: float)
signal run_started
signal run_ended
signal coin_collected(base_value: int)
signal run_coins_changed(coins: int)
signal run_breakdown_changed(pickup_coins: int, total_coins: int, drift_distance: float, peak_multiplier: int)
signal multiplier_changed(multiplier: int)
signal multiplier_decay(ratio: float)
signal near_miss(world_position: Vector2, amount: int, multiplier: int)
signal close_call(world_position: Vector2, amount: int, multiplier: int)
signal drift_zone_cleared(world_position: Vector2, amount: int, multiplier: int)
signal sector_cleared(world_position: Vector2, sector_index: int, amount: int)
signal drift_zone_active_changed(active: bool)
signal drift_active_changed(active: bool)
signal drift_intensity_changed(intensity: float)
signal drift_overheat
signal steer_changed(steer: float)
signal turbo_changed(active: bool)
signal turbo_pad_triggered
signal guardrail_brushed(world_position: Vector2, outward_normal: Vector2)
signal missions_changed
signal rank_changed
signal trail_equipped(trail_id: String)
signal wallet_changed(total_coins: int)
signal speed_scale_changed(scale: float)
signal biome_changed(border: Color, dash: Color, ground: Color, grid: Color)
signal skin_equipped(skin_id: String)
signal world_shifted(delta: Vector2)
signal cosmetic_previewed(skin_id: String, trail_id: String, show_ribbon: bool)
signal cosmetic_preview_cleared
