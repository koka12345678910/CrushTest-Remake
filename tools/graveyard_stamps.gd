extends RefCounted
## Распознавание того, из чего генератор (tools/graveyard_generator.gd)
## собрал кладбище: штампы тайлов в слоях Objects1..6 и спрайты листа
## ground_&_props в пачках (PropBatch, GroundDecor, CampfireRings).
## Общий код для tools/graveyard_scan.gd и tools/graveyard_art.gd.

const T := 16
const OBJ_LAYERS := ["Objects1", "Objects2", "Objects3", "Objects4", "Objects5", "Objects6"]

## Листы тайлов -> короткое имя (как в генераторе)
const SHEETS := {
	"res://TileMap/TX Tileset Wall.png": "wall",
	"res://TileMap/TX Props.png": "props",
	"res://TileMap/TX Plant.png": "plant",
	"res://TileMap/EFOutside_B.png": "ef",
	"res://TileMap/Forest Tileset.png": "forest",
	"res://TileMap/houses.png": "houses",
	"res://TileMap/DampDungeons/DungeonDecorations.png": "dd",
	"res://TileMap/Trees/tree2.png": "tree_dark",
	"res://TileMap/Trees/tree1.png": "tree_autumn",
}

## Штампы генератора: имя -> [лист, x, y, w, h] (клетки листа)
const ST := {
	"pine": ["forest", 9, 18, 3, 4], "round_tree": ["forest", 20, 18, 3, 4],
	"big_pine": ["ef", 13, 14, 4, 7], "dead_tree": ["ef", 6, 14, 6, 7], "birch": ["ef", 0, 5, 2, 7],
	"twisted_tree": ["ef", 0, 12, 6, 9],
	"oak1": ["plant", 1, 0, 8, 10], "oak2": ["plant", 10, 0, 6, 10], "oak3": ["plant", 18, 1, 6, 9],
	"bush1": ["plant", 2, 12, 2, 2], "bush2": ["plant", 6, 12, 2, 2], "bush3": ["plant", 9, 11, 3, 3],
	"bush4": ["plant", 13, 11, 3, 3], "bush5": ["plant", 21, 11, 3, 3],
	"stump": ["ef", 27, 18, 3, 3], "stump2": ["ef", 27, 15, 3, 3],
	"slab": ["props", 14, 1, 2, 3], "slab_tall": ["props", 14, 5, 2, 5], "grave_round": ["props", 14, 11, 2, 3],
	"grave_rip": ["props", 14, 14, 2, 4], "grave_cross": ["props", 14, 18, 2, 4], "grave_small": ["props", 18, 15, 2, 3],
	"grave_block": ["props", 18, 19, 2, 3], "coffin_up": ["props", 18, 9, 2, 5], "sarcophagus": ["props", 18, 5, 4, 3],
	"broken_slab": ["props", 24, 0, 2, 4], "broken_slab2": ["props", 24, 6, 2, 4], "statue": ["props", 27, 1, 4, 5],
	"pillar": ["props", 22, 10, 2, 6], "pillar_broken": ["props", 26, 12, 2, 4], "stone_ring": ["props", 26, 22, 4, 4],
	"rock_big": ["props", 0, 26, 4, 4], "barrel": ["props", 10, 9, 2, 3], "vase": ["props", 10, 13, 2, 3],
	"crate": ["props", 10, 1, 2, 3], "door": ["props", 2, 6, 2, 4],
	"roof_long": ["houses", 4, 1, 12, 7], "chapel": ["houses", 22, 9, 16, 17],
	"runestone": ["ef", 45, 15, 2, 3], "runestone2": ["ef", 45, 19, 2, 3], "bones_rock": ["dd", 25, 9, 2, 2],
}

const GRAVES := ["slab", "slab_tall", "grave_round", "grave_rip", "grave_cross", "grave_small",
	"grave_block", "broken_slab", "broken_slab2", "coffin_up"]
const TREES := ["pine", "round_tree", "big_pine", "dead_tree", "birch", "twisted_tree", "oak1", "oak2", "oak3"]
const BUSHES := ["bush1", "bush2", "bush3", "bush4", "bush5"]

## Регионы листа ground_&_props (как в генераторе GP_SPR)
const GP_SPR := {
	"stone_a": Rect2(20, 576, 141, 49), "stone_b": Rect2(184, 577, 72, 48),
	"stone_c": Rect2(278, 577, 116, 46), "stone_d": Rect2(20, 643, 236, 45),
	"stone_v": Rect2(566, 573, 33, 133),
	"pal_a": Rect2(20, 487, 97, 71), "pal_b": Rect2(137, 487, 121, 68),
	"pal_c": Rect2(280, 486, 114, 69), "pal_d": Rect2(415, 487, 121, 69), "pal_e": Rect2(556, 487, 58, 70),
	"bush_1": Rect2(764, 29, 54, 53), "bush_2": Rect2(839, 23, 64, 71), "bush_3": Rect2(758, 100, 65, 57),
	"bush_4": Rect2(847, 103, 56, 56), "bush_5": Rect2(963, 182, 53, 59), "bush_6": Rect2(1120, 178, 48, 51),
	"bush_7": Rect2(809, 260, 44, 60), "bush_8": Rect2(1439, 219, 53, 53), "bush_9": Rect2(1420, 293, 47, 46),
	"bush_10": Rect2(1475, 300, 38, 39),
	"rock_1": Rect2(975, 101, 58, 53), "rock_2": Rect2(1043, 133, 69, 65), "rock_3": Rect2(879, 256, 67, 68),
	"rock_4": Rect2(1024, 238, 74, 66), "rock_5": Rect2(968, 254, 39, 46), "rock_6": Rect2(1058, 325, 60, 67),
	"sprout_1": Rect2(924, 39, 29, 43), "sprout_2": Rect2(924, 99, 24, 17), "sprout_3": Rect2(930, 132, 21, 20),
	"sprout_4": Rect2(761, 254, 30, 25), "sprout_5": Rect2(762, 290, 31, 29), "sprout_6": Rect2(832, 335, 25, 27),
	"sprout_7": Rect2(1494, 264, 24, 22), "sprout_8": Rect2(1478, 351, 26, 25),
	"pebble_1": Rect2(805, 70, 11, 11), "pebble_2": Rect2(1102, 241, 11, 14),
	"campfire_ring": Rect2(471, 767, 68, 65),
	"tent_white": Rect2(804, 555, 103, 93), "tent_red": Rect2(946, 414, 90, 117),
	"bedroll_white": Rect2(1108, 746, 58, 52), "bedroll_red": Rect2(1082, 808, 86, 38),
	"log_bench": Rect2(402, 896, 110, 32), "log_bench2": Rect2(413, 867, 92, 27),
	"pot_stand": Rect2(618, 700, 88, 59), "well": Rect2(727, 703, 49, 46),
	"woodpile": Rect2(688, 873, 104, 56), "firewood": Rect2(696, 953, 40, 47),
	"barrel": Rect2(192, 848, 42, 56), "barrel_small": Rect2(133, 857, 40, 48),
	"crate": Rect2(319, 862, 55, 53), "crate_stack": Rect2(1297, 567, 61, 61), "crate_tall": Rect2(758, 943, 37, 59),
	"sack_cart": Rect2(712, 769, 66, 61), "jug": Rect2(246, 869, 27, 46), "bucket": Rect2(388, 951, 26, 40),
	"banner_red": Rect2(146, 711, 51, 110), "banner_red2": Rect2(348, 712, 53, 115),
	"scythe": Rect2(27, 718, 36, 111), "handcart": Rect2(1424, 725, 88, 62),
}


static func gp_name(r: Rect2) -> String:
	for nm in GP_SPR:
		var g: Rect2 = GP_SPR[nm]
		if absf(g.position.x - r.position.x) < 1.0 and absf(g.size.x - r.size.x) < 1.0 \
				and r.position.y >= g.position.y - 1.0 and r.end.y <= g.end.y + 1.0:
			return nm
	return "?%s" % r


## Штампы во всех слоях объектов. Каждый — словарь:
## kind (имя штампа, "tree:<лист>" для деревьев с листов TileMap/Trees,
## "wall" для кладки, "?..." — не узнан), layer, cells (клетки карты),
## foot (точка основания в координатах локации), rect (клетки, Rect2i),
## solid (есть ли клетки с коллизией)
static func find_stamps(loc: Node) -> Array:
	var out := []
	for lname in OBJ_LAYERS:
		var l := loc.get_node_or_null(lname) as TileMapLayer
		if l == null:
			continue
		var by_src := {}
		for c in l.get_used_cells():
			var sid := l.get_cell_source_id(c)
			var src := l.tile_set.get_source(sid) as TileSetAtlasSource
			var sheet: String = SHEETS.get(src.texture.resource_path, "?" + src.texture.resource_path.get_file())
			var ac := l.get_cell_atlas_coords(c)
			var key := "%d|%d|%d" % [sid, c.x - ac.x, c.y - ac.y]
			if not by_src.has(key):
				by_src[key] = {"sheet": sheet, "cells": {}}
			by_src[key].cells[c] = ac
		for key in by_src:
			var g: Dictionary = by_src[key]
			# связные куски (8 соседей) — отдельные штампы
			var left: Dictionary = g.cells.duplicate()
			while not left.is_empty():
				var start: Vector2i = left.keys()[0]
				var st := [start]
				left.erase(start)
				var cells := {}
				while not st.is_empty():
					var p: Vector2i = st.pop_back()
					cells[p] = g.cells[p]
					for dy in [-1, 0, 1]:
						for dx in [-1, 0, 1]:
							var q := p + Vector2i(dx, dy)
							if left.has(q):
								left.erase(q)
								st.append(q)
				out.append(_describe(l, g.sheet, cells))
	return out


static func _describe(l: TileMapLayer, sheet: String, cells: Dictionary) -> Dictionary:
	var mn := Vector2i(1 << 20, 1 << 20)
	var mx := -mn
	var amn := mn
	var amx := -mn
	var solid_x := []
	var src_id := -1
	for c in cells:
		var ac: Vector2i = cells[c]
		mn = Vector2i(mini(mn.x, c.x), mini(mn.y, c.y))
		mx = Vector2i(maxi(mx.x, c.x), maxi(mx.y, c.y))
		amn = Vector2i(mini(amn.x, ac.x), mini(amn.y, ac.y))
		amx = Vector2i(maxi(amx.x, ac.x), maxi(amx.y, ac.y))
		src_id = l.get_cell_source_id(c)
		var td := l.get_cell_tile_data(c)
		if td and td.get_collision_polygons_count(0) > 0:
			solid_x.append(c.x)
	var kind := "?%s:%s-%s" % [sheet, amn, amx]
	if sheet == "tree_dark" or sheet == "tree_autumn":
		kind = "tree:" + sheet
	elif sheet == "wall":
		kind = "wall"
	else:
		for nm in ST:
			var s: Array = ST[nm]
			if s[0] != sheet:
				continue
			var r := Rect2i(s[1], s[2], s[3], s[4])
			if r.has_point(amn) and r.has_point(amx):
				kind = nm
				break
	var fx := (mn.x + mx.x + 1) * 0.5 * T
	if not solid_x.is_empty():
		var s := 0.0
		for x in solid_x:
			s += x
		fx = (s / solid_x.size() + 0.5) * T
	var foot := l.position + Vector2(fx, (mx.y + 1) * T - 2)
	return {"kind": kind, "layer": l.name, "cells": cells.keys(), "foot": foot,
		"rect": Rect2i(mn, mx - mn + Vector2i.ONE), "solid": not solid_x.is_empty(), "src": src_id}
