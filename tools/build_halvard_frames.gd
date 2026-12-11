extends SceneTree
## tools/build_halvard_frames.gd — новый облик Хальварда (паладин Света
## Бальдра, Character/ART_PROMPTS_HALVARD.md): перекладывает кадры рыцаря в
## Player_scene/player.tres с листов белого рыцаря из пака
## (Character/CharacterAnimationAssets/Knight_Character/) на листы генератора.
##
## Клипы, их число кадров, длительности кадров и строки направлений остаются
## прежними — меняются только картинки. Поэтому AnimationPlayer в player.tscn
## (кадры, вызовы хитбокса и вспышек) не трогается. Окна удара под новые
## взмахи пересчитываются отдельно.
##
## Запуск (из корня проекта). Сначала импорт новых листов:
##   Godot --headless --path . --import
## Отчёт без записи (что откуда берётся; рост и опора фигуры -> scale и
## offset спрайта):
##   Godot --headless --path . -s res://tools/build_halvard_frames.gd
## Запись:
##   ... -s res://tools/build_halvard_frames.gd -- --write
## Параметры: --src=res://Character/Halvard_Baldr/ (папка листов),
##   --out=res://Player_scene/player.tres (куда писать SpriteFrames)
##
## Листы генератора — тот же формат, что у пака: 15 кадров x 8 строк по
## 128 px, строки Right, Down_Right, Down, Down_Left, Left, Up_Left, Up,
## Up_Right. Строка кадра берётся та же, что в старом клипе: Backwards_ и
## Turn_ нарочно берут противоположную строку.

const FRAMES := "res://Player_scene/player.tres"
const CELL := 128
const SUFFIXES := ["_Down_Left", "_Down_Right", "_Up_Left", "_Up_Right",
		"_Down", "_Up", "_Left", "_Right"]

## Клип (без направления) → [лист генератора]. Кадр берётся тот же по
## номеру, что в старом листе (у клипов бывает 7-17 кадров, с повторами и
## с середины листа). Листа нет —
## клип остаётся на старых кадрах (в отчёте «старые»)
const MAP := {
	"Idle": ["Idle"],
	"Walk": ["Walk"],
	"Run": ["Run"],
	"Backwards": ["RunBackwards"],
	"Dodge": ["RunBackwards"],
	"StrafeLeft": ["StrafeLeft"],
	"StrafeRight": ["StrafeRight"],
	"Rolling": ["Rolling"],
	"Take_Damage": ["TakeDamage"],
	"Stunned": ["TakeDamage"],
	"Attack": ["Attack1"],
	"Attack_2": ["Attack6"],
	"Attack_3": ["Attack4"],
	"Attack_4": ["Attack2"],
	"Run_Attack": ["AttackRun"],
	"Kick": ["Kick"],
	# Блок: кадры 8-14 — щит уже поднят и держится
	"Block": ["Taunt"],
	"Parry": ["Special1"],
	"Turn": ["180Turn"],
	"Started": ["Idle2"],
}


func _init() -> void:
	var src := "res://Character/Halvard_Baldr/"
	var out := FRAMES
	var write := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--src="):
			src = a.trim_prefix("--src=")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a == "--write":
			write = true
	if not src.ends_with("/"):
		src += "/"

	var old: SpriteFrames = load(FRAMES)
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	var sheets := {}
	var report := {}
	var bad := 0
	var names := old.get_animation_names()
	names.sort()
	for anim in names:
		sf.add_animation(anim)
		sf.set_animation_speed(anim, old.get_animation_speed(anim))
		sf.set_animation_loop(anim, old.get_animation_loop(anim))
		var clip := _clip(anim)
		var m: Array = MAP.get(clip, [])
		var tex: Texture2D = null
		if not m.is_empty():
			tex = _sheet(sheets, src + m[0] + ".png")
		for i in old.get_frame_count(anim):
			var ot := old.get_frame_texture(anim, i)
			var dur := old.get_frame_duration(anim, i)
			if tex == null or not (ot is AtlasTexture):
				sf.add_frame(anim, ot, dur)
				continue
			var r: Rect2 = (ot as AtlasTexture).region
			var col := int(r.position.x / CELL)
			if col < 0 or col >= tex.get_width() / CELL:
				push_error("%s: кадр %d вне листа %s" % [anim, col, m[0]])
				bad += 1
				col = clampi(col, 0, tex.get_width() / CELL - 1)
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(col * CELL, r.position.y, CELL, CELL)
			sf.add_frame(anim, at, dur)
		report[clip] = m[0] if tex != null else "старые"

	print("— Хальвард: откуда кадры (", src, ")")
	var clips := report.keys()
	clips.sort()
	for c in clips:
		print("  ", c, " ← ", report[c])
	_feet_report(old, sf)
	if bad > 0:
		print("ОШИБКИ: ", bad, " кадров вне листа — не пишу")
	elif write:
		print("запись ", out, ": ", ResourceSaver.save(sf, out))
	else:
		print("(отчёт; для записи: -- --write)")
	quit()


func _clip(anim: String) -> String:
	for s in SUFFIXES:
		if anim.ends_with(s):
			return anim.trim_suffix(s)
	return anim


func _sheet(cache: Dictionary, path: String) -> Texture2D:
	if cache.has(path):
		return cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
		if t != null and (t.get_width() != CELL * 15 or t.get_height() != CELL * 8):
			push_error("%s: %dx%d, ждали 1920x1024" % [path, t.get_width(), t.get_height()])
			t = null
	cache[path] = t
	return t


## Ноги и рост: по стойке (Idle_) и бегу (Run_) во всех направлениях —
## низ фигуры, её верх и середина у земли, старое и новое (медиана по
## кадрам). Отсюда — scale и offset спрайта PlayerAnim в player.tscn, чтобы
## Хальвард остался того же роста и стоял ногами в той же точке
func _feet_report(old: SpriteFrames, sf: SpriteFrames) -> void:
	var imgs := {}
	var o := {"b": [], "t": [], "x": []}
	var n := {"b": [], "t": [], "x": []}
	for clip in ["Idle", "Run"]:
		for s in SUFFIXES:
			var anim: String = clip + s
			if not sf.has_animation(anim):
				continue
			for i in sf.get_frame_count(anim):
				var a := _measure(imgs, old.get_frame_texture(anim, i))
				var b := _measure(imgs, sf.get_frame_texture(anim, i))
				if a.w < 0.0 or b.w < 0.0:
					continue
				o.b.append(a.x); o.t.append(a.y); o.x.append(a.z)
				n.b.append(b.x); n.t.append(b.y); n.x.append(b.z)
	if o.b.is_empty():
		print("— ноги: новых кадров стойки/бега нет")
		return
	var ob := _median(o.b)
	var ot := _median(o.t)
	var ox := _median(o.x)
	var nb := _median(n.b)
	var nt := _median(n.t)
	var nx := _median(n.x)
	print("— фигура в клетке 128 (медиана): низ / верх / середина у земли")
	print("  старая: %.0f / %.0f / %.1f, рост %.0f" % [ob, ot, ox, ob - ot])
	print("  новая:  %.0f / %.0f / %.1f, рост %.0f" % [nb, nt, nx, nb - nt])
	# Старый спрайт: scale (0.640625, 0.78125), offset 0, centered
	const OLD_SCALE := Vector2(0.640625, 0.78125)
	var s := OLD_SCALE.y * (ob - ot) / maxf(nb - nt, 1.0)
	var off := Vector2((ox - 64.0) * OLD_SCALE.x / s - (nx - 64.0),
			(ob - 64.0) * OLD_SCALE.y / s - (nb - 64.0))
	print("  тот же рост и опора: scale = (%.3f, %.3f), offset = (%.1f, %.1f)" % [s, s, off.x, off.y])


func _median(a: Array) -> float:
	var b := a.duplicate()
	b.sort()
	return float(b[b.size() / 2])


## Фигура в кадре: x — нижний край, y — верхний, z — середина по x в нижних
## 6 px, w < 0 — пустой кадр. Вшитая тень не в счёт: у пака рыцаря она чисто
## чёрная (яркость 0) и полупрозрачная, поэтому берём пиксели с альфой от
## 0.85 и ярче 0.03
func _measure(cache: Dictionary, t: Texture2D) -> Vector4:
	if not (t is AtlasTexture):
		return Vector4(0, 0, 0, -1)
	var at := t as AtlasTexture
	var key := at.atlas.resource_path
	if not cache.has(key):
		# Импортированный лист сжат (get_pixel не работает) — читаем исходный PNG
		cache[key] = Image.load_from_file(ProjectSettings.globalize_path(key))
	var img: Image = cache[key]
	var r := Rect2i(at.region)
	var bottom := -1
	var top := -1
	for y in r.size.y:
		for x in r.size.x:
			var c := img.get_pixel(r.position.x + x, r.position.y + y)
			if c.a >= 0.85 and c.v > 0.03:
				if top < 0:
					top = y
				bottom = y
				break
	if bottom < 0:
		return Vector4(0, 0, 0, -1)
	var sx := 0.0
	var cnt := 0
	for y in range(maxi(bottom - 6, 0), bottom + 1):
		for x in r.size.x:
			var c := img.get_pixel(r.position.x + x, r.position.y + y)
			if c.a >= 0.85 and c.v > 0.03:
				sx += x
				cnt += 1
	return Vector4(bottom, top, sx / maxf(cnt, 1), 1)
