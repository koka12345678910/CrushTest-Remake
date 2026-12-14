extends RefCounted
## foot_probe.gd — где на кадре героя ноги. Одни и те же данные берут тени под
## ногами (reference_map_level/scripts/hero_light.gd) и шаги (motion_feel.gd):
## линия земли клипа, опорная стопа и кадры, на которых нога касается земли.
##
## Нижняя точка фигуры за цикл бега гуляет на 10-20 px (нога поднимается), так
## что тень, привязанная к ней, скачет вместе с ногой и герой «парит». Поэтому
## земля — самая низкая точка всего клипа, а не текущего кадра.
##
## Всё считается по пикселям один раз на кадр и хранится на всю игру.

## Клипы ходьбы и стойки: у них есть линия земли и (у ходьбы) два касания
const LOCO := ["Idle", "Run_", "Walk_", "Backward", "Strafe"]

static var _feet := {}     # "rid:region" -> Vector3(x стопы, y стопы, y макушки)
static var _images := {}   # RID атласа -> Image
static var _clips := {}    # "rid_frames:anim" -> {"y": {кадр: низ}, "x": {кадр: x}, "strike": int}


static func is_loco(anim: StringName) -> bool:
	var a := String(anim).trim_prefix("Sword_")
	if a.contains("Attack"):
		return false
	for p in LOCO:
		if a.begins_with(p):
			return true
	return false


## Нижняя строка тела, среднее x по ней и верхняя строка — тексели кадра.
## Нарисованная художником чёрная тень не в счёт
static func feet(tex: Texture2D) -> Vector3:
	var at := tex as AtlasTexture
	var key := str(tex.get_rid()) if at == null else "%s:%s" % [at.atlas.get_rid(), at.region]
	if _feet.has(key):
		return _feet[key]
	var img: Image
	var region := Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
	if at and at.atlas:
		var rid := at.atlas.get_rid()
		if not _images.has(rid):
			var im := at.atlas.get_image()
			if im and im.is_compressed():
				im.decompress()
			_images[rid] = im
		img = _images[rid]
		region = Rect2i(at.region)
	else:
		img = tex.get_image()
		if img and img.is_compressed():
			img.decompress()
	var res := Vector3(region.size.x * 0.5, region.size.y * 0.82, region.size.y * 0.35)
	if img:
		var bottom := -1
		var top := -1
		for y in range(region.size.y - 1, -1, -1):
			for x in region.size.x:
				if _body(img.get_pixel(region.position.x + x, region.position.y + y)):
					bottom = y
					break
			if bottom >= 0:
				break
		for y in region.size.y:
			for x in region.size.x:
				if _body(img.get_pixel(region.position.x + x, region.position.y + y)):
					top = y
					break
			if top >= 0:
				break
		if bottom >= 0:
			var sum := 0.0
			var n := 0
			for y in range(maxi(bottom - 3, 0), bottom + 1):
				for x in region.size.x:
					if _body(img.get_pixel(region.position.x + x, region.position.y + y)):
						sum += x
						n += 1
			res = Vector3(sum / maxi(n, 1), bottom + 1, maxf(top, 0))
	_feet[key] = res
	return res


static func _body(c: Color) -> bool:
	return c.a >= 0.9 and maxf(c.r, maxf(c.g, c.b)) >= 0.02


## Что известно о ногах в текущем кадре спрайта:
##   foot   — стопа этого кадра (тексели кадра)
##   top    — макушка
##   ground — линия земли клипа (для стойки/ходьбы), x — середина шага
##   strikes — кадры касания земли (пусто, пока клип не пройден целиком)
static func read(sprite: AnimatedSprite2D) -> Dictionary:
	var frames := sprite.sprite_frames
	var anim := sprite.animation
	var tex := frames.get_frame_texture(anim, sprite.frame)
	if tex == null:
		return {}
	var f := feet(tex)
	var out := {"tex": tex, "foot": Vector2(f.x, f.y), "top": f.z, "ground": Vector2(f.x, f.y),
			"loco": is_loco(anim), "strikes": []}
	if not out["loco"]:
		return out
	var key := "%s:%s" % [frames.get_rid().get_id(), anim]
	if not _clips.has(key):
		_clips[key] = {"y": {}, "x": {}, "strike": -1}
	var c: Dictionary = _clips[key]
	c["y"][sprite.frame] = f.y
	c["x"][sprite.frame] = f.x
	var low := 0.0
	var mid := 0.0
	var mean := 0.0
	for k in c["y"]:
		low = maxf(low, c["y"][k])
		mid += c["x"][k]
		mean += c["y"][k]
	# Тень под фигурой — между самой низкой и средней точкой: при беге на камеру
	# ноги расходятся в глубину, по самой низкой тень отстаёт вниз на полшага
	out["ground"] = Vector2(mid / c["x"].size(), lerpf(mean / c["y"].size(), low, 0.25))
	var count := frames.get_frame_count(anim)
	if count >= 4 and c["y"].size() == count:
		if c["strike"] < 0:
			# Первое касание — где нога впервые дошла до самой земли, второе —
			# через полцикла (шаги левой и правой равны)
			for i in count:
				if c["y"][i] >= low - 0.5 and c["y"][(i + count - 1) % count] < low - 0.5:
					c["strike"] = i
					break
			if c["strike"] < 0:
				c["strike"] = 0
		out["strikes"] = [c["strike"], (c["strike"] + count / 2) % count]
	return out
