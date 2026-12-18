extends Ability
## consumable_item.gd — любой расходник каталога (Inventory/items/items.gd).
## Один класс на все предметы: что и сколько он делает — в записи data.
##
## Применяется одним путём — AbilitySystem.use_ability (и из быстрого слота, и
## из инвентаря): там заряды, перезарядка и время еды. Здесь — можно ли
## применить сейчас (refuse_reason) и сам эффект (_execute).

const DRINK := preload("res://Sound/abilities_sound/drink_potion_sound.mp3")
const POUCH := preload("res://Sound/UI_button/medieval/pickup_pouch.wav")
const CLOTH := preload("res://Sound/UI_button/medieval/back_cloth.wav")

## Запись каталога. @export — чтобы переживала duplicate() быстрого слота
@export var data := {}


func setup(id: String, d: Dictionary, tex: Texture2D) -> void:
	item_id = id
	data = d
	ability_name = d["name"]
	description = d["desc"]
	item_type = {"food": "Еда", "drink": "Напиток", "herb": "Трава", "weapon_coating": "Смазка оружия",
		"throwable": "Метательное", "utility": "Припас"}[d["kind"]]
	max_count = d["max"]
	cooldown_duration = d["cooldown"]
	icon = tex


func use_time() -> float:
	return data.get("use_time", 0.0)


## Редкое пишется в сейв сразу после применения: иначе, закрыв игру до
## автосохранения, можно было бы вернуть выпитое
func is_rare() -> bool:
	return data.get("rarity") == "rare"


## Почему сейчас нельзя ("" — можно). Полная шкала, чужой герой, стан, удар…
func refuse_reason(player: Node) -> String:
	var fx = player.get("effects")
	if fx == null:
		return "Сейчас не до этого"
	var hero: String = fx.hero_id()
	var heroes: Array = data["heroes"]
	if not heroes.is_empty() and not hero in heroes:
		return "Этому герою ни к чему"
	if fx.is_busy():
		return "Сейчас не до этого"
	if data.has("heal") and fx.health_frac() >= 1.0:
		return "Здоровье полно"
	if data.has("stamina") and fx.stamina_frac() >= 1.0:
		return "Выносливость полна"
	if data.has("resource") and fx.resource_frac() >= 1.0:
		# Причастие Сигрид полезно и с полной выносливостью — ради восстановления
		if not (data.has("odr") and hero == "archer"):
			return {"knight": "Одр полон", "archer": "Выносливость полна", "mage": "Сейд полон",
					"druid": "Рост полон"}.get(hero, "Силы полны")
	return ""


func _execute(player: Node) -> void:
	var fx = player.effects
	var hero: String = fx.hero_id()
	match data["kind"]:
		"drink":
			fx.play(DRINK, 0.0)
		"throwable":
			pass
		"weapon_coating", "utility":
			fx.play(CLOTH, -4.0)
		_:
			fx.play(POUCH, -6.0)
	if data.has("heal"):
		player.heal(data["heal"])
		player.flash_tint(Color(1.35, 1.2, 0.8))
	if data.has("stamina"):
		fx.add_stamina(data["stamina"])
		player.flash_tint(Color(0.85, 1.3, 0.9))
	if data.has("odr") and hero == "knight":
		fx.add_odr(data["odr"])
		player.flash_tint(Color(1.2, 0.75, 0.7))
	if data.get("resource", {}).has(hero):
		fx.add_resource(data["resource"][hero])
		player.flash_tint(Color(0.9, 1.2, 1.35))
	for spec: Dictionary in data.get("effects", []):
		if spec.has("heroes") and not hero in spec["heroes"]:
			continue
		fx.add(spec.get("id", item_id), spec, icon, ability_name)
	if data.has("throw"):
		(load("res://Levels/items/thrown_item.gd") as GDScript).throw_from(player, item_id, data["throw"])
