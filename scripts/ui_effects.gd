class_name UIEffects
extends RefCounted

## Scale juice. One tween per control, pivot recentered whenever the rect changes.

const _TWEEN_META := &"juice_tween"
const _BUSY_META := &"juice_busy"
const _PIVOT_META := &"juice_pivot_bound"


static func attach_button_juice(button: Button) -> void:
	if bool(button.get_meta(&"juice_bound", false)):
		return
	button.set_meta(&"juice_bound", true)
	_bind_pivot(button)
	button.button_down.connect(func() -> void:
		AudioManager.play_ui_tap()
		press(button)
	)
	button.button_up.connect(func() -> void: release(button))


static func press(control: Control) -> void:
	var tween := _begin(control)
	tween.tween_property(control, "scale", Vector2(1.04, 0.92), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func release(control: Control) -> void:
	var tween := _begin(control)
	tween.tween_property(control, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func pop_in(control: Control) -> void:
	_bind_pivot(control)
	kill(control)
	control.scale = Vector2(0.86, 0.86)
	control.modulate = Color(1, 1, 1, 0)
	var tween := control.create_tween()
	_track(control, tween)
	tween.set_parallel(true)
	tween.tween_property(control, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func loop_scale(control: Control, amount: float, duration: float) -> void:
	_bind_pivot(control)
	kill(control)
	control.scale = Vector2.ONE
	var tween := control.create_tween()
	control.set_meta(_TWEEN_META, tween)
	tween.set_loops()
	tween.tween_property(control, "scale", Vector2(amount, amount), duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(control, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func is_busy(control: Control) -> bool:
	return bool(control.get_meta(_BUSY_META, false))


static func kill(control: Control) -> void:
	if control.has_meta(_TWEEN_META):
		var existing: Variant = control.get_meta(_TWEEN_META)
		if existing is Tween and (existing as Tween).is_valid():
			(existing as Tween).kill()
		control.remove_meta(_TWEEN_META)
	control.set_meta(_BUSY_META, false)


static func _begin(control: Control) -> Tween:
	_bind_pivot(control)
	kill(control)
	var tween := control.create_tween()
	_track(control, tween)
	return tween


static func _track(control: Control, tween: Tween) -> void:
	control.set_meta(_TWEEN_META, tween)
	control.set_meta(_BUSY_META, true)
	tween.finished.connect(func() -> void:
		if control.get_meta(_TWEEN_META, null) != tween:
			return
		control.set_meta(_BUSY_META, false)
	)


static func _bind_pivot(control: Control) -> void:
	control.pivot_offset = control.size * 0.5
	if bool(control.get_meta(_PIVOT_META, false)):
		return
	control.set_meta(_PIVOT_META, true)
	control.resized.connect(func() -> void:
		control.pivot_offset = control.size * 0.5
	)
