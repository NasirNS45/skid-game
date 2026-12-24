class_name ParticleArt
extends RefCounted

## Soft circular particle sprites. CPUParticles2D draws squares when texture is null.

static var _dot: ImageTexture
static var _spark: ImageTexture
static var _fade: Gradient


static func warm() -> void:
	soft_dot()
	spark()
	fade_ramp()


static func soft_dot() -> ImageTexture:
	if _dot == null:
		_dot = _make_radial(32, 0.92)
	return _dot


static func spark() -> ImageTexture:
	if _spark == null:
		_spark = _make_radial(24, 0.72)
	return _spark


static func apply_dot(particles: CPUParticles2D) -> void:
	if particles == null:
		return
	particles.texture = soft_dot()
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	particles.color_ramp = fade_ramp()


static func apply_spark(particles: CPUParticles2D) -> void:
	if particles == null:
		return
	particles.texture = spark()
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	particles.color_ramp = fade_ramp()


static func fade_ramp() -> Gradient:
	if _fade == null:
		_fade = Gradient.new()
		_fade.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		_fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	return _fade


static func _make_radial(size: int, core: float) -> ImageTexture:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(float(size - 1) * 0.5, float(size - 1) * 0.5)
	var radius := float(size) * 0.5
	for y in size:
		for x in size:
			var dist := Vector2(float(x), float(y)).distance_to(center) / radius
			var alpha := 0.0
			if dist < 1.0:
				var falloff := clampf((1.0 - dist) / maxf(1.0 - core, 0.001), 0.0, 1.0)
				alpha = falloff * falloff
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)
