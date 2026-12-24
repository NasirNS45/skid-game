class_name TutorialController
extends Control

## First-run drift coach. IGNORE visuals so half-screen steering still reaches the car.

signal finished
signal skipped
signal started

enum Beat {
	IDLE,
	WAIT_RIGHT,
	HOLD_RIGHT,
	WAIT_LEFT,
	HOLD_LEFT,
	COIN_ARC,
	EDGE_GRAZE,
	LIVE_HANDOFF,
}

const TOTAL_SECONDS := 15.0
const COIN_SECONDS := 4.0
const GRAZE_SECONDS := 4.0
const HANDOFF_SECONDS := 3.0
const BONUS_COINS := 50
const BANNER_TOP := 80.0
const BANNER_HEIGHT := 60.0
const SKIP_WIDTH := 120.0
const LEFT_ROAD_SHIFT := -1.0
const LEFT_CURVE_FALLBACK := 420.0
const STEER_RIGHT := 1.0
const STEER_LEFT := -1.0
const BANNER_SIDE := 12.0
const BANNER_RIGHT_CLEAR := 92.0

var _steer_hints: SteerHints
var _car: PlayerCar
var _track: TrackGenerator
var _beat: Beat = Beat.IDLE
var _active: bool = false
var _paused_hold: bool = false
var _award_on_finish: bool = false
var _beat_elapsed: float = 0.0
var _drive_elapsed: float = 0.0
var _banner: PanelContainer
var _prompt: Label
var _skip: Button
var _fade_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build()
	EventBus.coin_collected.connect(_on_coin_collected)
	EventBus.near_miss.connect(_on_near_miss)
	EventBus.multiplier_changed.connect(_on_multiplier_changed)
	EventBus.crashed.connect(_on_crashed)


func _process(delta: float) -> void:
	if not _active or _paused_hold:
		return
	if get_tree() != null and get_tree().paused:
		return
	_tick_gates()
	if _waiting_on_hold():
		return
	_beat_elapsed += delta
	_drive_elapsed += delta
	if (
			_drive_elapsed >= TOTAL_SECONDS
			and _beat != Beat.LIVE_HANDOFF
			and _beat != Beat.WAIT_RIGHT
			and _beat != Beat.WAIT_LEFT
	):
		_enter_beat(Beat.LIVE_HANDOFF)
		return
	if _beat_elapsed >= _beat_limit():
		_advance_beat()


func _exit_tree() -> void:
	_release_hold_gate()
	_clear_steer_pulse()


func bind_steer_hints(hints: SteerHints) -> void:
	_steer_hints = hints


func bind_world(car: PlayerCar, track: TrackGenerator) -> void:
	_car = car
	_track = track


func is_active() -> bool:
	return _active


func try_start() -> bool:
	var replay := SaveManager.consume_tutorial_replay()
	if SaveManager.tutorial_completed and not replay:
		return false
	_award_on_finish = not SaveManager.tutorial_completed
	_begin()
	return true


func notify_paused() -> void:
	if not _active:
		_release_hold_gate()
		return
	_paused_hold = true
	_release_hold_gate()
	_skip.visible = false


func notify_resumed() -> void:
	if not _active:
		return
	_paused_hold = false
	_skip.visible = _beat != Beat.LIVE_HANDOFF
	_restore_gate_after_pause()
	_refresh_prompt_chrome()


func abort() -> void:
	_release_hold_gate()
	if not _active:
		return
	_finish_visuals()
	_active = false
	_paused_hold = false
	_beat = Beat.IDLE


func _begin() -> void:
	_kill_fade()
	_release_hold_gate()
	_active = true
	_paused_hold = false
	_beat_elapsed = 0.0
	_drive_elapsed = 0.0
	modulate = Color.WHITE
	visible = true
	_skip.visible = true
	_enter_beat(Beat.WAIT_RIGHT)
	started.emit()


func _enter_beat(beat: Beat) -> void:
	_beat = beat
	_beat_elapsed = 0.0
	match beat:
		Beat.WAIT_RIGHT:
			_set_prompt("FOLLOW THE ROAD")
			_set_gold_side(0.0)
			_release_hold_gate()
		Beat.HOLD_RIGHT:
			_set_prompt("HOLD RIGHT TO DRIFT")
			_set_gold_side(STEER_RIGHT)
			_begin_hold_gate(STEER_RIGHT)
		Beat.WAIT_LEFT:
			_set_prompt("DRIFT THE OUTSIDE LINE FOR COINS")
			_set_gold_side(0.0)
			_release_hold_gate()
		Beat.HOLD_LEFT:
			_set_prompt("HOLD LEFT TO DRIFT")
			_set_gold_side(STEER_LEFT)
			_begin_hold_gate(STEER_LEFT)
		Beat.COIN_ARC:
			_set_prompt("DRIFT THE OUTSIDE LINE FOR COINS")
			_set_gold_side(0.0)
			_release_hold_gate()
		Beat.EDGE_GRAZE:
			_set_prompt("GRAZE THE EDGE FOR COMBOS")
			_set_gold_side(0.0)
			_release_hold_gate()
		Beat.LIVE_HANDOFF:
			_set_prompt("YOU'RE LIVE")
			_set_gold_side(0.0)
			_skip.visible = false
			_release_hold_gate()
			_fade_banner()
		Beat.IDLE:
			pass


func _advance_beat() -> void:
	match _beat:
		Beat.WAIT_RIGHT:
			_enter_beat(Beat.HOLD_RIGHT)
		Beat.HOLD_RIGHT:
			_enter_beat(Beat.WAIT_LEFT)
		Beat.WAIT_LEFT:
			_enter_beat(Beat.HOLD_LEFT)
		Beat.HOLD_LEFT:
			_enter_beat(Beat.COIN_ARC)
		Beat.COIN_ARC:
			_enter_beat(Beat.EDGE_GRAZE)
		Beat.EDGE_GRAZE:
			_enter_beat(Beat.LIVE_HANDOFF)
		Beat.LIVE_HANDOFF:
			_complete()
		Beat.IDLE:
			pass


func _beat_limit() -> float:
	match _beat:
		Beat.COIN_ARC:
			return COIN_SECONDS
		Beat.EDGE_GRAZE:
			return GRAZE_SECONDS
		Beat.LIVE_HANDOFF:
			return HANDOFF_SECONDS
		_:
			return 9999.0


func _tick_gates() -> void:
	if _car == null or _track == null:
		return
	if _beat == Beat.WAIT_RIGHT and _car.get_distance() >= _track.runway_end():
		_enter_beat(Beat.HOLD_RIGHT)
		return
	if _beat == Beat.HOLD_RIGHT and not _car.is_forward_held():
		_advance_beat()
		return
	if _beat == Beat.WAIT_LEFT and _left_curve_ready():
		_enter_beat(Beat.HOLD_LEFT)
		return
	if _beat == Beat.HOLD_LEFT and not _car.is_forward_held():
		_advance_beat()


func _waiting_on_hold() -> bool:
	return _beat == Beat.HOLD_RIGHT or _beat == Beat.HOLD_LEFT


func _left_curve_ready() -> bool:
	# Curvature stays negative through the first right-hand peak, so use road shift instead.
	if _track.road_shift_at_player() <= LEFT_ROAD_SHIFT:
		return true
	return _car.get_distance() >= _track.runway_end() + LEFT_CURVE_FALLBACK


func _complete() -> void:
	if not _active:
		return
	_release_hold_gate()
	if _award_on_finish:
		SaveManager.award_tutorial_bonus(BONUS_COINS)
	else:
		SaveManager.mark_tutorial_completed()
	_award_on_finish = false
	_finish_visuals()
	_active = false
	_beat = Beat.IDLE
	finished.emit()


func _on_skip_pressed() -> void:
	if not _active:
		return
	SaveManager.mark_tutorial_completed()
	_award_on_finish = false
	_release_hold_gate()
	_finish_visuals()
	_active = false
	_beat = Beat.IDLE
	skipped.emit()


func _on_coin_collected(_base_value: int) -> void:
	if not _active or _paused_hold:
		return
	if _beat != Beat.COIN_ARC:
		return
	_advance_beat()


func _on_near_miss(_world_position: Vector2, _amount: int, _multiplier: int) -> void:
	_try_finish_graze()


func _on_multiplier_changed(multiplier: int) -> void:
	if multiplier <= 1:
		return
	_try_finish_graze()


func _try_finish_graze() -> void:
	if not _active or _paused_hold:
		return
	if _beat != Beat.EDGE_GRAZE:
		return
	_advance_beat()


func _on_crashed() -> void:
	abort()


func _begin_hold_gate(required_steer: float) -> void:
	if _car == null:
		return
	_car.begin_hold_gate(required_steer)


func _release_hold_gate() -> void:
	if _car == null:
		return
	_car.clear_hold_gate()


func _restore_gate_after_pause() -> void:
	if _beat == Beat.HOLD_RIGHT:
		_begin_hold_gate(STEER_RIGHT)
		return
	if _beat == Beat.HOLD_LEFT:
		_begin_hold_gate(STEER_LEFT)


func _refresh_prompt_chrome() -> void:
	if _beat == Beat.HOLD_RIGHT:
		_set_gold_side(STEER_RIGHT)
		return
	if _beat == Beat.HOLD_LEFT:
		_set_gold_side(STEER_LEFT)
		return
	_set_gold_side(0.0)


func _finish_visuals() -> void:
	_clear_steer_pulse()
	_kill_fade()
	visible = false
	modulate = Color.WHITE
	if _skip != null:
		_skip.visible = false


func _set_prompt(text: String) -> void:
	if _prompt == null:
		return
	_prompt.text = text


func _set_gold_side(side: float) -> void:
	if _steer_hints == null:
		return
	_steer_hints.set_tutorial_gold_side(side)


func _clear_steer_pulse() -> void:
	_set_gold_side(0.0)


func _fade_banner() -> void:
	_kill_fade()
	modulate = Color.WHITE
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, HANDOFF_SECONDS)


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func _build() -> void:
	_banner = PanelContainer.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_left = BANNER_SIDE
	_banner.offset_right = -BANNER_RIGHT_CLEAR
	_banner.offset_top = BANNER_TOP
	_banner.offset_bottom = BANNER_TOP + BANNER_HEIGHT
	_banner.add_theme_stylebox_override(&"panel", UITheme.pill_panel())
	add_child(_banner)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 10)
	_banner.add_child(row)

	# Keep SKIP on the left so it cannot peek out from behind Pause.
	_skip = Button.new()
	_skip.text = "SKIP"
	_skip.mouse_filter = Control.MOUSE_FILTER_STOP
	_skip.custom_minimum_size = Vector2(SKIP_WIDTH, UITheme.TAP_PRIMARY)
	_skip.theme_type_variation = &"GhostButton"
	_skip.add_theme_font_size_override(&"font_size", 20)
	_skip.focus_mode = Control.FOCUS_ALL
	UIEffects.attach_button_juice(_skip)
	_skip.pressed.connect(_on_skip_pressed)
	row.add_child(_skip)

	_prompt = Label.new()
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.add_theme_font_size_override(&"font_size", 20)
	_prompt.add_theme_color_override(&"font_color", Color("#7aefff"))
	row.add_child(_prompt)

	var skip_balance := Control.new()
	skip_balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_balance.custom_minimum_size = Vector2(SKIP_WIDTH, 0.0)
	row.add_child(skip_balance)
