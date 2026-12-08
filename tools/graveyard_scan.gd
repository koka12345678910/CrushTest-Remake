extends SceneTree
## Отчёт: что стоит в локации кладбища (штампы тайлов по видам, пачка
## спрайтов по регионам листа, узлы без материала). Только читает.
##   godot --headless --path . -s res://tools/graveyard_scan.gd

const CHUNK := "res://Levels/graveyard/graveyard_location.tscn"
const GY := preload("res://tools/graveyard_stamps.gd")


func _initialize() -> void:
	var loc: Node2D = (load(CHUNK) as PackedScene).instantiate()
	var stamps := GY.find_stamps(loc)
	var kinds := {}
	for s in stamps:
		kinds[s.kind] = kinds.get(s.kind, 0) + 1
	var keys := kinds.keys()
	keys.sort()
	for k in keys:
		print("stamp %-22s %d" % [k, kinds[k]])
	var unknown := stamps.filter(func(s): return s.kind.begins_with("?"))
	for s in unknown.slice(0, 20):
		print("  ? ", s)
	var batch := loc.get_node("PropBatch")
	var items: PackedFloat32Array = batch.get("items")
	var gp := {}
	for i in range(0, items.size(), 11):
		var r := Rect2(items[i + 6], items[i + 7], items[i + 8], items[i + 9])
		var nm := GY.gp_name(r)
		gp[nm] = gp.get(nm, 0) + 1
	print("PropBatch: ", gp)
	for nm in ["GroundDecor", "CampfireRings"]:
		var b := loc.get_node_or_null(nm)
		if b == null:
			continue
		var it: PackedFloat32Array = b.get("items")
		var g := {}
		for i in range(0, it.size(), 11):
			var n2 := GY.gp_name(Rect2(it[i + 6], it[i + 7], it[i + 8], it[i + 9]))
			g[n2] = g.get(n2, 0) + 1
		print(nm, ": ", g)
	for ch in loc.get_children():
		var ci := ch as CanvasItem
		print("node %-22s %-16s mat=%s z=%s pos=%s" % [ch.name, ch.get_class(),
				"-" if ci == null else (str(ci.material.get_class()) if ci.material else "null"),
				"-" if ci == null else str(ci.z_index), str(ch.get("position"))])
	quit()
