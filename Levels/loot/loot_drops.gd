extends RefCounted
## loot_drops.gd — расходники, выпадающие из врагов и разбитых ящиков.
##
## Каждый враг и каждый предмет бросает кубик ОДИН раз за сохранение: после
## отдыха у Камня клятвы он возвращается, но даёт только золото. Бросок
## помечается в SaveManager.drop_rolled по постоянному id (enemy_id).
##
## Выпавшее лежит на земле обычной находкой (loot_item.gd) и записано в сейв
## (SaveManager.ground_loot): вышел, не подобрав, — при загрузке лежит там же.
##
## Смазка, которая герою не годится, заменяется равноценной (Items.for_hero).
## В коопе каждый бросает за себя и видит только своё.

const Items := preload("res://Inventory/items/items.gd")

## Файл сцены врага -> [[предмет, шанс], ...]; выпадает не больше одного
const ENEMIES := {
	"footsoldier": [["black_bread", 0.10], ["boar_fat", 0.06]],
	"spearman": [["black_bread", 0.08]],
	"shooter": [["pine_brew", 0.12]],
	"assassin": [["pine_brew", 0.10]],
	"caster": [["angelica_root", 0.20]],
	"arcane": [["black_communion", 0.50], ["angelica_root", 0.40]],
	"commander": [["bear_bile", 0.50]],
	"default_skeleton": [["bone_grit", 0.05]],
	"skeleton_shield_bag": [["bone_grit", 0.20]],
	"axe_skeleton_2": [["bone_grit", 0.50]],
	"skeleton_dexterous": [["memorial_bread", 0.25]],
}
## Вид разбитого предмета -> то же (prop_kind)
const PROPS := {
	"port_crate": [["fishing_sinker", 0.20], ["dried_cod", 0.15]],
	"barrel": [["black_bread", 0.02], ["dried_cod", 0.02]],
	"crate": [["pine_resin", 0.03]],
}


static func on_enemy_dead(e: Node2D) -> void:
	_drop(enemy_id(e), ENEMIES.get(e.scene_file_path.get_file().get_basename(), []), e)


static func on_prop_broken(p: Node2D) -> void:
	_drop(prop_id(p), PROPS.get(prop_kind(p), []), p)


## Постоянный id врага: поставленный в сцене — по пути узла; охрана находки и
## пачки спавнера получают свой от создателя (meta "drop_id"), и копии после
## отдыха носят тот же (bonfire_world.gd). "" — id нет, выпадать нечему
static func enemy_id(e: Node) -> String:
	if e.has_meta("drop_id"):
		return e.get_meta("drop_id")
	if e.owner == null:
		return ""
	return "%s#%s" % [e.owner.scene_file_path, e.owner.get_path_to(e)]


## Разбиваемое собирается кодом при старте уровня, имена узлов могут
## сдвинуться — различаем по месту
static func prop_id(p: Node2D) -> String:
	var level := p.get_tree().current_scene
	if level == null:
		return ""
	var at := p.global_position.round()
	return "%s#break@%d,%d" % [level.scene_file_path, int(at.x), int(at.y)]


static func prop_kind(p: Node) -> String:
	var k := (str(p.get_meta("hd_prop")).get_slice("@", 0) if p.has_meta("hd_prop") else String(p.name)).to_lower()
	if k.begins_with("port_crates"):
		return "port_crate"
	if k.begins_with("barrel"):
		return "barrel"
	if k.begins_with("crate"):
		return "crate"
	return ""


static func roll(table: Array) -> String:
	var r := randf()
	for row in table:
		r -= float(row[1])
		if r < 0.0:
			return row[0]
	return ""


static func _drop(id: String, table: Array, from: Node2D) -> void:
	if id == "" or table.is_empty() or SaveManager.is_drop_rolled(id):
		return
	SaveManager.mark_drop_rolled(id)
	var item := roll(table)
	if item != "":
		drop_item(from.get_tree(), item, 1, from.global_position)


## Положить предмет на землю: видно сразу и помнится в сейве
static func drop_item(tree: SceneTree, item: String, count: int, at: Vector2) -> Node2D:
	var hero := _hero(tree)
	var level := tree.current_scene
	if hero == null or level == null or hero.get("inventory_ui") == null:
		return null
	item = Items.for_hero(item, Items.hero_id(hero))
	var rec := SaveManager.add_ground_loot(level.scene_file_path, item, count, at, hero)
	return _place(level, rec)


## Уровень загружен — вернуть на землю то, что здесь не подобрали
static func restore(level: Node) -> void:
	for rec in SaveManager.ground_loot:
		if rec.get("level", "") == level.scene_file_path and Items.DATA.has(rec.get("item", "")):
			_place(level, rec)


static func _place(level: Node, rec: Dictionary) -> Node2D:
	var n: Node2D = (load("res://Levels/loot/loot_item.tscn") as PackedScene).instantiate()
	n.reward = n.Reward.ITEM
	n.item_id = rec["item"]
	n.item_count = rec["count"]
	n.ground_id = rec["id"]
	n.position = rec["pos"]
	var parent: Node = level.get_node_or_null("Objects")
	(parent if parent else level).add_child.call_deferred(n)
	return n


static func _hero(tree: SceneTree) -> Node:
	return Net.local_character if Net.is_online() else tree.get_first_node_in_group("player")
