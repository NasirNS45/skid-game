class_name CoinVisual
extends Node2D

const SPIN_SPEED := 2.4
const PULSE_SPEED := 3.2
const RIM_RADIUS := 16.0
const BODY_RADIUS := 13.2
const RING_RADIUS := 20.0
const HALO_RADIUS := 22.0
const DARK_RIM_RADIUS := 17.6

var _age: float = 0.0
var _pulse_step: int = -1


func _ready() -> void:
	z_index = 0


func _process(delta: float) -> void:
	_age += delta
	rotation += delta * SPIN_SPEED
	var pulse := 0.55 + 0.45 * (sin(_age * PULSE_SPEED) + 1.0) * 0.5
	var step := int(pulse * 12.0)
	if step == _pulse_step:
		return
	_pulse_step = step
	queue_redraw()


func _draw() -> void:
	var pulse := 0.55 + 0.45 * (sin(_age * PULSE_SPEED) + 1.0) * 0.5
	var halo := Color(1.0, 0.82, 0.28, 0.22)
	draw_circle(Vector2.ZERO, HALO_RADIUS + pulse * 1.6, halo)
	var glow := Color(1.0, 0.84, 0.28, 0.18 + 0.22 * pulse)
	draw_arc(Vector2.ZERO, RING_RADIUS + pulse * 2.4, 0.0, TAU, 36, glow, 3.2, true)
	draw_circle(Vector2.ZERO, DARK_RIM_RADIUS, Color(0.18, 0.08, 0.02, 0.95))
	draw_circle(Vector2.ZERO, RIM_RADIUS + 1.4, Color("#8a4e08"))
	draw_circle(Vector2.ZERO, BODY_RADIUS, Color("#ffc83d"))
	draw_arc(Vector2.ZERO, 11.0, 0.35, PI - 0.15, 18, Color("#fff3b0"), 2.0, true)
	draw_circle(Vector2(-2.4, -3.2), 4.6, Color(1.0, 0.95, 0.72, 0.88))
	_draw_emblem()


func _draw_emblem() -> void:
	var ink := Color("#8a4e08")
	draw_circle(Vector2.ZERO, 4.4, Color("#f0b429"))
	draw_arc(Vector2.ZERO, 4.4, 0.0, TAU, 18, ink, 1.4, true)
	draw_line(Vector2(-2.2, 0.0), Vector2(2.2, 0.0), ink, 1.5, true)
	draw_line(Vector2(0.0, -2.2), Vector2(0.0, 2.2), ink, 1.5, true)
