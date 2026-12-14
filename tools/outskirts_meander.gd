## Извилина реки и тропы вдоль неё: печатает плотные ломаные для RIVER и ROADS
## (ничего не пишет). Запуск: godot --headless -s res://tools/outskirts_meander.gd
## Исходные RIVER/PATH — грубые оси; тропа отжимается от воды на один берег (side)
extends SceneTree
const RIVER := [Vector2(-330, -470), Vector2(-360, -200), Vector2(-420, 120), Vector2(-520, 450),
	Vector2(-620, 750), Vector2(-760, 1050), Vector2(-920, 1350), Vector2(-1120, 1650), Vector2(-1380, 1950),
	Vector2(-1600, 2250), Vector2(-1715, 2515), Vector2(-1800, 2800), Vector2(-1880, 3100)]
const PATH := [Vector2(-1600, 2520), Vector2(-1450, 2280), Vector2(-1230, 1960), Vector2(-980, 1640), Vector2(-770, 1330),
	Vector2(-610, 1020), Vector2(-470, 720), Vector2(-370, 420), Vector2(-270, 130), Vector2(-200, -150)]
const BRIDGE := Vector2(-1720, 2515)
static func smooth(pts: Array, step: float) -> Array:
	var out := []
	for i in pts.size() - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		var n := maxi(1, ceili(p1.distance_to(p2) / step))
		for k in n:
			var t := float(k) / n
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	out.append(pts[pts.size() - 1])
	return out
static func wiggle(pts: Array, amp: float, l1: float, l2: float, ph: float, keep: Array) -> Array:
	var out := []
	var s := 0.0
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector2).distance_to(pts[i + 1])
	for i in pts.size():
		var p: Vector2 = pts[i]
		if i > 0:
			s += p.distance_to(pts[i - 1])
		var t: Vector2 = ((pts[mini(i + 1, pts.size() - 1)] as Vector2) - (pts[maxi(i - 1, 0)] as Vector2)).normalized()
		var nrm := Vector2(-t.y, t.x)
		var a := (sin(s / l1 + ph) + 0.5 * sin(s / l2 + ph * 2.3)) * amp
		var w := clampf(minf(s, total - s) / 300.0, 0.0, 1.0)
		for kp in keep:
			w = minf(w, clampf((p.distance_to(kp) - 120.0) / 260.0, 0.0, 1.0))
		out.append(p + nrm * a * w)
	return out
static func dist_poly(p: Vector2, pl: Array) -> Array:
	var best := INF
	var bq := Vector2.ZERO
	for i in pl.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pl[i], pl[i + 1])
		if p.distance_to(q) < best:
			best = p.distance_to(q)
			bq = q
	return [best, bq]
static func fmt(pts: Array, every: int) -> String:
	var parts := []
	for i in pts.size():
		if i % every == 0 or i == pts.size() - 1:
			parts.append("Vector2(%d, %d)" % [roundi(pts[i].x), roundi(pts[i].y)])
	return ", ".join(parts)
func _initialize() -> void:
	var r := wiggle(smooth(RIVER, 60.0), 95.0, 330.0, 140.0, 0.7, [BRIDGE])
	var p0 := smooth(PATH, 60.0)
	var p := wiggle(p0, 85.0, 420.0, 190.0, 2.1, [PATH[0]])
	var rs := smooth(r, 30.0)
	var mind := INF
	var maxd := 0.0
	for i in p.size():
		var d: Array = dist_poly(p[i], rs)
		var o: Array = dist_poly(p[i], rs)
		var t0: Vector2 = Vector2(-1, 1).normalized()
		var side: Vector2 = Vector2(t0.y, -t0.x)
		var rt: Array = dist_poly((o[1] as Vector2), rs)
		side = side
		var cur: Vector2 = (p[i] as Vector2) - d[1]
		var it := 0
		while i > 1 and it < 40 and ((dist_poly(p[i], rs)[0] as float) < 185.0 or ((p[i] as Vector2) - (dist_poly(p[i], rs)[1] as Vector2)).dot(side) < 0.0):
			p[i] = (p[i] as Vector2) + side * 12.0
			it += 1
		var d2: Array = dist_poly(p[i], rs)
		if i > 2:
			mind = minf(mind, d2[0]); maxd = maxf(maxd, d2[0])
	print("RIVER: ", fmt(r, 2))
	print("PATH: ", fmt(p, 2))
	print("dist min %.0f max %.0f" % [mind, maxd])
	quit()
