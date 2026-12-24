extends Node

const MIX_RATE := 22050.0
const ENGINE_HZ := 62.0
const MAX_VOICES := 8
const UI_TAP_HZ := 1480.0
const TIER_PITCH: Array[float] = [1.0, 1.0, 1.12, 1.26, 1.41]
const MUSIC_BASS: Array[float] = [55.0, 55.0, 65.41, 49.0, 55.0, 73.42, 65.41, 49.0]
const MUSIC_ARP: Array[float] = [220.0, 261.63, 329.63, 392.0, 329.63, 261.63, 246.94, 196.0]
const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const ENGINE_LERP := 8.0
const MUSIC_STEP_SEC := 0.28
@export var drift_heat_pitch_boost: float = 0.28
@export var drift_heat_gain_boost: float = 0.035
@export var overheat_haptic_cooldown: float = 0.45
@export var scrape_sfx_cooldown: float = 0.14
@export var scrape_haptic_cooldown: float = 0.16

var _sfx_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _sfx_playback: AudioStreamGeneratorPlayback
var _music_playback: AudioStreamGeneratorPlayback
var _drifting: bool = false
var _turbo: bool = false
var _run_live: bool = false
var _tier: int = 1
var _speed_scale: float = 1.0
var _drift_intensity: float = 0.0
var _engine_phase: float = 0.0
var _engine_hz: float = ENGINE_HZ
var _engine_gain: float = 0.0
var _music_bass_phase: float = 0.0
var _music_arp_phase: float = 0.0
var _music_time: float = 0.0
var _voices: Array[Voice] = []
var _sfx_ready_at: Dictionary = {}
var _haptic_ready_at: Dictionary = {}
var _gold_overheat_armed: bool = true


func _ready() -> void:
	# Keep mixing while the tree is paused so generator buffers never underrun.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_sfx_player = _make_player(BUS_SFX)
	_music_player = _make_player(BUS_MUSIC)
	_sfx_player.play()
	_music_player.play()
	_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	_music_playback = _music_player.get_stream_playback() as AudioStreamGeneratorPlayback
	apply_saved_settings()
	EventBus.drift_active_changed.connect(_on_drift_active_changed)
	EventBus.drift_intensity_changed.connect(_on_drift_intensity_changed)
	EventBus.drift_overheat.connect(_on_drift_overheat)
	EventBus.multiplier_changed.connect(_on_multiplier_changed)
	EventBus.coin_collected.connect(_on_coin_collected)
	EventBus.near_miss.connect(_on_near_miss)
	EventBus.close_call.connect(_on_close_call)
	EventBus.drift_zone_cleared.connect(_on_drift_zone_cleared)
	EventBus.sector_cleared.connect(_on_sector_cleared)
	EventBus.drift_zone_active_changed.connect(_on_drift_zone_active_changed)
	EventBus.turbo_changed.connect(_on_turbo_changed)
	EventBus.speed_scale_changed.connect(_on_speed_scale_changed)
	EventBus.run_started.connect(_on_run_started)
	EventBus.run_ended.connect(_on_run_ended)
	EventBus.crashed.connect(_on_crashed)
	EventBus.guardrail_brushed.connect(_on_guardrail_brushed)
	AchievementsManager.achievement_claimed.connect(_on_achievement_claimed)
	DailyRewardsManager.reward_claimed.connect(_on_daily_reward_claimed)
	DailyRewardsManager.bonus_claimed.connect(_on_daily_bonus_claimed)


func _exit_tree() -> void:
	_stop_player(_sfx_player)
	_stop_player(_music_player)
	_sfx_playback = null
	_music_playback = null


func apply_saved_settings() -> void:
	_ensure_buses()
	var master_idx := _bus_index(BUS_MASTER)
	var music_idx := _bus_index(BUS_MUSIC)
	var sfx_idx := _bus_index(BUS_SFX)
	AudioServer.set_bus_volume_linear(music_idx, SaveManager.music_volume)
	AudioServer.set_bus_volume_linear(sfx_idx, SaveManager.sfx_volume)
	AudioServer.set_bus_mute(music_idx, SaveManager.music_volume <= 0.0)
	AudioServer.set_bus_mute(
		sfx_idx,
		(not SaveManager.sfx_enabled) or SaveManager.sfx_volume <= 0.0
	)
	AudioServer.set_bus_mute(master_idx, false)


func set_sfx_enabled(enabled: bool) -> void:
	SaveManager.sfx_enabled = enabled
	apply_saved_settings()


func play_ui_tap() -> void:
	if not _try_sfx(&"ui", 0.04):
		return
	_add_voice(UI_TAP_HZ, 0.0, 0.045, 0.12, 0.0, true)
	_haptic_light(&"ui")


func _process(delta: float) -> void:
	_fill_sfx(delta)
	_fill_music(delta)


func _fill_sfx(delta: float) -> void:
	if _sfx_playback == null:
		_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
		if _sfx_playback == null:
			return
	var frames: int = _sfx_playback.get_frames_available()
	if frames <= 0:
		return
	var paused := get_tree() != null and get_tree().paused
	var target_hz := ENGINE_HZ * clampf(_speed_scale, 0.65, 1.8)
	if _turbo:
		target_hz *= 1.08
	var intensity := _drift_intensity
	if _drifting:
		intensity = maxf(intensity, 0.35)
	var target_gain := 0.0
	if _run_live and not paused:
		target_gain = lerpf(0.045, 0.08 + drift_heat_gain_boost, intensity)
		if _turbo:
			target_gain = maxf(target_gain, 0.09)
	target_hz *= 1.0 + intensity * drift_heat_pitch_boost
	var blend := 1.0 - exp(-ENGINE_LERP * delta)
	_engine_hz = lerpf(_engine_hz, target_hz, blend)
	_engine_gain = lerpf(_engine_gain, target_gain, blend)
	var engine_step: float = _engine_hz / MIX_RATE
	for _i in frames:
		var fundamental: float = sin(_engine_phase * TAU)
		var octave: float = sin(_engine_phase * TAU * 2.0) * 0.35
		var sample: float = (fundamental + octave) * _engine_gain
		sample += _mix_voices()
		_engine_phase = fmod(_engine_phase + engine_step, 1.0)
		_sfx_playback.push_frame(Vector2(sample, sample))
	_cull_voices()


func _fill_music(_delta: float) -> void:
	if _music_playback == null:
		_music_playback = _music_player.get_stream_playback() as AudioStreamGeneratorPlayback
		if _music_playback == null:
			return
	var frames: int = _music_playback.get_frames_available()
	if frames <= 0:
		return
	var paused := get_tree() != null and get_tree().paused
	if paused:
		for _i in frames:
			_music_playback.push_frame(Vector2.ZERO)
		return
	var step_count: int = MUSIC_BASS.size()
	for _i in frames:
		_music_time += 1.0 / MIX_RATE
		var step := int(_music_time / MUSIC_STEP_SEC) % step_count
		var bass_hz: float = MUSIC_BASS[step]
		var arp_hz: float = MUSIC_ARP[step]
		var bass: float = sin(_music_bass_phase * TAU) * 0.045
		var arp_env: float = 0.55 + 0.45 * sin(fmod(_music_time, MUSIC_STEP_SEC) / MUSIC_STEP_SEC * PI)
		var arp: float = sin(_music_arp_phase * TAU) * 0.028 * arp_env
		var sample: float = bass + arp
		_music_bass_phase = fmod(_music_bass_phase + bass_hz / MIX_RATE, 1.0)
		_music_arp_phase = fmod(_music_arp_phase + arp_hz / MIX_RATE, 1.0)
		_music_playback.push_frame(Vector2(sample, sample))


func _on_drift_active_changed(active: bool) -> void:
	_drifting = active
	if not active:
		_gold_overheat_armed = true
		if _drift_intensity < 0.05:
			_drift_intensity = 0.0


func _on_drift_intensity_changed(intensity: float) -> void:
	_drift_intensity = clampf(intensity, 0.0, 1.0)


func _on_drift_overheat() -> void:
	if not _run_live or not _gold_overheat_armed:
		return
	_gold_overheat_armed = false
	_vibrate(&"gold_overheat", 14, 0.32, overheat_haptic_cooldown)


func _on_multiplier_changed(multiplier: int) -> void:
	_tier = maxi(multiplier, 1)


func _on_coin_collected(_base_value: int) -> void:
	if not _try_sfx(&"coin", 0.05):
		return
	var start_hz: float = (620.0 + float(_tier - 1) * 90.0) * randf_range(0.95, 1.05)
	_add_voice(start_hz, 140.0, 0.16, 0.32, 0.0, true)
	_haptic_light(&"coin")


func _on_near_miss(_world_position: Vector2, _amount: int, multiplier: int) -> void:
	if not _try_sfx(&"near_miss", 0.08):
		return
	var pitch := _tier_pitch(multiplier)
	_add_voice(540.0 * pitch, -280.0, 0.22, 0.22, 0.65, false)
	_haptic_light(&"near_miss")


func _on_guardrail_brushed(_world_position: Vector2, _outward_normal: Vector2) -> void:
	if not _run_live:
		return
	if not _try_sfx(&"scrape", scrape_sfx_cooldown):
		_vibrate(&"scrape", 12, 0.26, scrape_haptic_cooldown)
		return
	_add_voice(210.0, -80.0, 0.09, 0.16, 0.82, false)
	_vibrate(&"scrape", 12, 0.26, scrape_haptic_cooldown)


func _on_close_call(_world_position: Vector2, _amount: int, multiplier: int) -> void:
	if not _try_sfx(&"close_call", 0.1):
		return
	var pitch := _tier_pitch(multiplier)
	_add_voice(720.0 * pitch, 180.0, 0.16, 0.28, 0.1, true)
	_haptic_medium(&"close_call")


func _on_sector_cleared(_world_position: Vector2, _sector_index: int, _amount: int) -> void:
	if not _try_sfx(&"sector", 0.12):
		return
	_add_voice(494.0, 280.0, 0.22, 0.3, 0.0, true)
	_add_voice(740.0, 140.0, 0.16, 0.2, 0.0, false)
	_haptic_light(&"sector")


func _on_drift_zone_cleared(_world_position: Vector2, _amount: int, multiplier: int) -> void:
	if not _try_sfx(&"zone_clear", 0.12):
		return
	var pitch := _tier_pitch(multiplier)
	_add_voice(480.0 * pitch, 260.0, 0.28, 0.34, 0.0, true)
	_haptic_medium(&"zone_clear")


func _on_drift_zone_active_changed(active: bool) -> void:
	if not active:
		return
	if not _try_sfx(&"zone_enter", 0.2):
		return
	_add_voice(360.0, 220.0, 0.22, 0.26, 0.15, false)
	_haptic_medium(&"zone_enter")


func _on_turbo_changed(active: bool) -> void:
	_turbo = active


func _on_speed_scale_changed(scale: float) -> void:
	_speed_scale = scale


func _on_run_started() -> void:
	_turbo = false
	_drifting = false
	_run_live = true
	_tier = 1
	_speed_scale = 0.65
	_drift_intensity = 0.0
	_gold_overheat_armed = true


func _on_run_ended() -> void:
	_clear_live_run()


func _on_crashed() -> void:
	_clear_live_run()
	if _try_sfx(&"crash", 0.2):
		_add_voice(140.0, -90.0, 0.38, 0.55, 0.9, false)
		_add_voice(90.0, -40.0, 0.22, 0.28, 0.85, false)
	_haptic_scrape(&"crash")


func _on_achievement_claimed(_id: String, _coins: int, _xp: int) -> void:
	if not _try_sfx(&"claim", 0.12):
		return
	_add_voice(520.0, 280.0, 0.24, 0.3, 0.0, true)
	_add_voice(780.0, 160.0, 0.18, 0.2, 0.0, false)
	_haptic_medium(&"claim")


func _on_daily_reward_claimed(_day: int, _coins: int, _trail_id: String) -> void:
	_play_claim_chime()


func _on_daily_bonus_claimed(_coins: int) -> void:
	_play_claim_chime()


func _play_claim_chime() -> void:
	if not _try_sfx(&"daily", 0.12):
		return
	_add_voice(440.0, 320.0, 0.26, 0.32, 0.0, true)
	_haptic_light(&"daily")


func _add_voice(
	hz: float,
	slide_hz: float,
	duration: float,
	env: float,
	noise: float,
	square: bool
) -> void:
	var voice := Voice.new()
	voice.hz = hz
	voice.slide = slide_hz / maxf(duration * MIX_RATE, 1.0)
	voice.env = env
	voice.decay = env / maxf(duration * MIX_RATE, 1.0)
	voice.noise = noise
	voice.square = square
	_voices.append(voice)
	while _voices.size() > MAX_VOICES:
		_voices.pop_front()


func _mix_voices() -> float:
	var mixed: float = 0.0
	for voice: Voice in _voices:
		if voice.env <= 0.001:
			continue
		var tone: float = 1.0 if voice.square and voice.phase < 0.5 else -1.0
		if not voice.square:
			tone = sin(voice.phase * TAU)
		var noisy: float = _voice_noise(voice)
		var shaped: float = lerpf(tone, noisy, voice.noise)
		mixed += shaped * voice.env
		voice.phase = fmod(voice.phase + voice.hz / MIX_RATE, 1.0)
		voice.hz = maxf(voice.hz + voice.slide, 40.0)
		voice.env = maxf(voice.env - voice.decay, 0.0)
	return mixed


func _voice_noise(voice: Voice) -> float:
	# Hash the oscillator phase so noise voices do not call randf_range per sample.
	var hashed := fmod(voice.phase * 12.9898 + voice.hz * 0.013, 1.0)
	return hashed * 2.0 - 1.0


func _tier_pitch(multiplier: int) -> float:
	var tier := clampi(multiplier, 1, TIER_PITCH.size() - 1)
	return TIER_PITCH[tier]


func _try_sfx(event_id: StringName, cooldown_sec: float) -> bool:
	var now := Time.get_ticks_msec()
	var ready_at: int = int(_sfx_ready_at.get(event_id, 0))
	if now < ready_at:
		return false
	_sfx_ready_at[event_id] = now + int(cooldown_sec * 1000.0)
	return true


func _haptic_light(event_id: StringName) -> void:
	_vibrate(event_id, 16, 0.28, 0.08)


func _haptic_medium(event_id: StringName) -> void:
	_vibrate(event_id, 28, 0.55, 0.12)


func _haptic_scrape(event_id: StringName) -> void:
	_vibrate(event_id, 42, 0.72, 0.16)


func _vibrate(event_id: StringName, duration_ms: int, amplitude: float, cooldown_sec: float) -> void:
	if not SaveManager.haptics_enabled:
		return
	if not OS.has_feature("mobile"):
		return
	var now := Time.get_ticks_msec()
	var ready_at: int = int(_haptic_ready_at.get(event_id, 0))
	if now < ready_at:
		return
	_haptic_ready_at[event_id] = now + int(cooldown_sec * 1000.0)
	Input.vibrate_handheld(duration_ms, amplitude)


func _clear_live_run() -> void:
	_run_live = false
	_drifting = false
	_turbo = false
	_drift_intensity = 0.0
	_gold_overheat_armed = true


func _cull_voices() -> void:
	var write := 0
	for read in _voices.size():
		var voice: Voice = _voices[read]
		if voice.env <= 0.001:
			continue
		if write != read:
			_voices[write] = voice
		write += 1
	if write < _voices.size():
		_voices.resize(write)


func _ensure_buses() -> void:
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)


func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, String(bus_name))
	AudioServer.set_bus_send(idx, BUS_MASTER)


func _bus_index(bus_name: StringName) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		return idx
	return AudioServer.get_bus_index(BUS_MASTER)


func _make_player(bus_name: StringName) -> AudioStreamPlayer:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = 0.12
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus_name if AudioServer.get_bus_index(bus_name) >= 0 else BUS_MASTER
	add_child(player)
	return player


func _stop_player(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	player.stop()
	player.stream = null


class Voice:
	var hz: float = 440.0
	var slide: float = 0.0
	var phase: float = 0.0
	var env: float = 0.0
	var decay: float = 0.0
	var noise: float = 0.0
	var square: bool = false
