class_name Coin
extends Area2D

signal recycled(coin: Coin)

const BASE_VALUE := 1

@onready var _burst: CPUParticles2D = $PickupBurst

var _taken: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	if _burst != null:
		_burst.emitting = false
		ParticleArt.apply_dot(_burst)


func prepare_for_spawn(at: Vector2) -> void:
	_taken = false
	position = at
	visible = true
	# Physics callbacks cannot flip monitoring in place.
	set_deferred("monitoring", true)
	if _burst != null:
		_burst.emitting = false


func sleep_for_pool() -> void:
	_taken = true
	visible = false
	set_deferred("monitoring", false)
	if _burst != null:
		_burst.emitting = false


func _on_body_entered(body: Node2D) -> void:
	if _taken:
		return
	if not body is PlayerCar:
		return
	_taken = true
	visible = false
	set_deferred("monitoring", false)
	_play_pickup_burst()
	EventBus.coin_collected.emit(BASE_VALUE)
	recycled.emit(self)


func _play_pickup_burst() -> void:
	var host := get_parent()
	if host != null and host.has_method("play_pickup_burst"):
		host.play_pickup_burst(global_position)
		return
	if _burst == null:
		return
	_burst.restart()
	_burst.emitting = true
