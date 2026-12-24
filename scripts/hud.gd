class_name DriftHud
extends CanvasLayer

const PLAY_PULSE_SPEED := 2.4
const LOBBY_EXIT_SECONDS := 0.25
const LOBBY_EXIT_SLIDE := 28.0
const BOTTOM_REST_TOP := -710.0
const BOTTOM_REST_BOTTOM := -20.0
const SCRIM_REST_TOP := -790.0
const BEST_NEAR_FRACTION := 0.15
const SHOP_NEAR_COINS := 150
const ACHIEVEMENT_NEAR_RATIO := 0.80
const DailyRewardsModalScene: PackedScene = preload("res://scenes/ui/DailyRewardsModal.tscn")
const AchievementsModalScene: PackedScene = preload("res://scenes/ui/AchievementsModal.tscn")

@onready var _safe_root: Control = $SafeRoot
@onready var _top_bar: HBoxContainer = $SafeRoot/TopBar
@onready var _best_pill: PanelContainer = $SafeRoot/TopBar/BestPill
@onready var _coin_pill: PanelContainer = $SafeRoot/TopBar/CoinPill
@onready var _trophy_icon: VectorIcon = $SafeRoot/TopBar/BestPill/HBox/TrophyIcon
@onready var _rank_box: VBoxContainer = $SafeRoot/TopBar/BestPill/HBox/RankBox
@onready var _rank_name: Label = $SafeRoot/TopBar/BestPill/HBox/RankBox/RankName
@onready var _tier_bar: ProgressBar = $SafeRoot/TopBar/BestPill/HBox/RankBox/TierBar
@onready var _distance_label: Label = $SafeRoot/TopBar/BestPill/HBox/DistanceLabel
@onready var _coin_icon: VectorIcon = $SafeRoot/TopBar/CoinPill/HBox/CoinIcon
@onready var _coin_label: Label = $SafeRoot/TopBar/CoinPill/HBox/CoinLabel
@onready var _multiplier_badge: MultiplierBadge = $SafeRoot/MultiplierBadge
@onready var _settings_button: SettingsButton = $SafeRoot/TopBar/SettingsButton
@onready var _pause_button: PauseButton = $SafeRoot/TopBar/PauseButton
@onready var _settings: SettingsOverlay = $SafeRoot/Settings
@onready var _pause: PauseOverlay = $SafeRoot/Pause
@onready var _start: Control = $SafeRoot/Start
@onready var _scrim: TextureRect = $SafeRoot/Start/Scrim
@onready var _bottom: VBoxContainer = $SafeRoot/Start/Bottom
@onready var _missions: MissionsCard = $SafeRoot/Start/Bottom/MissionsCard
@onready var _daily_button: Button = $SafeRoot/Start/Bottom/MetaRow/DailyButton
@onready var _daily_badge: PanelContainer = $SafeRoot/Start/Bottom/MetaRow/DailyButton/Badge
@onready var _achievements_button: Button = $SafeRoot/Start/Bottom/MetaRow/AchievementsButton
@onready var _achievements_badge: PanelContainer = $SafeRoot/Start/Bottom/MetaRow/AchievementsButton/Badge
@onready var _play_button: Button = $SafeRoot/Start/Bottom/PlayButton
@onready var _start_garage_button: Button = $SafeRoot/Start/Bottom/ActionRow/GarageButton
@onready var _start_trails_button: Button = $SafeRoot/Start/Bottom/ActionRow/TrailsButton
@onready var _garage_badge: PanelContainer = $SafeRoot/Start/Bottom/ActionRow/GarageButton/Badge
@onready var _free_coins_button: Button = $SafeRoot/Start/Bottom/ActionRow/FreeCoinsButton
@onready var _start_remove_button: Button = $SafeRoot/Start/Bottom/RemoveAdsButton
@onready var _game_over: Control = $SafeRoot/GameOver
@onready var _game_over_dim: ColorRect = $SafeRoot/GameOver/Dim
@onready var _results_panel: PanelContainer = $SafeRoot/GameOver/Center/Panel
@onready var _header_label: Label = $SafeRoot/GameOver/Center/Panel/VBox/HeaderLabel
@onready var _distance_value: Label = $SafeRoot/GameOver/Center/Panel/VBox/HeroBlock/DistanceHero
@onready var _record_row: HBoxContainer = $SafeRoot/GameOver/Center/Panel/VBox/HeroBlock/RecordRow
@onready var _best_badge: Label = $SafeRoot/GameOver/Center/Panel/VBox/HeroBlock/RecordRow/BestBadge
@onready var _best_label: Label = $SafeRoot/GameOver/Center/Panel/VBox/HeroBlock/BestLabel
@onready var _nudge_pill: PanelContainer = $SafeRoot/GameOver/Center/Panel/VBox/HeroBlock/NudgePill
@onready var _nudge_label: Label = $SafeRoot/GameOver/Center/Panel/VBox/HeroBlock/NudgePill/NudgeLabel
@onready var _drift_value: Label = $SafeRoot/GameOver/Center/Panel/VBox/DriftRow/Value
@onready var _pickup_value: Label = $SafeRoot/GameOver/Center/Panel/VBox/CoinsRow/Value
@onready var _multiplier_value: Label = $SafeRoot/GameOver/Center/Panel/VBox/MultiplierRow/Value
@onready var _stats_separator: HSeparator = $SafeRoot/GameOver/Center/Panel/VBox/StatsSeparator
@onready var _total_box: PanelContainer = $SafeRoot/GameOver/Center/Panel/VBox/TotalBox
@onready var _total_value: Label = $SafeRoot/GameOver/Center/Panel/VBox/TotalBox/HBox/Value
@onready var _rank_label: Label = $SafeRoot/GameOver/Center/Panel/VBox/RankBox/RankLine/RankLabel
@onready var _xp_label: Label = $SafeRoot/GameOver/Center/Panel/VBox/RankBox/RankLine/XpLabel
@onready var _rank_bar: ProgressBar = $SafeRoot/GameOver/Center/Panel/VBox/RankBox/RankBar
@onready var _button_stack: VBoxContainer = $SafeRoot/GameOver/Center/Panel/VBox/ButtonStack
@onready var _revive_button: Button = $SafeRoot/GameOver/Center/Panel/VBox/ButtonStack/ReviveButton
@onready var _double_button: Button = $SafeRoot/GameOver/Center/Panel/VBox/ButtonStack/DoubleButton
@onready var _retry_button: Button = $SafeRoot/GameOver/Center/Panel/VBox/ButtonStack/RetryButton
@onready var _game_over_garage_button: Button = $SafeRoot/GameOver/Center/Panel/VBox/ButtonStack/BottomRow/GarageButton
@onready var _home_button: Button = $SafeRoot/GameOver/Center/Panel/VBox/ButtonStack/BottomRow/HomeButton
@onready var _game_over_remove_button: Button = $SafeRoot/GameOver/Center/Panel/VBox/ButtonStack/RemoveAdsButton
@onready var _drift_hint: Label = $SafeRoot/DriftHint
@onready var _steer_hints: SteerHints = $SafeRoot/SteerHints
@onready var _splash_fade: SplashFade = $SplashFade
@onready var _garage: GarageOverlay = $SafeRoot/Garage

var _daily_modal: DailyRewardsModal
var _achievements_modal: AchievementsModal
var _achievement_toast: AchievementToast
var _tutorial: TutorialController
var _tutorial_car: PlayerCar
var _resume_countdown: ResumeCountdown
var _status_toast: StatusToast

var _run_coins: int = 0
var _pickup_coins: int = 0
var _drift_distance: float = 0.0
var _peak_multiplier: int = 1
var _run_distance: float = 0.0
var _is_record: bool = false
var _previous_best: float = 0.0
var _shown_total: int = 0
var _count_meters: int = 0
var _count_drift: int = 0
var _count_pickups: int = 0
var _count_total: int = 0
var _revive_used: bool = false
var _coins_doubled: bool = false
var _garage_return: Button
var _play_pulse_time: float = 0.0
var _track_select: TrackSelect
var _combo_callout: FloatingText.ScreenCallout
var _close_callout: FloatingText.ScreenCallout
var _sector_callout: FloatingText.ScreenCallout
var _live_multiplier: int = 1
var _drifting: bool = false
var _in_drift_zone: bool = false
var _paused: bool = false
var _resume_counting: bool = false
var _pending_tutorial_after_resume: bool = false
var _retry_wait_token: int = 0
var _readout_tween: Tween
var _drift_hint_tween: Tween
var _lobby_tween: Tween
var _lobby_exiting: bool = false


func _enter_tree() -> void:
	var root := get_node_or_null("SafeRoot") as Control
	if root == null:
		return
	root.theme = UITheme.theme()


func _notification(what: int) -> void:
	if (
			what == NOTIFICATION_APPLICATION_FOCUS_OUT
			or what == NOTIFICATION_APPLICATION_PAUSED
	):
		_pause_for_interrupt()
		return
	if (
			what == NOTIFICATION_APPLICATION_FOCUS_IN
			or what == NOTIFICATION_APPLICATION_RESUMED
	):
		_unfreeze_resume_countdown()
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_go_back()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	_apply_chrome()
	_dress_lobby_scrim()
	_fit_home_stack()
	_dress_play_button()
	_fit_results_stack()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_hide_game_over()
	_multiplier_badge.set_multiplier(1)
	EventBus.distance_changed.connect(_on_distance_changed)
	EventBus.run_coins_changed.connect(_on_run_coins_changed)
	EventBus.multiplier_changed.connect(_on_multiplier_changed)
	EventBus.multiplier_decay.connect(_on_multiplier_decay)
	EventBus.drift_active_changed.connect(_on_drift_active_changed)
	EventBus.drift_zone_active_changed.connect(_on_drift_zone_active_changed)
	EventBus.close_call.connect(_on_close_call)
	EventBus.sector_cleared.connect(_on_sector_cleared)
	EventBus.run_recorded.connect(_on_run_recorded)
	EventBus.run_breakdown_changed.connect(_on_breakdown)
	EventBus.crashed.connect(_on_crashed)
	EventBus.run_started.connect(_on_run_started)
	EventBus.rank_changed.connect(_on_rank_changed)
	AdManager.rewarded_ad_completed.connect(_on_rewarded)
	AdManager.rewarded_ad_abandoned.connect(_on_rewarded_abandoned)
	AdManager.ad_unavailable.connect(_on_ad_unavailable)
	AdManager.remove_ads_purchased.connect(_on_remove_ads_purchased)
	AdManager.product_price_changed.connect(_on_product_price_changed)
	_play_button.pressed.connect(_on_play_pressed)
	_daily_button.pressed.connect(_on_daily_pressed)
	_achievements_button.pressed.connect(_on_achievements_pressed)
	_start_garage_button.pressed.connect(_on_start_garage_pressed)
	_start_trails_button.pressed.connect(_on_start_trails_pressed)
	_free_coins_button.pressed.connect(_on_free_coins_pressed)
	_revive_button.pressed.connect(_on_revive_pressed)
	_double_button.pressed.connect(_on_double_pressed)
	_game_over_garage_button.pressed.connect(_on_game_over_garage_pressed)
	_home_button.pressed.connect(_on_home_pressed)
	_retry_button.pressed.connect(_on_retry_pressed)
	_start_remove_button.pressed.connect(_on_remove_ads_pressed)
	_game_over_remove_button.pressed.connect(_on_remove_ads_pressed)
	_garage.closed.connect(_on_garage_closed)
	_mount_daily_modal()
	_mount_achievements_modal()
	_mount_achievement_toast()
	_mount_track_select()
	_mount_tutorial()
	_mount_resume_countdown()
	_mount_status_toast()
	DailyRewardsManager.claim_availability_changed.connect(_on_daily_availability_changed)
	DailyRewardsManager.reward_claimed.connect(_on_daily_reward_claimed)
	DailyRewardsManager.bonus_claimed.connect(_on_daily_bonus_claimed)
	AchievementsManager.claim_availability_changed.connect(_on_achievement_availability_changed)
	AchievementsManager.achievement_unlocked.connect(_on_achievement_unlocked)
	AchievementsManager.achievement_claimed.connect(_on_achievement_claimed)
	EventBus.wallet_changed.connect(_on_wallet_changed)
	_track_select.refresh_chrome()
	_mount_callouts()
	_stack_lobby_overlays()
	_settings_button.pressed.connect(_on_settings_pressed)
	_settings.closed.connect(_on_settings_closed)
	_settings.tutorial_replay_requested.connect(_on_tutorial_replay_requested)
	_settings.reset_requested.connect(_on_reset_requested)
	_pause_button.pressed.connect(_on_pause_pressed)
	_pause.resume_requested.connect(_on_pause_resume)
	_pause.settings_requested.connect(_on_pause_settings)
	_pause.home_requested.connect(_on_pause_home)
	_missions.claim_requested.connect(_on_mission_claim)
	var juicy: Array[Button] = [
		_play_button,
		_daily_button,
		_achievements_button,
		_start_garage_button,
		_start_trails_button,
		_free_coins_button,
		_start_remove_button,
		_revive_button,
		_double_button,
		_retry_button,
		_game_over_garage_button,
		_home_button,
		_game_over_remove_button,
	]
	for button: Button in juicy:
		UIEffects.attach_button_juice(button)
	_drift_hint.visible = false
	_steer_hints.hide_hints()
	_refresh_remove_ads()
	_refresh_free_coins_button()
	_refresh_garage_badge()
	_refresh_daily_badge()
	_refresh_achievements_badge()
	if DriftRun.skip_intro:
		_splash_fade.skip()
		_hide_start()
	else:
		_show_start()
		_splash_fade.play()


func _apply_chrome() -> void:
	_best_pill.custom_minimum_size.y = UITheme.HUD_CHROME
	_coin_pill.custom_minimum_size.y = UITheme.HUD_CHROME
	_best_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coin_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_settings_button.custom_minimum_size = Vector2(UITheme.HUD_CHROME, UITheme.HUD_CHROME)
	_settings_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pause_button.custom_minimum_size = Vector2(UITheme.HUD_CHROME, UITheme.HUD_CHROME)
	_pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_trophy_icon.custom_minimum_size = Vector2(44, 44)
	_coin_icon.custom_minimum_size = Vector2(44, 44)
	_rank_name.add_theme_font_size_override(&"font_size", 18)
	_distance_label.add_theme_font_size_override(&"font_size", 28)
	_coin_label.add_theme_font_size_override(&"font_size", 28)
	_top_bar.offset_bottom = 76.0
	_top_bar.add_theme_constant_override(&"separation", 12)
	_best_pill.add_theme_stylebox_override(&"panel", UITheme.pill_panel())
	_coin_pill.add_theme_stylebox_override(&"panel", UITheme.pill_panel())
	var results := UITheme.glass_panel()
	results.content_margin_top = 8.0
	results.content_margin_bottom = 12.0
	results.content_margin_left = 14.0
	results.content_margin_right = 14.0
	results.shadow_size = 8
	results.shadow_offset = Vector2(0, 4)
	_results_panel.add_theme_stylebox_override(&"panel", results)
	_total_box.add_theme_stylebox_override(&"panel", UITheme.total_panel())
	var separator := StyleBoxLine.new()
	separator.color = Color(0.45, 0.9, 1.0, 0.28)
	separator.thickness = 1
	_stats_separator.add_theme_stylebox_override(&"separator", separator)
	_garage_badge.add_theme_stylebox_override(&"panel", UITheme.alert_pill())
	_daily_badge.add_theme_stylebox_override(&"panel", UITheme.alert_pill())
	_achievements_badge.add_theme_stylebox_override(&"panel", UITheme.alert_pill())
	_normalize_lobby_badge(_garage_badge)
	_normalize_lobby_badge(_daily_badge)
	_normalize_lobby_badge(_achievements_badge)
	UITheme.style_progress(_rank_bar)
	UITheme.style_progress(_tier_bar)
	_style_results()


func _style_results() -> void:
	_dress_label(_header_label, Color("#ffc83d"), 30, Color(0.12, 0.06, 0.0, 0.92), 5)
	_dress_label(_distance_value, Color(0.96, 0.98, 1.0, 1.0), 48, Color(0.04, 0.08, 0.12, 0.9), 6)
	_dress_label(_best_badge, Color("#ffd56a"), 18, Color(0.12, 0.06, 0.0, 0.9), 3)
	_best_label.add_theme_color_override(&"font_color", Color(0.72, 0.84, 0.92, 1.0))
	_best_label.add_theme_font_size_override(&"font_size", 18)
	_style_nudge_pill(false)
	_style_stat(_drift_value, Color(0.96, 0.98, 1.0, 1.0), 18)
	_style_stat(_pickup_value, Color("#ffc83d"), 18)
	_style_stat(_multiplier_value, Color("#7aefff"), 18)
	_total_value.add_theme_font_size_override(&"font_size", 24)
	_total_value.add_theme_color_override(&"font_color", Color("#ffe08a"))
	var total_row := _total_value.get_parent()
	if total_row != null and total_row.get_child_count() > 0:
		var total_caption := total_row.get_child(0) as Label
		if total_caption != null:
			total_caption.add_theme_color_override(&"font_color", Color("#ffc83d"))
			total_caption.add_theme_font_size_override(&"font_size", 16)
	_rank_label.add_theme_color_override(&"font_color", Color(0.72, 0.84, 0.92, 1.0))
	_rank_label.add_theme_font_size_override(&"font_size", 14)
	_xp_label.add_theme_font_size_override(&"font_size", 14)
	_rank_bar.custom_minimum_size.y = 10.0
	_total_box.custom_minimum_size.y = 48.0
	_rank_bar.clip_contents = true


func _style_stat(value: Label, color: Color, font_size: int) -> void:
	value.add_theme_color_override(&"font_color", color)
	value.add_theme_font_size_override(&"font_size", font_size)
	var row := value.get_parent()
	if row == null or row.get_child_count() == 0:
		return
	var caption := row.get_child(0) as Label
	if caption == null:
		return
	caption.add_theme_color_override(&"font_color", Color(0.45, 0.82, 0.92, 1.0))
	caption.add_theme_font_size_override(&"font_size", 15)


func _dress_label(label: Label, color: Color, font_size: int, outline: Color, outline_size: int) -> void:
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_outline_color", outline)
	label.add_theme_constant_override(&"outline_size", outline_size)


func _dress_lobby_scrim() -> void:
	if _scrim == null:
		return
	_scrim.texture = UITheme.lobby_scrim_texture()
	_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _fit_home_stack() -> void:
	if _bottom != null:
		_bottom.add_theme_constant_override(&"separation", int(UITheme.STACK_GAP))
		_bottom.offset_left = 12.0
		_bottom.offset_right = -12.0
		_bottom.offset_bottom = -20.0
		_bottom.offset_top = -710.0
	if _scrim != null:
		_scrim.offset_top = -790.0
	_play_button.add_theme_font_size_override(&"font_size", 34)
	_daily_button.add_theme_font_size_override(&"font_size", 18)
	_achievements_button.add_theme_font_size_override(&"font_size", 16)
	_start_garage_button.add_theme_font_size_override(&"font_size", 17)
	_start_trails_button.add_theme_font_size_override(&"font_size", 17)
	_free_coins_button.add_theme_font_size_override(&"font_size", 16)
	_lock_button_height(_play_button, UITheme.TAP_HERO)
	_lock_button_height(_daily_button, UITheme.TAP_MIN)
	_lock_button_height(_achievements_button, UITheme.TAP_MIN)
	_space_daily_button()
	_quiet_daily_glow()
	_lock_button_height(_start_garage_button, UITheme.TAP_MIN, 6.0)
	_lock_button_height(_start_trails_button, UITheme.TAP_MIN, 6.0)
	_lock_button_height(_free_coins_button, UITheme.TAP_MIN, 6.0)
	_lock_button_height(_start_remove_button, UITheme.TAP_MIN)
	_style_remove_ads(_start_remove_button)


func _fit_results_stack() -> void:
	if _button_stack != null:
		_button_stack.add_theme_constant_override(&"separation", int(UITheme.STACK_GAP))
	var results_box := _results_panel.get_node_or_null("VBox") as VBoxContainer
	if results_box != null:
		results_box.add_theme_constant_override(&"separation", 8)
	_revive_button.add_theme_font_size_override(&"font_size", 22)
	_double_button.add_theme_font_size_override(&"font_size", 20)
	_retry_button.add_theme_font_size_override(&"font_size", 24)
	_game_over_garage_button.add_theme_font_size_override(&"font_size", 18)
	_home_button.add_theme_font_size_override(&"font_size", 18)
	_lock_button_height(_revive_button, UITheme.TAP_MIN)
	_lock_button_height(_double_button, UITheme.TAP_MIN)
	_lock_button_height(_retry_button, UITheme.TAP_PRIMARY)
	_lock_button_height(_game_over_garage_button, UITheme.TAP_MIN)
	_lock_button_height(_home_button, UITheme.TAP_MIN)
	_lock_button_height(_game_over_remove_button, UITheme.TAP_MIN)
	_quiet_revive_glow()
	_style_remove_ads(_game_over_remove_button)
	UITheme.apply_modal_width(_results_panel)


func _quiet_revive_glow() -> void:
	for state: StringName in [&"hover", &"focus"]:
		var style := _revive_button.get_theme_stylebox(state)
		if not (style is StyleBoxFlat):
			continue
		var flat := style.duplicate() as StyleBoxFlat
		flat.shadow_size = 4
		flat.shadow_color = Color(0.45, 1.0, 0.78, 0.28)
		_revive_button.add_theme_stylebox_override(state, flat)


func _style_remove_ads(button: Button) -> void:
	var ink := Color(0.9, 0.98, 1.0, 1.0)
	button.add_theme_font_size_override(&"font_size", 18)
	button.add_theme_color_override(&"font_color", ink)
	button.add_theme_color_override(&"font_hover_color", ink)
	button.add_theme_color_override(&"font_pressed_color", ink)
	button.add_theme_color_override(&"font_focus_color", ink)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var style := button.get_theme_stylebox(state)
		if not (style is StyleBoxFlat):
			continue
		var flat := style.duplicate() as StyleBoxFlat
		var fill := Color(0.12, 0.36, 0.48, 0.98)
		if state == &"hover" or state == &"focus":
			fill = Color(0.18, 0.48, 0.6, 1.0)
		elif state == &"pressed":
			fill = Color(0.08, 0.26, 0.36, 1.0)
		elif state == &"disabled":
			fill = Color(0.08, 0.16, 0.22, 0.7)
		flat.bg_color = fill
		flat.border_color = Color(0.62, 0.97, 1.0, 1.0)
		flat.border_width_left = 2
		flat.border_width_top = 2
		flat.border_width_right = 2
		flat.border_width_bottom = 2
		flat.shadow_size = 0
		button.add_theme_stylebox_override(state, flat)


func _lock_button_height(button: Button, height: float, side_margin: float = -1.0) -> void:
	button.custom_minimum_size.y = height
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var style := button.get_theme_stylebox(state)
		if style == null:
			continue
		var copy := style.duplicate()
		if copy is StyleBoxFlat:
			var flat := copy as StyleBoxFlat
			flat.content_margin_top = 6.0
			flat.content_margin_bottom = 6.0
			if side_margin >= 0.0:
				flat.content_margin_left = side_margin
				flat.content_margin_right = side_margin
			button.add_theme_stylebox_override(state, flat)


func _dress_play_button() -> void:
	var parent := _play_button.get_parent()
	if parent == null:
		return
	var pad := MarginContainer.new()
	pad.name = "PlayRowPad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override(&"margin_left", 22)
	pad.add_theme_constant_override(&"margin_right", 22)
	# One VBox gap plus this pad keeps 12-16px of air above the focused PLAY glow.
	pad.add_theme_constant_override(&"margin_top", 14)
	var row := HBoxContainer.new()
	row.name = "PlayRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	pad.add_child(row)
	var index := _play_button.get_index()
	parent.add_child(pad)
	parent.move_child(pad, index)
	parent.remove_child(_play_button)
	_play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := LobbyChevron.new()
	left.points_right = false
	left.custom_minimum_size = Vector2(44, UITheme.TAP_HERO)
	var right := LobbyChevron.new()
	right.points_right = true
	right.custom_minimum_size = Vector2(44, UITheme.TAP_HERO)
	row.add_child(left)
	row.add_child(_play_button)
	row.add_child(right)
	var gap := Control.new()
	gap.name = "PlayGap"
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(0, 12)
	parent.add_child(gap)
	parent.move_child(gap, pad.get_index() + 1)


func _apply_safe_area() -> void:
	var top: int = UITheme.SAFE_TOP + 10
	var side: int = UITheme.SAFE_SIDE
	var right: int = UITheme.SAFE_SIDE
	var bottom: int = UITheme.SAFE_BOTTOM
	var win: Vector2i = DisplayServer.window_get_size()
	if win.x > 0 and win.y > 0:
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var scale_x: float = UITheme.DESIGN_WIDTH / float(win.x)
		side = maxi(UITheme.SAFE_SIDE, int(float(safe.position.x) * scale_x))
		top = maxi(UITheme.SAFE_TOP, int(float(safe.position.y) * scale_x)) + 10
		right = maxi(UITheme.SAFE_SIDE, int(float(win.x - safe.end.x) * scale_x))
		bottom = maxi(UITheme.SAFE_BOTTOM, int(float(win.y - safe.end.y) * scale_x))
	_safe_root.offset_left = side
	_safe_root.offset_top = top
	_safe_root.offset_right = -right
	_safe_root.offset_bottom = -bottom
	if _top_bar != null:
		# Extra inset keeps Pause fully on-screen and stops chrome peeking past it.
		_top_bar.offset_right = -12.0
	if _bottom != null:
		_bottom.offset_left = 12.0
		_bottom.offset_right = -12.0
		_bottom.offset_bottom = -20.0
	_refresh_overlay_chrome()


func _refresh_overlay_chrome() -> void:
	UITheme.cover_overlay_dim(_game_over_dim, _game_over)
	UITheme.apply_modal_width(_results_panel)
	if _garage != null:
		_garage.refresh_chrome()
	if _settings != null:
		_settings.refresh_chrome()
	if _pause != null:
		_pause.refresh_chrome()
	if _track_select != null:
		_track_select.refresh_chrome()
	if _daily_modal != null:
		_daily_modal.refresh_chrome()
	if _achievements_modal != null:
		_achievements_modal.refresh_chrome()


func _process(delta: float) -> void:
	_pulse_play_button(delta)


func _lobby_blocking() -> bool:
	return _start.visible and not _lobby_exiting


func _on_distance_changed(distance: float) -> void:
	if _lobby_blocking():
		return
	_distance_label.text = UITheme.format_meters(int(distance / 10.0))


func _on_run_coins_changed(coins: int) -> void:
	_run_coins = coins
	if _lobby_blocking():
		_show_home_stats()
		return
	_coin_label.text = UITheme.format_coins(coins)


func _on_multiplier_changed(multiplier: int) -> void:
	_live_multiplier = maxi(multiplier, 1)
	if _lobby_blocking() or _game_over.visible:
		_multiplier_badge.set_multiplier(1)
		if _combo_callout != null:
			_combo_callout.hide_callout()
		return
	_multiplier_badge.set_multiplier(multiplier)
	_sync_combo()


func _on_drift_active_changed(active: bool) -> void:
	_drifting = active
	_sync_combo()


func _on_drift_zone_active_changed(active: bool) -> void:
	_in_drift_zone = active
	_sync_combo()


func _on_close_call(_world_position: Vector2, amount: int, _multiplier: int) -> void:
	if _lobby_blocking() or _game_over.visible or _paused:
		return
	_close_callout.flash("CLOSE CALL! +%d" % amount)


func _on_sector_cleared(_world_position: Vector2, sector_index: int, amount: int) -> void:
	if _lobby_blocking() or _game_over.visible or _paused:
		return
	if _sector_callout == null:
		return
	var paid := amount * maxi(TrackSelect.coin_multiplier(), 1)
	_sector_callout.flash("SECTOR %d  +%d" % [sector_index, paid])


func _sync_combo() -> void:
	if _combo_callout == null:
		return
	if (
			not _drifting
			or not _in_drift_zone
			or _paused
			or _lobby_blocking()
			or _game_over.visible
	):
		_combo_callout.hide_callout()
		return
	var tier := maxi(_live_multiplier, 1)
	var amount := TrackGenerator.ZONE_POINTS * tier
	_combo_callout.hold_drift("+%d DRIFT x%d" % [amount, tier], tier)


func _hide_callouts() -> void:
	if _combo_callout != null:
		_combo_callout.hide_callout()
	if _close_callout != null:
		_close_callout.hide_callout()
	if _sector_callout != null:
		_sector_callout.hide_callout()
	if _achievement_toast != null:
		_achievement_toast.clear_queue()


func _reset_callout_state() -> void:
	_drifting = false
	_in_drift_zone = false
	_hide_callouts()


func _mount_callouts() -> void:
	_combo_callout = _place_callout(176.0, 248.0)
	# Badge ends near y 164 after the taller HUD. Keep this band under it and above the car.
	_close_callout = _place_callout(260.0, 320.0)
	_sector_callout = _place_callout(328.0, 388.0)


func _place_callout(top: float, bottom: float) -> FloatingText.ScreenCallout:
	var callout := FloatingText.ScreenCallout.new()
	callout.set_anchors_preset(Control.PRESET_CENTER_TOP)
	callout.offset_left = -240.0
	callout.offset_right = 240.0
	callout.offset_top = top
	callout.offset_bottom = bottom
	callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(callout)
	return callout


func _on_multiplier_decay(ratio: float) -> void:
	if _lobby_blocking() or _game_over.visible:
		return
	_multiplier_badge.set_ratio(ratio)


func _on_run_recorded(distance: float, is_record: bool) -> void:
	_run_distance = distance
	_is_record = is_record
	# Snapshot before SaveManager writes the new best so BEST: still shows the old mark.
	_previous_best = SaveManager.best_distance
	if TrackSelect.has_selection():
		_previous_best = SaveManager.track_best(TrackSelect.selected_id)


func _on_breakdown(pickup_coins: int, total_coins: int, drift_distance: float, peak_multiplier: int) -> void:
	_pickup_coins = pickup_coins
	_drift_distance = drift_distance
	_peak_multiplier = maxi(peak_multiplier, 1)
	_run_coins = total_coins
	if not _game_over.visible:
		return
	_multiplier_value.text = "x%d" % _peak_multiplier
	_count_drift = int(drift_distance / 10.0)
	_count_pickups = pickup_coins
	_count_total = total_coins
	if _readout_tween != null and _readout_tween.is_valid():
		return
	_drift_value.text = UITheme.format_meters(_count_drift)
	_pickup_value.text = "+%s" % UITheme.format_coins(pickup_coins)
	if total_coins == _shown_total:
		_total_value.text = "%s COINS" % UITheme.format_coins(total_coins)
		return
	_tween_total(_shown_total, total_coins)


func _on_crashed() -> void:
	_abort_tutorial()
	_clear_pause()
	_show_game_over()


func _on_run_started() -> void:
	_reset_run_hud_flags()
	_reset_callout_state()
	_live_multiplier = 1
	_show_run_distance()
	_distance_label.text = UITheme.format_meters(0)
	_coin_label.text = "0"
	_multiplier_badge.set_multiplier(1)
	_set_run_chrome(true)
	_steer_hints.reset_for_run()
	_steer_hints.show_for_run()
	_kill_drift_hint()
	if _tutorial != null and _tutorial.try_start():
		_drift_hint.visible = false
		return
	if SaveManager.best_distance >= 20.0:
		_drift_hint.visible = false
		return
	_drift_hint.visible = true
	_drift_hint.modulate.a = 1.0
	_drift_hint_tween = create_tween()
	_drift_hint_tween.tween_property(_drift_hint, "modulate:a", 0.0, 3.0)
	_drift_hint_tween.tween_callback(_drift_hint.hide)


func _on_settings_pressed() -> void:
	if AdManager.is_busy():
		return
	_settings.open()


func _on_tutorial_replay_requested() -> void:
	SaveManager.request_tutorial_replay()


func _on_reset_requested() -> void:
	if AdManager.is_busy():
		return
	SaveManager.reset_to_new_user()
	AudioManager.apply_saved_settings()
	TrackSelect.clear_selection()
	AdManager.restore_purchases()
	_leave_to_lobby()


func _on_settings_closed() -> void:
	if _paused and SaveManager.tutorial_replay_requested:
		_pending_tutorial_after_resume = true
		if _pause != null:
			_pause.close()
		_start_resume_countdown()
		return
	if _paused:
		_pause.open()
		return
	if _settings_button.visible:
		_settings_button.grab_focus()


func _mount_daily_modal() -> void:
	_daily_modal = DailyRewardsModalScene.instantiate() as DailyRewardsModal
	_safe_root.add_child(_daily_modal)
	_daily_modal.closed.connect(_on_daily_closed)


func _mount_achievements_modal() -> void:
	_achievements_modal = AchievementsModalScene.instantiate() as AchievementsModal
	_safe_root.add_child(_achievements_modal)
	_achievements_modal.closed.connect(_on_achievements_closed)


func _mount_achievement_toast() -> void:
	_achievement_toast = AchievementToast.new()
	_safe_root.add_child(_achievement_toast)


func _space_daily_button() -> void:
	var parent := _daily_button.get_parent()
	if parent == null:
		return
	var stack := parent.get_parent()
	if stack == null or stack.get_node_or_null("DailyGap") != null:
		return
	var gap := Control.new()
	gap.name = "DailyGap"
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(0, 10)
	stack.add_child(gap)
	stack.move_child(gap, parent.get_index())


func _quiet_daily_glow() -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var style := _daily_button.get_theme_stylebox(state)
		if not (style is StyleBoxFlat):
			continue
		var flat := style.duplicate() as StyleBoxFlat
		flat.shadow_size = 3
		flat.shadow_color = Color(0.35, 0.95, 1.0, 0.22)
		_daily_button.add_theme_stylebox_override(state, flat)


func _on_daily_pressed() -> void:
	if AdManager.is_busy():
		return
	_daily_modal.open()
	_refresh_daily_badge()


func _on_daily_closed() -> void:
	_refresh_daily_badge()
	if _lobby_blocking():
		_show_home_stats()
		_refresh_garage_badge()
	if _daily_button.visible:
		_daily_button.grab_focus()


func _on_achievements_pressed() -> void:
	if AdManager.is_busy():
		return
	_achievements_modal.open()
	_refresh_achievements_badge()


func _on_achievements_closed() -> void:
	_refresh_achievements_badge()
	if _lobby_blocking():
		_show_home_stats()
		_refresh_garage_badge()
	if _achievements_button.visible:
		_achievements_button.grab_focus()


func _on_achievement_availability_changed(_has_unclaimed: bool) -> void:
	_refresh_achievements_badge()


func _on_achievement_unlocked(id: String, title: String, reward_coins: int) -> void:
	_refresh_achievements_badge()
	if _achievement_toast == null:
		return
	if _lobby_blocking() or _game_over.visible:
		return
	_achievement_toast.enqueue(id, title, reward_coins)


func _on_achievement_claimed(_id: String, _coins: int, _xp: int) -> void:
	_refresh_achievements_badge()
	_refresh_garage_badge()
	if _lobby_blocking():
		_show_home_stats()
	if _game_over.visible:
		_refresh_rank()


func _on_daily_availability_changed(_can_claim: bool) -> void:
	_refresh_daily_badge()


func _on_daily_reward_claimed(_day: int, _coins: int, _trail_id: String) -> void:
	_refresh_daily_badge()
	_refresh_garage_badge()
	if _lobby_blocking():
		_show_home_stats()


func _on_daily_bonus_claimed(_coins: int) -> void:
	_refresh_garage_badge()
	if _lobby_blocking():
		_show_home_stats()


func _on_wallet_changed(_total_coins: int) -> void:
	if _lobby_blocking():
		_show_home_stats()
	_refresh_garage_badge()


func _refresh_daily_badge() -> void:
	var modal_open := _daily_modal != null and _daily_modal.visible
	var show := DailyRewardsManager.can_claim() and not modal_open
	if show and _daily_badge.visible:
		return
	_daily_badge.visible = show
	UIEffects.kill(_daily_badge)
	_daily_badge.scale = Vector2.ONE
	if not show:
		return
	UIEffects.loop_scale(_daily_badge, 1.08, 0.42)


func _refresh_achievements_badge() -> void:
	var modal_open := _achievements_modal != null and _achievements_modal.visible
	var show := AchievementsManager.has_unclaimed() and not modal_open
	if show and _achievements_badge.visible:
		return
	_achievements_badge.visible = show
	UIEffects.kill(_achievements_badge)
	_achievements_badge.scale = Vector2.ONE
	if not show:
		return
	UIEffects.loop_scale(_achievements_badge, 1.08, 0.42)


func _on_play_pressed() -> void:
	if AdManager.is_busy():
		return
	_track_select.open()


func _mount_track_select() -> void:
	_track_select = TrackSelect.new()
	_track_select.name = "TrackSelect"
	_safe_root.add_child(_track_select)
	_track_select.race_requested.connect(_on_track_race)
	_track_select.closed.connect(_on_track_closed)


func _mount_tutorial() -> void:
	_tutorial = TutorialController.new()
	_safe_root.add_child(_tutorial)
	# Keep pause, settings, and game-over above the coach so SKIP never covers those sheets.
	_safe_root.move_child(_tutorial, _pause.get_index())
	_tutorial.bind_steer_hints(_steer_hints)
	_tutorial.finished.connect(_on_tutorial_speed_ease)
	_tutorial.skipped.connect(_on_tutorial_speed_ease)


func _mount_resume_countdown() -> void:
	_resume_countdown = ResumeCountdown.new()
	_resume_countdown.name = "ResumeCountdown"
	_safe_root.add_child(_resume_countdown)
	_resume_countdown.finished.connect(_on_resume_countdown_finished)
	_resume_countdown.skip_requested.connect(_on_resume_countdown_skipped)


func _mount_status_toast() -> void:
	_status_toast = StatusToast.new()
	_status_toast.name = "StatusToast"
	_safe_root.add_child(_status_toast)


func _show_status(message: String) -> void:
	if _status_toast == null:
		return
	_status_toast.show_message(message)


func bind_tutorial_world(car: PlayerCar, track: TrackGenerator) -> void:
	_tutorial_car = car
	if _tutorial == null:
		return
	_tutorial.bind_world(car, track)


func _on_tutorial_speed_ease() -> void:
	if _tutorial_car == null:
		return
	_tutorial_car.begin_speed_ease_in()


func _normalize_lobby_badge(badge: CanvasItem) -> void:
	if badge == null:
		return
	badge.top_level = false
	badge.z_as_relative = true
	badge.z_index = 0


func _stack_lobby_overlays() -> void:
	if _safe_root == null:
		return
	# Later siblings draw above the lobby once badges no longer use a boosted z_index.
	var overlays: Array[CanvasItem] = [
		_garage,
		_track_select,
		_daily_modal,
		_achievements_modal,
		_settings,
		_pause,
		_resume_countdown,
	]
	for overlay: CanvasItem in overlays:
		if overlay == null or overlay.get_parent() != _safe_root:
			continue
		_safe_root.move_child(overlay, _safe_root.get_child_count() - 1)


func _set_run_chrome(running: bool) -> void:
	if _settings_button != null:
		_settings_button.visible = not running
		_settings_button.mouse_filter = (
				Control.MOUSE_FILTER_IGNORE if running else Control.MOUSE_FILTER_STOP
		)
		# Collapse the gear so it cannot peek out from behind Pause during a run.
		var gear := 0.0 if running else UITheme.HUD_CHROME
		_settings_button.custom_minimum_size = Vector2(gear, gear)
	if _pause_button != null:
		_pause_button.visible = running


func _abort_tutorial() -> void:
	if _tutorial == null:
		return
	_tutorial.abort()


func _on_track_race() -> void:
	_animate_lobby_exit()
	EventBus.run_started.emit()


func _on_track_closed() -> void:
	if _play_button.visible:
		_play_button.grab_focus()


func _on_start_garage_pressed() -> void:
	_open_garage(_start_garage_button)


func _on_game_over_garage_pressed() -> void:
	_open_garage(_game_over_garage_button)


func _on_garage_closed() -> void:
	SaveManager.acknowledge_garage_badge()
	_refresh_garage_badge()
	EventBus.cosmetic_preview_cleared.emit()
	if _lobby_blocking():
		_show_home_stats()
	if _game_over.visible:
		_refresh_rank()
	if _garage_return != null and is_instance_valid(_garage_return) and _garage_return.visible:
		_garage_return.grab_focus()


func _on_free_coins_pressed() -> void:
	if AdManager.is_busy():
		return
	if not SaveManager.can_claim_free_ad_coins():
		_refresh_free_coins_button()
		_show_status("Coin ads used for today")
		return
	_free_coins_button.disabled = true
	if not AdManager.show_rewarded(AdManager.Reward.FREE_COINS):
		_refresh_free_coins_button()


func _on_revive_pressed() -> void:
	if _revive_used or AdManager.is_busy():
		return
	_revive_button.disabled = true
	_double_button.disabled = true
	_retry_button.disabled = true
	_home_button.disabled = true
	if AdManager.show_rewarded(AdManager.Reward.REVIVE):
		return
	_revive_button.disabled = false
	_double_button.disabled = _coins_doubled or _run_coins <= 0
	_retry_button.disabled = false
	_home_button.disabled = false


func _on_double_pressed() -> void:
	if _coins_doubled or _run_coins <= 0 or AdManager.is_busy():
		return
	_double_button.disabled = true
	_revive_button.disabled = true
	_retry_button.disabled = true
	_home_button.disabled = true
	if not AdManager.show_rewarded(AdManager.Reward.DOUBLE_COINS):
		_restore_game_over_buttons()


func _on_ad_unavailable(message: String) -> void:
	_show_status(message)
	_refresh_free_coins_button()
	if _garage != null and _garage.visible:
		_garage.refresh_state()
	if _game_over.visible:
		_restore_game_over_buttons()


func _on_rewarded_abandoned(reward_type: AdManager.Reward) -> void:
	if reward_type == AdManager.Reward.FREE_COINS:
		_refresh_free_coins_button()
		return
	if reward_type == AdManager.Reward.REVIVE or reward_type == AdManager.Reward.DOUBLE_COINS:
		_restore_game_over_buttons()


func _restore_game_over_buttons() -> void:
	if not _game_over.visible:
		return
	_revive_button.disabled = _revive_used
	_double_button.disabled = _coins_doubled or _run_coins <= 0
	_retry_button.disabled = false
	_home_button.disabled = false
	_wire_game_over_focus()


func _on_rewarded(reward_type: AdManager.Reward) -> void:
	if reward_type == AdManager.Reward.FREE_COINS:
		SaveManager.grant_free_ad_coins()
		_refresh_free_coins_button()
		_refresh_garage_badge()
		if _lobby_blocking():
			_show_home_stats()
		if _game_over.visible:
			_refresh_rank()
		return
	if reward_type == AdManager.Reward.REVIVE:
		_revive_used = true
		_revive_button.visible = false
		_revive_button.disabled = true
		_hide_game_over()
		return
	if reward_type == AdManager.Reward.MISSION_CLAIM:
		_payout_mission(int(AdManager.reward_context), true)
		return
	if reward_type == AdManager.Reward.DOUBLE_COINS:
		_coins_doubled = true
		_double_button.visible = false
		_double_button.disabled = true
		_revive_button.disabled = _revive_used
		_retry_button.disabled = false
		_home_button.disabled = false
		_wire_game_over_focus()


func _on_retry_pressed() -> void:
	if AdManager.is_busy():
		return
	_retry_button.disabled = true
	if AdManager.try_show_interstitial():
		_retry_wait_token += 1
		var token := _retry_wait_token
		AdManager.interstitial_closed.connect(_on_retry_interstitial_closed.bind(token), CONNECT_ONE_SHOT)
		# Re-enable RETRY if the close signal never arrives.
		get_tree().create_timer(8.0, true, false, true).timeout.connect(
			_on_retry_interstitial_timeout.bind(token),
			CONNECT_ONE_SHOT
		)
		return
	_reload_run()


func _on_retry_interstitial_closed(token: int) -> void:
	if token != _retry_wait_token:
		return
	_retry_wait_token += 1
	_reload_run()


func _on_retry_interstitial_timeout(token: int) -> void:
	if token != _retry_wait_token:
		return
	_retry_wait_token += 1
	if _game_over.visible and _retry_button != null:
		_retry_button.disabled = false


func _on_home_pressed() -> void:
	if AdManager.is_busy():
		return
	_home_button.disabled = true
	_leave_to_lobby()


func _reload_run() -> void:
	_abort_tutorial()
	_clear_pause()
	_hide_game_over()
	_reset_run_hud_flags()
	_kill_drift_hint()
	_steer_hints.reset_for_run()
	var run := get_parent() as DriftRun
	if run == null:
		DriftRun.skip_intro = true
		get_tree().reload_current_scene()
		return
	run.reset_run()


func _show_start() -> void:
	_clear_pause()
	_kill_lobby_tween()
	_lobby_exiting = false
	_restore_lobby_pose()
	_set_run_chrome(false)
	_show_home_stats()
	_missions.refresh()
	_refresh_free_coins_button()
	_refresh_garage_badge()
	_refresh_daily_badge()
	_refresh_achievements_badge()
	_start.visible = true
	_start.mouse_filter = Control.MOUSE_FILTER_STOP
	_abort_tutorial()
	_steer_hints.hide_hints()
	_reset_callout_state()
	_wire_home_focus()
	_play_button.grab_focus()


func _hide_start() -> void:
	_kill_lobby_tween()
	_lobby_exiting = false
	_set_run_chrome(true)
	_close_lobby_overlays()
	_start.visible = false
	_start.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_restore_lobby_pose()
	if not UIEffects.is_busy(_play_button):
		_play_button.scale = Vector2.ONE


func _animate_lobby_exit() -> void:
	_kill_lobby_tween()
	_lobby_exiting = true
	_set_run_chrome(true)
	_close_lobby_overlays()
	_start.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lobby_tween = create_tween()
	_lobby_tween.set_parallel(true)
	_lobby_tween.tween_property(_start, "modulate:a", 0.0, LOBBY_EXIT_SECONDS)
	_lobby_tween.tween_property(_bottom, "offset_top", BOTTOM_REST_TOP + LOBBY_EXIT_SLIDE, LOBBY_EXIT_SECONDS)
	_lobby_tween.tween_property(_bottom, "offset_bottom", BOTTOM_REST_BOTTOM + LOBBY_EXIT_SLIDE, LOBBY_EXIT_SECONDS)
	_lobby_tween.tween_property(_scrim, "offset_top", SCRIM_REST_TOP + LOBBY_EXIT_SLIDE, LOBBY_EXIT_SECONDS)
	_lobby_tween.chain().tween_callback(_finish_lobby_exit)


func _finish_lobby_exit() -> void:
	_lobby_exiting = false
	_start.visible = false
	_restore_lobby_pose()
	_lobby_tween = null


func _close_lobby_overlays() -> void:
	if _settings.visible:
		_settings.close()
	if _daily_modal != null and _daily_modal.visible:
		_daily_modal.close()
	if _achievements_modal != null and _achievements_modal.visible:
		_achievements_modal.close()
	if _garage != null and _garage.visible:
		_garage.close()


func _restore_lobby_pose() -> void:
	_start.modulate = Color.WHITE
	if _bottom != null:
		_bottom.offset_top = BOTTOM_REST_TOP
		_bottom.offset_bottom = BOTTOM_REST_BOTTOM
	if _scrim != null:
		_scrim.offset_top = SCRIM_REST_TOP


func _kill_lobby_tween() -> void:
	if _lobby_tween != null and _lobby_tween.is_valid():
		_lobby_tween.kill()
	_lobby_tween = null


func _reset_run_hud_flags() -> void:
	_revive_used = false
	_coins_doubled = false
	_run_coins = 0
	_pickup_coins = 0
	_drift_distance = 0.0
	_peak_multiplier = 1
	_run_distance = 0.0
	_is_record = false
	_shown_total = 0


func _kill_drift_hint() -> void:
	if _drift_hint_tween != null and _drift_hint_tween.is_valid():
		_drift_hint_tween.kill()
	_drift_hint_tween = null
	if _drift_hint != null:
		_drift_hint.visible = false


func _show_home_stats() -> void:
	_trophy_icon.visible = false
	_distance_label.visible = false
	_rank_box.visible = true
	_rank_name.text = SaveManager.rank_name().to_upper()
	_tier_bar.max_value = 1.0
	_tier_bar.value = SaveManager.rank_ratio()
	_coin_label.text = UITheme.format_coins(SaveManager.total_coins)
	_multiplier_badge.set_multiplier(1)


func _show_run_distance() -> void:
	_trophy_icon.visible = false
	_rank_box.visible = false
	_distance_label.visible = true


func _on_rank_changed() -> void:
	if not _lobby_blocking():
		return
	_show_home_stats()


func _refresh_garage_badge() -> void:
	var show := _has_unseen_affordable_car()
	if show and _garage_badge.visible:
		return
	_garage_badge.visible = show
	UIEffects.kill(_garage_badge)
	_garage_badge.scale = Vector2.ONE
	if not show:
		return
	UIEffects.loop_scale(_garage_badge, 1.08, 0.42)


func _has_unseen_affordable_car() -> bool:
	for skin: CarSkins.CarDesign in CarSkins.all():
		if skin.unlock_rule != CarSkins.UnlockRule.COINS:
			continue
		if skin.price <= 0 or SaveManager.is_skin_unlocked(skin.id):
			continue
		if SaveManager.total_coins < skin.price:
			continue
		if skin.price > SaveManager.seen_coins_for_badge:
			return true
	for trail: DriftTrails.TrailStyle in DriftTrails.all():
		if trail.unlock_rule != DriftTrails.UnlockRule.COINS:
			continue
		if trail.price <= 0 or SaveManager.is_trail_unlocked(trail.id):
			continue
		if SaveManager.total_coins < trail.price:
			continue
		if trail.price > SaveManager.seen_coins_for_badge:
			return true
	return false


func _show_game_over() -> void:
	_clear_pause()
	_pause_button.visible = false
	_reset_callout_state()
	_game_over.visible = true
	_game_over.mouse_filter = Control.MOUSE_FILTER_STOP
	_abort_tutorial()
	_steer_hints.hide_hints()
	_multiplier_badge.set_multiplier(1)
	_apply_record_badge(_is_record)
	_refresh_nudge()
	_revive_button.visible = not _revive_used
	_revive_button.disabled = _revive_used
	var can_double := _run_coins > 0 and not _coins_doubled
	_double_button.visible = can_double
	_double_button.disabled = not can_double
	_retry_button.disabled = false
	_home_button.disabled = false
	_game_over_garage_button.disabled = false
	_refresh_rank()
	_refresh_remove_ads()
	_wire_game_over_focus()
	UIEffects.pop_in(_results_panel)
	_present_results()
	if _revive_button.visible:
		_revive_button.grab_focus()
		return
	_retry_button.grab_focus()


func _hide_game_over() -> void:
	UIEffects.kill(_results_panel)
	UIEffects.kill(_best_badge)
	_kill_readout()
	_results_panel.scale = Vector2.ONE
	_results_panel.modulate = Color(1, 1, 1, 1)
	_header_label.scale = Vector2.ONE
	_best_badge.scale = Vector2.ONE
	_record_row.visible = false
	_best_label.visible = false
	_hide_nudge()
	_game_over.visible = false
	_game_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _lobby_blocking():
		_steer_hints.show_for_run()


func _apply_record_badge(is_record: bool) -> void:
	UIEffects.kill(_best_badge)
	_best_badge.scale = Vector2.ONE
	_header_label.text = "RUN COMPLETE!"
	_record_row.visible = is_record
	_best_label.visible = not is_record
	if is_record:
		UIEffects.loop_scale(_best_badge, 1.04, 0.55)
		return
	var best_meters := int(_previous_best / 10.0)
	_best_label.text = "BEST: %s" % UITheme.format_meters(best_meters)


func _present_results() -> void:
	_kill_readout()
	_count_meters = int(_run_distance / 10.0)
	_count_drift = int(_drift_distance / 10.0)
	_count_pickups = _pickup_coins
	_count_total = _run_coins
	_shown_total = 0
	_distance_value.text = UITheme.format_meters(0)
	_drift_value.text = UITheme.format_meters(0)
	_pickup_value.text = "+0"
	_multiplier_value.text = "x%d" % maxi(_peak_multiplier, 1)
	_total_value.text = "0 COINS"
	_readout_tween = create_tween()
	_readout_tween.set_parallel(true)
	_readout_tween.tween_method(_set_distance_weight, 0.0, 1.0, 0.45)
	_readout_tween.tween_method(_set_drift_weight, 0.0, 1.0, 0.45)
	_readout_tween.tween_method(_set_pickup_weight, 0.0, 1.0, 0.45)
	_readout_tween.tween_method(_set_total_weight, 0.0, 1.0, 0.45)


func _set_distance_weight(weight: float) -> void:
	_distance_value.text = UITheme.format_meters(int(round(float(_count_meters) * weight)))


func _set_drift_weight(weight: float) -> void:
	_drift_value.text = UITheme.format_meters(int(round(float(_count_drift) * weight)))


func _set_pickup_weight(weight: float) -> void:
	_pickup_value.text = "+%s" % UITheme.format_coins(int(round(float(_count_pickups) * weight)))


func _set_total_weight(weight: float) -> void:
	_shown_total = int(round(float(_count_total) * weight))
	_total_value.text = "%s COINS" % UITheme.format_coins(_shown_total)


func _tween_total(from_value: int, to_value: int) -> void:
	_kill_readout()
	_readout_tween = create_tween()
	_readout_tween.tween_method(_apply_total_tween, float(from_value), float(to_value), 0.35)


func _apply_total_tween(value: float) -> void:
	_shown_total = int(round(value))
	_total_value.text = "%s COINS" % UITheme.format_coins(_shown_total)


func _refresh_rank() -> void:
	var current := SaveManager.rank_name().to_upper()
	var nxt := SaveManager.rank_next_name()
	if nxt.is_empty():
		_rank_label.text = current
		_xp_label.text = "+%d XP · %d XP" % [SaveManager.session_xp, SaveManager.driver_xp]
	else:
		_rank_label.text = "%s  →  %s" % [current, nxt.to_upper()]
		_xp_label.text = "+%d XP · %d/%d" % [
			SaveManager.session_xp,
			SaveManager.driver_xp,
			SaveManager.rank_next_xp(),
		]
	_rank_bar.max_value = 1.0
	_rank_bar.value = SaveManager.rank_ratio()


func _kill_readout() -> void:
	if _readout_tween != null and _readout_tween.is_valid():
		_readout_tween.kill()
	_readout_tween = null


func _on_remove_ads_pressed() -> void:
	if AdManager.is_busy() or SaveManager.ads_removed:
		return
	_start_remove_button.disabled = true
	_game_over_remove_button.disabled = true
	if AdManager.begin_remove_ads_purchase():
		return
	_refresh_remove_ads()
	_show_status("Purchase unavailable")


func _on_remove_ads_purchased() -> void:
	_refresh_remove_ads()


func _refresh_remove_ads() -> void:
	var removed := SaveManager.ads_removed
	_start_remove_button.visible = not removed
	_game_over_remove_button.visible = not removed
	_start_remove_button.disabled = false
	_game_over_remove_button.disabled = false
	_apply_remove_ads_copy(_start_remove_button)
	_apply_remove_ads_copy(_game_over_remove_button)
	_wire_home_focus()
	if _game_over.visible:
		_wire_game_over_focus()


func _on_product_price_changed(_price: String) -> void:
	_refresh_remove_ads()


func _apply_remove_ads_copy(button: Button) -> void:
	if button == null:
		return
	var price := AdManager.remove_ads_price()
	if price.is_empty():
		button.text = "REMOVE FORCED ADS"
		return
	button.text = "REMOVE FORCED ADS  %s" % price


func _refresh_free_coins_button() -> void:
	if _free_coins_button == null:
		return
	var remaining := SaveManager.free_ad_coins_remaining()
	_free_coins_button.disabled = AdManager.is_busy() or remaining <= 0
	if remaining <= 0:
		_free_coins_button.text = "COIN ADS DONE"
		return
	_free_coins_button.text = "+%d COINS (Ad %d/%d)" % [
		SaveManager.FREE_AD_COINS,
		SaveManager.FREE_AD_COINS_DAILY_CAP - remaining + 1,
		SaveManager.FREE_AD_COINS_DAILY_CAP,
	]


func _open_garage(from_button: Button) -> void:
	if AdManager.is_busy():
		return
	# Mark thresholds reached so far. Close marks again in case coins changed inside the garage.
	SaveManager.acknowledge_garage_badge()
	_garage_return = from_button
	_garage.open()


func _on_start_trails_pressed() -> void:
	_open_trails(_start_trails_button)


func _open_trails(from_button: Button) -> void:
	if AdManager.is_busy():
		return
	SaveManager.acknowledge_garage_badge()
	_garage_return = from_button
	_garage.open_trails()


func _on_mission_claim(slot: int, doubled: bool) -> void:
	if AdManager.is_busy() or not SaveManager.mission_ready(slot):
		return
	if doubled:
		AdManager.reward_context = str(slot)
		if not AdManager.show_rewarded(AdManager.Reward.MISSION_CLAIM):
			_show_status("Ad unavailable")
			return
		return
	_payout_mission(slot, false)


func _payout_mission(slot: int, doubled: bool) -> void:
	SaveManager.claim_mission(slot, doubled)
	if not _lobby_blocking():
		return
	_show_home_stats()
	_refresh_garage_badge()
	_missions.refresh()
	_wire_home_focus()


func _link_mission_focus() -> Control:
	var claims := _missions.focus_targets()
	if claims.is_empty():
		return _settings_button
	for i in claims.size():
		var button := claims[i]
		var previous: Control = _settings_button if i == 0 else claims[i - 1]
		var next_control: Control = _daily_button if i == claims.size() - 1 else claims[i + 1]
		button.focus_neighbor_top = previous.get_path()
		button.focus_neighbor_bottom = next_control.get_path()
		button.focus_neighbor_left = NodePath("")
		button.focus_neighbor_right = NodePath("")
		if i % 2 == 0 and i + 1 < claims.size():
			button.focus_neighbor_right = claims[i + 1].get_path()
			claims[i + 1].focus_neighbor_left = button.get_path()
	_settings_button.focus_neighbor_bottom = claims[0].get_path()
	return claims[claims.size() - 1]


func _wire_home_focus() -> void:
	var above_play := _link_mission_focus()
	if above_play == _settings_button:
		_settings_button.focus_neighbor_bottom = _daily_button.get_path()
	_settings_button.focus_neighbor_left = NodePath("")
	_settings_button.focus_neighbor_right = NodePath("")
	_daily_button.focus_neighbor_top = above_play.get_path()
	_daily_button.focus_neighbor_bottom = _play_button.get_path()
	_daily_button.focus_neighbor_left = NodePath("")
	_daily_button.focus_neighbor_right = _achievements_button.get_path()
	_achievements_button.focus_neighbor_top = above_play.get_path()
	_achievements_button.focus_neighbor_bottom = _play_button.get_path()
	_achievements_button.focus_neighbor_left = _daily_button.get_path()
	_achievements_button.focus_neighbor_right = NodePath("")
	_play_button.focus_neighbor_top = _achievements_button.get_path()
	_play_button.focus_neighbor_bottom = _start_garage_button.get_path()
	_play_button.focus_neighbor_left = NodePath("")
	_play_button.focus_neighbor_right = NodePath("")
	_start_garage_button.focus_neighbor_top = _play_button.get_path()
	_start_garage_button.focus_neighbor_left = _free_coins_button.get_path()
	_start_garage_button.focus_neighbor_right = _start_trails_button.get_path()
	_start_trails_button.focus_neighbor_top = _play_button.get_path()
	_start_trails_button.focus_neighbor_left = _start_garage_button.get_path()
	_start_trails_button.focus_neighbor_right = _free_coins_button.get_path()
	_free_coins_button.focus_neighbor_top = _play_button.get_path()
	_free_coins_button.focus_neighbor_left = _start_trails_button.get_path()
	_free_coins_button.focus_neighbor_right = _start_garage_button.get_path()
	_start_remove_button.focus_neighbor_top = _start_trails_button.get_path()
	_start_remove_button.focus_neighbor_bottom = _settings_button.get_path()
	_start_remove_button.focus_neighbor_left = NodePath("")
	_start_remove_button.focus_neighbor_right = NodePath("")
	if _start_remove_button.visible:
		_settings_button.focus_neighbor_top = _start_remove_button.get_path()
		_start_garage_button.focus_neighbor_bottom = _start_remove_button.get_path()
		_start_trails_button.focus_neighbor_bottom = _start_remove_button.get_path()
		_free_coins_button.focus_neighbor_bottom = _start_remove_button.get_path()
		return
	_settings_button.focus_neighbor_top = _start_garage_button.get_path()
	_start_garage_button.focus_neighbor_bottom = _settings_button.get_path()
	_start_trails_button.focus_neighbor_bottom = _settings_button.get_path()
	_free_coins_button.focus_neighbor_bottom = _settings_button.get_path()


func _pulse_play_button(delta: float) -> void:
	if not _start.visible or _lobby_exiting:
		if not UIEffects.is_busy(_play_button):
			_play_button.scale = Vector2.ONE
		return
	if UIEffects.is_busy(_play_button) or _play_button.button_pressed:
		return
	_play_pulse_time += delta
	var wave := (sin(_play_pulse_time * PLAY_PULSE_SPEED) + 1.0) * 0.5
	var amount := lerpf(1.0, 1.03, wave)
	_play_button.scale = Vector2(amount, amount)


func _wire_game_over_focus() -> void:
	var column: Array[Button] = []
	if _revive_button.visible:
		column.append(_revive_button)
	if _double_button.visible:
		column.append(_double_button)
	column.append(_retry_button)
	var top := column[0]
	var tail := _home_button
	if _game_over_remove_button.visible:
		tail = _game_over_remove_button
	for i in column.size():
		var button := column[i]
		button.focus_neighbor_left = NodePath("")
		button.focus_neighbor_right = NodePath("")
		if i == 0:
			button.focus_neighbor_top = tail.get_path()
		else:
			button.focus_neighbor_top = column[i - 1].get_path()
		if i + 1 < column.size():
			button.focus_neighbor_bottom = column[i + 1].get_path()
		else:
			button.focus_neighbor_bottom = _game_over_garage_button.get_path()
	_game_over_garage_button.focus_neighbor_top = _retry_button.get_path()
	_home_button.focus_neighbor_top = _retry_button.get_path()
	_game_over_garage_button.focus_neighbor_left = _home_button.get_path()
	_game_over_garage_button.focus_neighbor_right = _home_button.get_path()
	_home_button.focus_neighbor_left = _game_over_garage_button.get_path()
	_home_button.focus_neighbor_right = _game_over_garage_button.get_path()
	var below_row := top.get_path()
	if _game_over_remove_button.visible:
		below_row = _game_over_remove_button.get_path()
		_game_over_remove_button.focus_neighbor_top = _home_button.get_path()
		_game_over_remove_button.focus_neighbor_bottom = top.get_path()
		_game_over_remove_button.focus_neighbor_left = NodePath("")
		_game_over_remove_button.focus_neighbor_right = NodePath("")
	_game_over_garage_button.focus_neighbor_bottom = below_row
	_home_button.focus_neighbor_bottom = below_row


func _on_pause_pressed() -> void:
	_pause_run()


func _on_pause_resume() -> void:
	if _pause != null:
		_pause.close()
	_start_resume_countdown()


func _on_pause_settings() -> void:
	if AdManager.is_busy():
		return
	_pause.close()
	_settings.open()


func _on_pause_home() -> void:
	if AdManager.is_busy():
		return
	if _pause != null:
		_pause.set_home_enabled(false)
	_leave_to_lobby()


func _leave_to_lobby() -> void:
	EventBus.run_ended.emit()
	_abort_tutorial()
	_pending_tutorial_after_resume = false
	DriftRun.skip_intro = false
	# Keep the tree paused so the live run cannot tick before the lobby scene loads.
	if get_tree() != null:
		get_tree().reload_current_scene()


func _clear_pause() -> void:
	_cancel_resume_countdown()
	_paused = false
	if get_tree() != null:
		get_tree().paused = false
	if _pause != null:
		_pause.close()
	if _tutorial != null and _tutorial.is_active():
		_tutorial.notify_resumed()
	if _pause_button != null and not _lobby_blocking() and not _game_over.visible:
		_pause_button.visible = true
	_clear_car_steer()


func _pause_for_interrupt() -> void:
	if _resume_counting:
		if _resume_countdown != null:
			_resume_countdown.freeze()
		return
	if _paused:
		return
	_pause_run()


func _unfreeze_resume_countdown() -> void:
	if not _resume_counting or _resume_countdown == null:
		return
	_resume_countdown.unfreeze()


func _pause_run() -> void:
	if AdManager.is_busy() or _lobby_blocking() or _game_over.visible:
		return
	if _paused or _resume_counting:
		return
	_paused = true
	get_tree().paused = true
	_pause_button.visible = false
	_hide_callouts()
	if _tutorial != null:
		_tutorial.notify_paused()
	_steer_hints.hide_hints()
	_clear_car_steer()
	SaveManager.flush_save()
	_pause.open()


func _handle_go_back() -> void:
	if _resume_counting:
		_cancel_resume_countdown()
		if _pause != null:
			_pause.open()
		return
	if _close_top_lobby_overlay():
		return
	if _paused:
		_on_pause_resume()
		return
	if _game_over.visible:
		_on_home_pressed()
		return
	if not _lobby_blocking():
		_pause_run()
		return
	get_tree().quit()


func _close_top_lobby_overlay() -> bool:
	if _settings != null and _settings.visible:
		_settings.close()
		return true
	if _garage != null and _garage.visible:
		_garage.close()
		return true
	if _track_select != null and _track_select.visible:
		_track_select.close()
		return true
	if _daily_modal != null and _daily_modal.visible:
		_daily_modal.close()
		return true
	if _achievements_modal != null and _achievements_modal.visible:
		_achievements_modal.close()
		return true
	return false


func _start_resume_countdown() -> void:
	_paused = true
	_resume_counting = true
	if get_tree() != null:
		get_tree().paused = true
	if _pause_button != null:
		_pause_button.visible = false
	_steer_hints.hide_hints()
	_clear_car_steer()
	if _resume_countdown != null:
		_resume_countdown.start()
		_safe_root.move_child(_resume_countdown, _safe_root.get_child_count() - 1)


func _cancel_resume_countdown() -> void:
	_resume_counting = false
	if _resume_countdown != null:
		_resume_countdown.cancel()


func _on_resume_countdown_finished() -> void:
	_finish_resume_countdown(PlayerCar.NO_TOUCH_INDEX, 0.0, false)


func _on_resume_countdown_skipped(
	touch_index: int,
	pointer_x: float,
	from_touch: bool
) -> void:
	_finish_resume_countdown(touch_index, pointer_x, from_touch)


func _finish_resume_countdown(touch_index: int, pointer_x: float, from_touch: bool) -> void:
	if not _resume_counting:
		return
	_resume_counting = false
	_paused = false
	if get_tree() != null:
		get_tree().paused = false
	if _pause_button != null and not _lobby_blocking() and not _game_over.visible:
		_pause_button.visible = true
	_sync_combo()
	if not _lobby_blocking() and not _game_over.visible:
		_steer_hints.show_for_run()
		if _tutorial != null:
			_tutorial.notify_resumed()
	if _pending_tutorial_after_resume:
		_pending_tutorial_after_resume = false
		if _tutorial != null:
			_tutorial.try_start()
	if from_touch:
		var car := _run_car()
		if car != null:
			car.adopt_steer_touch(touch_index, pointer_x)


func _run_car() -> PlayerCar:
	var run := get_parent() as DriftRun
	if run == null:
		return null
	return run.get_node_or_null("PlayerCar") as PlayerCar


func _clear_car_steer() -> void:
	var car := _run_car()
	if car == null:
		return
	car.clear_steer_input()


func is_resume_counting() -> bool:
	return _resume_counting


func _style_nudge_pill(gold: bool) -> void:
	if _nudge_pill == null or _nudge_label == null:
		return
	_nudge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if gold:
		_nudge_pill.add_theme_stylebox_override(
			&"panel",
			UITheme.badge_panel(Color(0.18, 0.12, 0.03, 0.94), Color("#f5b942"))
		)
		_nudge_label.add_theme_color_override(&"font_color", Color("#ffd56a"))
	else:
		_nudge_pill.add_theme_stylebox_override(
			&"panel",
			UITheme.badge_panel(Color(0.04, 0.1, 0.14, 0.94), Color(0.45, 0.9, 1.0, 0.85))
		)
		_nudge_label.add_theme_color_override(&"font_color", Color("#7aefff"))
	_nudge_label.add_theme_font_size_override(&"font_size", 15)
	_nudge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _refresh_nudge() -> void:
	var nudge := _almost_nudge()
	if nudge.is_empty():
		_hide_nudge()
		return
	_style_nudge_pill(bool(nudge.get("gold", false)))
	_nudge_label.text = str(nudge.get("text", ""))
	_nudge_pill.visible = true


func _hide_nudge() -> void:
	if _nudge_pill != null:
		_nudge_pill.visible = false
	if _nudge_label != null:
		_nudge_label.text = ""


func _almost_nudge() -> Dictionary:
	var best := _best_near_nudge()
	if not best.is_empty():
		return best
	var shop := _shop_near_nudge()
	if not shop.is_empty():
		return shop
	return _achievement_near_nudge()


func _best_near_nudge() -> Dictionary:
	if _is_record or _previous_best <= 0.0:
		return {}
	var floor_distance: float = _previous_best * (1.0 - BEST_NEAR_FRACTION)
	if _run_distance < floor_distance or _run_distance >= _previous_best:
		return {}
	var gap_m: int = maxi(int((_previous_best - _run_distance) / 10.0), 1)
	return {
		"text": "ONLY %s FROM BEST" % UITheme.format_meters(gap_m),
		"gold": true,
	}


func _shop_near_nudge() -> Dictionary:
	var cheapest := _cheapest_unowned_coin_unlock()
	if cheapest.is_empty():
		return {}
	var price: int = int(cheapest.get("price", 0))
	var remaining: int = price - SaveManager.total_coins
	if remaining <= 0 or remaining > SHOP_NEAR_COINS:
		return {}
	return {
		"text": "%d COINS FROM %s" % [remaining, str(cheapest.get("name", "")).to_upper()],
		"gold": false,
	}


func _cheapest_unowned_coin_unlock() -> Dictionary:
	var best_price := 0
	var best_name := ""
	var found := false
	for skin: CarSkins.CarDesign in CarSkins.all():
		if skin.unlock_rule != CarSkins.UnlockRule.COINS:
			continue
		if skin.price <= 0 or SaveManager.is_skin_unlocked(skin.id):
			continue
		if found and skin.price >= best_price:
			continue
		found = true
		best_price = skin.price
		best_name = skin.display_name
	for trail: DriftTrails.TrailStyle in DriftTrails.all():
		if trail.unlock_rule != DriftTrails.UnlockRule.COINS:
			continue
		if trail.price <= 0 or SaveManager.is_trail_unlocked(trail.id):
			continue
		if found and trail.price >= best_price:
			continue
		found = true
		best_price = trail.price
		best_name = trail.display_name
	if not found:
		return {}
	return {
		"price": best_price,
		"name": best_name,
	}


func _achievement_near_nudge() -> Dictionary:
	var nearest: Dictionary = AchievementsManager.nearest_locked_progress()
	if nearest.is_empty():
		return {}
	var ratio: float = float(nearest.get("ratio", 0.0))
	if ratio < ACHIEVEMENT_NEAR_RATIO:
		return {}
	var percent: int = clampi(int(round(ratio * 100.0)), 0, 99)
	return {
		"text": "%d%% TO %s" % [percent, str(nearest.get("title", "")).to_upper()],
		"gold": false,
	}


class LobbyChevron extends Control:
	var points_right: bool = true

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size * 0.5
		var dir := 1.0 if points_right else -1.0
		_mark(mid + Vector2(-6.0 * dir, 0.0), dir, Color(0.25, 0.95, 1.0, 0.95))
		_mark(mid + Vector2(6.0 * dir, 0.0), dir, Color(1.0, 0.8, 0.28, 0.95))

	func _mark(origin: Vector2, dir: float, color: Color) -> void:
		draw_polyline(PackedVector2Array([
			origin + Vector2(-7.0 * dir, -12.0),
			origin + Vector2(6.0 * dir, 0.0),
			origin + Vector2(-7.0 * dir, 12.0),
		]), color, 3.5, true)
