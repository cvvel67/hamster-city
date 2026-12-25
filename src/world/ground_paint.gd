class_name GroundPaint
extends RefCounted
## CPU-side paint map sampled by the terrain and ground cover shaders.
## R trails worn by paws, G paving, B soil, A contact shade under buildings. 4 px per tile.

const PX := 4
var size: int
var img: Image
var tex: ImageTexture
var dirty := false
var _static: Image


func _init(map_size: int) -> void:
	size = map_size * PX
	img = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	_static = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	tex = ImageTexture.create_from_image(img)


## Remembers the landscape's own paint so buildings can be repainted from scratch.
func freeze() -> void:
	_static.copy_from(img)


func reset(area := Rect2i()) -> void:
	if area.size == Vector2i.ZERO:
		img.copy_from(_static)
	else:
		var px := Rect2i(area.position * PX, area.size * PX).intersection(Rect2i(0, 0, size, size))
		img.blit_rect(_static, px, px.position)
	dirty = true


func flush() -> void:
	if dirty:
		tex.update(img)
		dirty = false


## Soft round brush writing the maximum into one channel.
func dab(x: float, z: float, radius: float, channel: int, value: float, soft := 0.6) -> void:
	var cx := x * PX
	var cz := z * PX
	var r := radius * PX
	for j in range(maxi(int(cz - r - 1), 0), mini(int(cz + r + 2), size)):
		for i in range(maxi(int(cx - r - 1), 0), mini(int(cx + r + 2), size)):
			var d := Vector2(i + 0.5 - cx, j + 0.5 - cz).length()
			var a := clampf((r - d) / maxf(r * soft, 0.001), 0.0, 1.0) * value
			if a > 0.0:
				var c := img.get_pixel(i, j)
				if a > c[channel]:
					c[channel] = a
					img.set_pixel(i, j, c)
	dirty = true


## Rounded rectangle in tile space with a falloff outside the rect.
func rect(x0: float, z0: float, x1: float, z1: float, channel: int, value: float, falloff: float, corner := 0.6) -> void:
	var c := Vector2(x0 + x1, z0 + z1) * 0.5
	var h := Vector2(x1 - x0, z1 - z0) * 0.5 - Vector2(corner, corner)
	for j in range(maxi(int((z0 - falloff) * PX), 0), mini(int((z1 + falloff) * PX) + 1, size)):
		for i in range(maxi(int((x0 - falloff) * PX), 0), mini(int((x1 + falloff) * PX) + 1, size)):
			var q := (Vector2(i + 0.5, j + 0.5) / PX - c).abs() - h
			var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - corner
			var a := clampf(1.0 - d / falloff, 0.0, 1.0) * value
			if a > 0.0:
				var px := img.get_pixel(i, j)
				if a > px[channel]:
					px[channel] = a
					img.set_pixel(i, j, px)
	dirty = true


func clear_area(x0: int, z0: int, x1: int, z1: int, keep_trail := true) -> void:
	for j in range(maxi(z0 * PX, 0), mini(z1 * PX, size)):
		for i in range(maxi(x0 * PX, 0), mini(x1 * PX, size)):
			var c := img.get_pixel(i, j)
			img.set_pixel(i, j, Color(c.r if keep_trail else 0.0, 0, 0, 0))
	dirty = true
