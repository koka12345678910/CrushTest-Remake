extends SceneTree
## tools/enemy_feet.gd — где у врага ноги и макушка в каждом кадре листов.
##
## Нужен reference_map_level/scripts/enemy_light.gd: тени врагов от огня и
## луны кладутся от ног, а контактное пятно стоит под ногами, даже когда враг
## в выпаде уходит вперёд внутри ячейки. Считать это в игре — значит
## распаковывать сжатые листы прямо в бою (подвисание и сотни МБ памяти),
## поэтому всё считается здесь один раз.
##
## Запуск (из корня проекта):
##   Godot --headless --path . --script res://tools/enemy_feet.gd
## Перезапускать после пересборки листов (build_enemy_anims.gd --clean) или
## при новом враге.
##
## Пишет res://enemy/enemy_feet.json:
##   { "res://путь/лист.png": [x, y, top, tx, ty, ...] } — по 5 чисел на ячейку
##   128 px, построчно; x, y — точка ног (тексели ячейки), top — верх фигуры,
##   tx, ty — самая дальняя от груди точка фигуры: в кадрах удара это кончик
##   оружия (по нему enemy/fx/enemy_vfx.gd ведёт след взмаха и ставит
##   вспышку у дула); -1 — пустая ячейка.

const OUT := "res://enemy/enemy_feet.json"
const ROOTS := ["res://enemy/humans", "res://enemy/beasts"]
const CELL := 128


func _init() -> void:
	var sheets := {}
	for root in ROOTS:
		_collect(root, sheets)
	var out := {}
	for path in sheets.keys():
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null:
			push_warning("не читается: " + path)
			continue
		img.convert(Image.FORMAT_RGBA8)
		out[path] = _scan(img)
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("enemy_feet: листов ", out.size(), " -> ", OUT)
	quit()


## Все листы из *_frames.tres в папках врагов
func _collect(dir: String, sheets: Dictionary) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_collect(dir.path_join(sub), sheets)
	for file in d.get_files():
		if not file.ends_with("_frames.tres"):
			continue
		var txt := FileAccess.get_file_as_string(dir.path_join(file))
		var re := RegEx.create_from_string('path="(res://[^"]+\\.png)"')
		for m in re.search_all(txt):
			sheets[m.get_string(1)] = true


func _scan(img: Image) -> PackedInt32Array:
	var cols := img.get_width() / CELL
	var rows := img.get_height() / CELL
	var res := PackedInt32Array()
	var data := img.get_data()
	var w := img.get_width()
	for cy in rows:
		for cx in cols:
			var bottom := -1
			var top := -1
			for y in range(CELL - 1, -1, -1):
				if _row_has(data, w, cx * CELL, cy * CELL + y):
					bottom = y
					break
			if bottom < 0:
				res.append_array([-1, -1, -1, -1, -1])
				continue
			for y in CELL:
				if _row_has(data, w, cx * CELL, cy * CELL + y):
					top = y
					break
			# x ног — среднее по нижним 4 строкам тела
			var sum := 0
			var n := 0
			for y in range(maxi(bottom - 3, 0), bottom + 1):
				for x in CELL:
					if _solid(data, w, cx * CELL + x, cy * CELL + y):
						sum += x
						n += 1
			var fx := roundi(float(sum) / maxi(n, 1))
			# Ряд листа — направление взгляда (right, down_right, down, ... по кругу)
			var face := Vector2.from_angle(cy * PI * 0.25)
			var tip := _tip(data, w, cx * CELL, cy * CELL, Vector2(fx, bottom - (bottom - top) * 0.55), face)
			res.append_array([fx, bottom + 1, top, tip.x, tip.y])
	return res


func _row_has(data: PackedByteArray, w: int, x0: int, y: int) -> bool:
	for x in CELL:
		if _solid(data, w, x0 + x, y):
			return true
	return false


## Тело: почти непрозрачное и не чисто чёрное (запечённая тень у некоторых
## листов — чёрная полупрозрачная)
func _solid(data: PackedByteArray, w: int, x: int, y: int) -> bool:
	var i := (y * w + x) * 4
	return data[i + 3] >= 230 and maxi(data[i], maxi(data[i + 1], data[i + 2])) >= 5


## Кончик оружия: самая дальняя от груди точка, с перевесом в сторону взгляда
## (у копья два дальних конца — остриё впереди, древко сзади; без перевеса
## "кончик" прыгал между ними, и след взмаха разлетался веером)
func _tip(data: PackedByteArray, w: int, x0: int, y0: int, chest: Vector2, face: Vector2) -> Vector2i:
	var best := Vector2i(roundi(chest.x), roundi(chest.y))
	var best_d := -1.0
	for y in CELL:
		for x in CELL:
			if not _solid(data, w, x0 + x, y0 + y):
				continue
			var v := Vector2(x, y) - chest
			var d := v.length() + 0.8 * v.dot(face)
			if d > best_d:
				best_d = d
				best = Vector2i(x, y)
	return best
