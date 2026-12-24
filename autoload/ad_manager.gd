extends Node

## Desktop builds play a short overlay. Android uses AdMob + Play Billing when plugins exist.

signal rewarded_ad_completed(reward_type: Reward)
signal rewarded_ad_abandoned(reward_type: Reward)
signal interstitial_closed
signal remove_ads_purchased
signal ad_unavailable(message: String)
signal product_price_changed(price: String)

enum Reward { REVIVE, DOUBLE_COINS, SKIN_UNLOCK, FREE_COINS, MISSION_CLAIM, TRAIL_UNLOCK, DAILY_BONUS }

const SIM_SECONDS := 1.5
const INTERSTITIAL_EVERY := 3
# Google test IDs. Replace with real Android unit IDs only on a production AAB.
const REWARDED_UNIT_ANDROID := "ca-app-pub-3940256099942544/5224354917"
const INTERSTITIAL_UNIT_ANDROID := "ca-app-pub-3940256099942544/1033173712"
const REMOVE_ADS_PRODUCT_ID := "remove_ads"
const UNAVAILABLE := "Ad unavailable"

var reward_context: String = ""

var _busy: bool = false
var _rewarded_this_run: bool = false
var _completed_runs: int = 0
var _pending_reward: Reward = Reward.REVIVE
var _layer: CanvasLayer
var _overlay_title: Label
var _overlay_subtitle: Label
var _purchase_pending: bool = false
var _reward_earned: bool = false
var _ads_ready: bool = false
var _consent_done: bool = false
var _rewarded_ad: RewardedAd = null
var _interstitial_ad: InterstitialAd = null
var _loading_rewarded: bool = false
var _loading_interstitial: bool = false
var _billing: BillingClient = null
var _remove_ads_price: String = ""


func _ready() -> void:
	EventBus.run_started.connect(_on_run_started)
	_build_overlay()
	if _use_simulator():
		return
	_begin_consent()
	_connect_billing()


func is_busy() -> bool:
	return _busy


func remove_ads_price() -> String:
	return _remove_ads_price


func show_rewarded(reward_type: Reward) -> bool:
	if _busy:
		return false
	if _use_simulator():
		_begin_simulated(reward_type)
		return true
	return _request_rewarded_plugin(reward_type)


func begin_remove_ads_purchase() -> bool:
	if _busy or SaveManager.ads_removed:
		return false
	if _use_simulator():
		_busy = true
		_purchase_pending = true
		_set_overlay_copy("Remove Ads", "Please wait")
		_set_overlay_visible(true)
		get_tree().create_timer(SIM_SECONDS, true).timeout.connect(_finish_purchase, CONNECT_ONE_SHOT)
		return true
	return _request_remove_ads_plugin()


func try_show_interstitial() -> bool:
	if _busy or SaveManager.ads_removed:
		return false
	var skip_for_reward: bool = _rewarded_this_run
	_rewarded_this_run = false
	_completed_runs += 1
	if skip_for_reward or _completed_runs % INTERSTITIAL_EVERY != 0:
		return false
	if _use_simulator():
		_busy = true
		_set_overlay_visible(true)
		get_tree().create_timer(SIM_SECONDS, true).timeout.connect(
			_finish_interstitial,
			CONNECT_ONE_SHOT
		)
		return true
	return _request_interstitial_plugin()


func restore_purchases() -> void:
	if _use_simulator():
		return
	_query_owned_purchases()


func show_privacy_options() -> void:
	if _use_simulator():
		ad_unavailable.emit("Privacy options unavailable")
		return
	UserMessagingPlatform.show_privacy_options_form(_on_privacy_options_dismissed)


func _on_run_started() -> void:
	_rewarded_this_run = false


func _use_simulator() -> bool:
	if OS.has_feature("editor"):
		return true
	var host := OS.get_name()
	return host == "Windows" or host == "macOS" or host == "Linux"


func _begin_simulated(reward_type: Reward) -> void:
	_busy = true
	_pending_reward = reward_type
	_set_overlay_copy("Advertisement", "Please wait")
	_set_overlay_visible(true)
	get_tree().create_timer(SIM_SECONDS, true).timeout.connect(_finish_rewarded, CONNECT_ONE_SHOT)


func _finish_rewarded() -> void:
	_set_overlay_visible(false)
	_busy = false
	_set_overlay_copy("Advertisement", "Please wait")
	_rewarded_this_run = true
	rewarded_ad_completed.emit(_pending_reward)


func _abandon_rewarded() -> void:
	_set_overlay_visible(false)
	_busy = false
	_set_overlay_copy("Advertisement", "Please wait")
	rewarded_ad_abandoned.emit(_pending_reward)


func _finish_purchase() -> void:
	if not _purchase_pending:
		return
	_set_overlay_visible(false)
	_busy = false
	_purchase_pending = false
	_set_overlay_copy("Advertisement", "Please wait")
	SaveManager.set_ads_removed()
	remove_ads_purchased.emit()


func _finish_interstitial() -> void:
	_set_overlay_visible(false)
	_busy = false
	interstitial_closed.emit()


func _fail_busy(message: String) -> void:
	_busy = false
	_purchase_pending = false
	_set_overlay_visible(false)
	ad_unavailable.emit(message)


func _set_overlay_copy(title: String, subtitle: String) -> void:
	if _overlay_title != null:
		_overlay_title.text = title
	if _overlay_subtitle != null:
		_overlay_subtitle.text = subtitle


func _set_overlay_visible(show_overlay: bool) -> void:
	if _layer == null:
		return
	_layer.visible = show_overlay


func _build_overlay() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 100
	_layer.visible = false
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := UITheme.glass_panel()
	style.content_margin_left = 28.0
	style.content_margin_top = 22.0
	style.content_margin_right = 28.0
	style.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	_overlay_title = Label.new()
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_font_size_override("font_size", 28)
	_overlay_title.add_theme_color_override("font_color", Color("#ffc83d"))
	_overlay_title.add_theme_constant_override("outline_size", 4)
	_overlay_title.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.0, 0.9))
	box.add_child(_overlay_title)

	var coin_row := CenterContainer.new()
	coin_row.custom_minimum_size = Vector2(0, 48)
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin := VectorIcon.new()
	coin.kind = VectorIcon.Kind.COIN
	coin_row.add_child(coin)
	box.add_child(coin_row)

	_overlay_subtitle = Label.new()
	_overlay_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_subtitle.add_theme_font_size_override("font_size", 18)
	_overlay_subtitle.add_theme_color_override("font_color", Color(0.62, 0.9, 1.0, 1.0))
	box.add_child(_overlay_subtitle)
	_set_overlay_copy("Advertisement", "Please wait")


func _begin_consent() -> void:
	var request := ConsentRequestParameters.new()
	request.tag_for_under_age_of_consent = false
	UserMessagingPlatform.consent_information.update(
		request,
		_on_consent_info_updated,
		_on_consent_info_failed
	)


func _on_consent_info_updated() -> void:
	if UserMessagingPlatform.consent_information.get_is_consent_form_available():
		UserMessagingPlatform.load_consent_form(_on_consent_form_loaded, _on_consent_form_load_failed)
		return
	_consent_done = true
	_initialize_ads()


func _on_consent_info_failed(_error: FormError) -> void:
	_consent_done = true
	_initialize_ads()


func _on_consent_form_loaded(consent_form: ConsentForm) -> void:
	consent_form.show(_on_consent_form_dismissed)


func _on_consent_form_load_failed(_error: FormError) -> void:
	_consent_done = true
	_initialize_ads()


func _on_consent_form_dismissed(_error: Variant = null) -> void:
	_consent_done = true
	_initialize_ads()


func _on_privacy_options_dismissed(_error: Variant = null) -> void:
	pass


func _initialize_ads() -> void:
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = _on_ads_initialized
	MobileAds.initialize(listener)


func _on_ads_initialized(_status: InitializationStatus) -> void:
	_ads_ready = true
	_load_rewarded_ad()
	_load_interstitial_ad()


func _destroy_rewarded() -> void:
	if _rewarded_ad != null:
		_rewarded_ad.destroy()
		_rewarded_ad = null


func _destroy_interstitial() -> void:
	if _interstitial_ad != null:
		_interstitial_ad.destroy()
		_interstitial_ad = null


func _load_rewarded_ad() -> void:
	if not _ads_ready or _loading_rewarded:
		return
	_loading_rewarded = true
	_destroy_rewarded()
	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = _on_rewarded_loaded
	callback.on_ad_failed_to_load = _on_rewarded_load_failed
	RewardedAdLoader.new().load(REWARDED_UNIT_ANDROID, AdRequest.new(), callback)


func _on_rewarded_loaded(ad: RewardedAd) -> void:
	_loading_rewarded = false
	_rewarded_ad = ad
	var callback := FullScreenContentCallback.new()
	callback.on_ad_dismissed_full_screen_content = _on_rewarded_dismissed
	callback.on_ad_failed_to_show_full_screen_content = _on_rewarded_show_failed
	_rewarded_ad.full_screen_content_callback = callback


func _on_rewarded_load_failed(_error: LoadAdError) -> void:
	_loading_rewarded = false
	_rewarded_ad = null


func _request_rewarded_plugin(reward_type: Reward) -> bool:
	if not _ads_ready or _rewarded_ad == null:
		_load_rewarded_ad()
		ad_unavailable.emit(UNAVAILABLE)
		return false
	_busy = true
	_pending_reward = reward_type
	_reward_earned = false
	_set_overlay_copy("Advertisement", "Please wait")
	_set_overlay_visible(true)
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = _on_user_earned_reward
	_rewarded_ad.show(listener)
	return true


func _on_user_earned_reward(_item: RewardedItem) -> void:
	_reward_earned = true


func _on_rewarded_dismissed() -> void:
	_destroy_rewarded()
	_load_rewarded_ad()
	if _reward_earned:
		_finish_rewarded()
		return
	_abandon_rewarded()


func _on_rewarded_show_failed(_error: AdError) -> void:
	_destroy_rewarded()
	_load_rewarded_ad()
	_fail_busy(UNAVAILABLE)
	rewarded_ad_abandoned.emit(_pending_reward)


func _load_interstitial_ad() -> void:
	if not _ads_ready or _loading_interstitial:
		return
	_loading_interstitial = true
	_destroy_interstitial()
	var callback := InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = _on_interstitial_loaded
	callback.on_ad_failed_to_load = _on_interstitial_load_failed
	InterstitialAdLoader.new().load(INTERSTITIAL_UNIT_ANDROID, AdRequest.new(), callback)


func _on_interstitial_loaded(ad: InterstitialAd) -> void:
	_loading_interstitial = false
	_interstitial_ad = ad
	var callback := FullScreenContentCallback.new()
	callback.on_ad_dismissed_full_screen_content = _on_interstitial_dismissed
	callback.on_ad_failed_to_show_full_screen_content = _on_interstitial_show_failed
	_interstitial_ad.full_screen_content_callback = callback


func _on_interstitial_load_failed(_error: LoadAdError) -> void:
	_loading_interstitial = false
	_interstitial_ad = null


func _request_interstitial_plugin() -> bool:
	if not _ads_ready or _interstitial_ad == null:
		_load_interstitial_ad()
		return false
	_busy = true
	_set_overlay_visible(true)
	_interstitial_ad.show()
	return true


func _on_interstitial_dismissed() -> void:
	_destroy_interstitial()
	_load_interstitial_ad()
	_finish_interstitial()


func _on_interstitial_show_failed(_error: AdError) -> void:
	_destroy_interstitial()
	_load_interstitial_ad()
	_busy = false
	_set_overlay_visible(false)
	interstitial_closed.emit()


func _request_remove_ads_plugin() -> bool:
	if _billing == null:
		ad_unavailable.emit("Purchases unavailable")
		return false
	_busy = true
	_purchase_pending = true
	_set_overlay_copy("Remove Ads", "Please wait")
	_set_overlay_visible(true)
	var result := _billing.purchase(REMOVE_ADS_PRODUCT_ID)
	if result.is_empty():
		_fail_busy("Purchase unavailable")
		return false
	var code := int(result.get("response_code", 0))
	if code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED:
		_query_owned_purchases()
		return true
	if code != BillingClient.BillingResponseCode.OK:
		_fail_busy("Purchase unavailable")
		return false
	return true


func _connect_billing() -> void:
	_billing = BillingClient.new()
	add_child(_billing)
	_billing.connected.connect(_on_billing_connected)
	_billing.connect_error.connect(_on_billing_connect_error)
	_billing.query_product_details_response.connect(_on_product_details)
	_billing.query_purchases_response.connect(_on_query_purchases)
	_billing.on_purchase_updated.connect(_on_purchases_updated)
	_billing.start_connection()


func _on_billing_connected() -> void:
	_query_product_details()
	_query_owned_purchases()


func _on_billing_connect_error(_code: Variant = null, _message: Variant = null) -> void:
	if _purchase_pending:
		_fail_busy("Purchase unavailable")


func _query_product_details() -> void:
	if _billing == null:
		return
	_billing.query_product_details(
		PackedStringArray([REMOVE_ADS_PRODUCT_ID]),
		BillingClient.ProductType.INAPP
	)


func _query_owned_purchases() -> void:
	if _billing == null:
		return
	_billing.query_purchases(BillingClient.ProductType.INAPP)


func _on_product_details(result: Dictionary) -> void:
	if int(result.get("response_code", -1)) != 0:
		return
	var details: Array = result.get("product_details", [])
	for entry: Variant in details:
		if not (entry is Dictionary):
			continue
		var product: Dictionary = entry
		if str(product.get("product_id", "")) != REMOVE_ADS_PRODUCT_ID:
			continue
		_remove_ads_price = str(product.get("one_time_purchase_offer_details", {}).get("formatted_price", ""))
		if _remove_ads_price.is_empty():
			_remove_ads_price = str(product.get("formatted_price", ""))
		product_price_changed.emit(_remove_ads_price)
		return


func _on_query_purchases(result: Dictionary) -> void:
	if int(result.get("response_code", -1)) != 0:
		return
	var purchases: Array = result.get("purchases", [])
	for entry: Variant in purchases:
		if entry is Dictionary:
			_process_purchase(entry)


func _on_purchases_updated(result: Dictionary) -> void:
	if int(result.get("response_code", -1)) != 0:
		if _purchase_pending:
			_fail_busy("Purchase unavailable")
		return
	var purchases: Array = result.get("purchases", [])
	for entry: Variant in purchases:
		if entry is Dictionary:
			_process_purchase(entry)


func _process_purchase(purchase: Dictionary) -> void:
	var ids: PackedStringArray = PackedStringArray()
	var raw_ids: Variant = purchase.get("product_ids", [])
	if raw_ids is PackedStringArray:
		ids = raw_ids
	elif raw_ids is Array:
		for item: Variant in raw_ids:
			ids.append(str(item))
	if not ids.has(REMOVE_ADS_PRODUCT_ID):
		return
	var state := int(purchase.get("purchase_state", 0))
	if state != BillingClient.PurchaseState.PURCHASED:
		return
	var token := str(purchase.get("purchase_token", ""))
	if not bool(purchase.get("is_acknowledged", true)) and not token.is_empty() and _billing != null:
		_billing.acknowledge_purchase(token)
	_purchase_pending = true
	_finish_purchase()
