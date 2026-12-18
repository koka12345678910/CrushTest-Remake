# res://systems/ability/ability_system.gd
class_name AbilitySystem
extends Node

signal slot_changed(index: int, ability: Ability)
signal ability_used(ability: Ability)
signal cooldown_updated(index: int, progress: float)
# Отдельный сигнал именно для МАССОВОГО сброса (Руна Жертвы и подобное) — в
# отличие от cooldown_updated, который стреляет каждый кадр на каждую
# способность, этот бьёт один раз на само событие. UI подписывается на него,
# чтобы дать заметную отдачу ("кулдауны сброшены!"), не путаясь в потоке
# обычных обновлений прогресс-бара
signal cooldowns_reset
# Предмет кончился прямо в руках — заряды на нуле, слот освобождается. UI ловит
# это, чтобы показать игроку, почему способность вдруг пропала из быстрого слота
signal ability_depleted(ability: Ability)
# Попытка положить в быстрый доступ четвёртый предмет
signal slots_full
# Предмет применить нельзя (полная шкала, не тот герой, прервали еду) — он
# остаётся, перезарядка не идёт; reason — короткая причина для HUD
signal use_refused(ability: Ability, reason: String)

# Быстрый доступ ограничен тремя предметами: колесо переключения слотов должно
# оставаться быстрым, а не превращаться в прокрутку всей сумки
const MAX_SLOTS := 3

var abilities: Array[Ability] = []
var current_index: int = 0

# Остаток перезарядки предметов, убранных из слотов: имя -> секунды. Без этого
# снять предмет и надеть снова значило обнулить его перезарядку
var _shelved_cooldowns := {}

# Способности — Resource (RefCounted), не Node. Держим здесь ссылку, пока их
# (возможно асинхронный) _execute() не доиграет — см. use_current()
var _pending_execution: Array[Ability] = []

# Сумка, из которой списываются заряды. Проставляется снаружи (player.gd) —
# система способностей сама её не ищет, чтобы оставаться пригодной для любого
# владельца (игрок, будущие NPC), у кого своя сумка
var inventory: InventorySystem = null


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	for i in abilities.size():
		abilities[i].tick(delta)
		emit_signal("cooldown_updated", i, abilities[i].get_cooldown_progress())
	for key in _shelved_cooldowns.keys():
		_shelved_cooldowns[key] -= delta
		if _shelved_cooldowns[key] <= 0.0:
			_shelved_cooldowns.erase(key)


func add_ability(ability: Ability) -> bool:
	if abilities.size() >= MAX_SLOTS:
		emit_signal("slots_full")
		return false
	# Duplicate so each player has its own cooldown state
	var a := ability.duplicate() as Ability
	a._cooldown_timer = _shelved_cooldowns.get(a.ability_name, 0.0)
	_shelved_cooldowns.erase(a.ability_name)
	abilities.append(a)
	emit_signal("slot_changed", abilities.size() - 1, a)
	return true


func has_ability(ability_name: String) -> bool:
	return find_slot(ability_name) != -1


func find_slot(ability_name: String) -> int:
	for i in abilities.size():
		if abilities[i].ability_name == ability_name:
			return i
	return -1


func is_full() -> bool:
	return abilities.size() >= MAX_SLOTS


## Сколько применений осталось у способности в слоте. Без сумки — считаем
## предмет "не отслеживаемым" и возвращаем 0
func get_charges(ability: Ability) -> int:
	if ability == null or inventory == null:
		return 0
	return inventory.get_count(ability.ability_name)


func remove_ability(index: int) -> void:
	if index < 0 or index >= abilities.size():
		return
	var gone := abilities[index]
	if gone._cooldown_timer > 0.0:
		_shelved_cooldowns[gone.ability_name] = gone._cooldown_timer
	abilities.remove_at(index)
	current_index = clamp(current_index, 0, max(abilities.size() - 1, 0))
	emit_signal("slot_changed", current_index, get_current_ability())


func next_slot() -> void:
	if abilities.is_empty():
		return
	current_index = (current_index + 1) % abilities.size()
	emit_signal("slot_changed", current_index, get_current_ability())


func prev_slot() -> void:
	if abilities.is_empty():
		return
	current_index = (current_index - 1 + abilities.size()) % abilities.size()
	emit_signal("slot_changed", current_index, get_current_ability())


func use_current(player: Node) -> void:
	var ability := get_current_ability()
	if ability == null:
		return
	# Проверяем заряды ДО ability.use(): иначе применение уже запустило бы
	# эффект и повесило кулдаун, а списывать было бы нечего
	if inventory != null and not inventory.has_charges(ability.ability_name):
		_drop_depleted(current_index, ability)
		return
	use_ability(ability, player)


## Применить предмет из сумки, минуя быстрый слот (кнопка в инвентаре). Если
## он лежит и в слоте — берём тот экземпляр: перезарядка у них одна
func use_from_bag(item: Ability, player: Node) -> void:
	var why := refuse_from_bag(item, player)
	if why != "":
		use_refused.emit(item, why)
		return
	use_ability(_bag_instance(item), player)


func _bag_instance(item: Ability) -> Ability:
	var slot := find_slot(item.ability_name)
	if slot != -1:
		return abilities[slot]
	var a := item.duplicate() as Ability
	a._cooldown_timer = _shelved_cooldowns.get(a.ability_name, 0.0)
	return a


## То же, что refuse_reason, для предмета из сумки: прежние зелья там тоже не
## выпить в стане, посреди удара или после смерти
func refuse_from_bag(item: Ability, player: Node) -> String:
	if inventory != null and not inventory.has_charges(item.ability_name):
		return "Предмет закончился"
	var fx = player.get("effects")
	if fx != null and fx.is_busy():
		return "Сейчас не до этого"
	return refuse_reason(_bag_instance(item), player)


## Сколько секунд предмет ещё перезаряжается — в слоте он или в сумке
func cooldown_left(item_name: String) -> float:
	var slot := find_slot(item_name)
	return maxf(abilities[slot]._cooldown_timer if slot != -1 else float(_shelved_cooldowns.get(item_name, 0.0)), 0.0)


func set_cooldown(item_name: String, seconds: float) -> void:
	var slot := find_slot(item_name)
	if slot != -1:
		abilities[slot]._cooldown_timer = seconds
	else:
		_shelved_cooldowns[item_name] = seconds


## Почему предмет сейчас не применить ("" — можно). У расходников каталога
## свои условия (Inventory/items/consumable_item.gd), у прежних предметов —
## только перезарядка
func refuse_reason(ability: Ability, player: Node) -> String:
	if not ability.is_ready():
		return "Ещё не готово"
	var fx = player.get("effects")
	if fx != null and fx.is_channeling():
		return "Сейчас не до этого"
	return ability.refuse_reason(player) if ability.has_method("refuse_reason") else ""


## Единственный путь применения — и для быстрого слота, и для инвентаря
func use_ability(ability: Ability, player: Node) -> void:
	var why := refuse_reason(ability, player)
	if why != "":
		use_refused.emit(ability, why)
		return
	var t: float = ability.use_time() if ability.has_method("use_time") else 0.0
	if t > 0.0:
		# Сначала доесть: прервали — ничего не потрачено
		player.effects.begin_channel(ability, t, _commit.bind(ability, player))
		return
	_commit(ability, player)


func _commit(ability: Ability, player: Node) -> void:
	if inventory != null and not inventory.has_charges(ability.ability_name):
		return
	if ability.use(player):
		emit_signal("ability_used", ability)
		# Способность — Resource, а не Node. Многие _execute() асинхронные
		# (например, ждут окончания звука питья) — если это последний заряд,
		# ниже она тут же уйдёт и из сумки, и из abilities[], и единственная
		# оставшаяся ссылка (эта локальная переменная) исчезнет сразу же, как
		# только use_current() вернёт управление. В этот момент Godot волен
		# освободить объект ПРЯМО ПОСРЕДИ его corutine — без единой ошибки в
		# консоли эффект просто обрывается на полуслове, ещё не успев дойти
		# до heal()/start_heal_over_time(). Именно это и превращало Мёд
		# Поэзии и Эликсир Вальгаллы в "не лечит" на последнем заряде — заряд
		# списывается честно, а сам эффект никогда не наступает
		_keep_alive_during_execution(ability)
		# Применили мимо слота — перезарядка остаётся за сумкой
		var slot := find_slot(ability.ability_name)
		if slot == -1:
			_shelved_cooldowns[ability.ability_name] = ability._cooldown_timer
		elif abilities[slot] != ability:
			abilities[slot]._cooldown_timer = ability._cooldown_timer
		if inventory != null:
			inventory.consume(ability.ability_name)
			if slot != -1 and not inventory.has_charges(ability.ability_name):
				_drop_depleted(slot, abilities[slot])
		if ability.has_method("is_rare") and ability.is_rare():
			SaveManager.capture_from(player)


# Держит Resource способности живым до тех пор, пока её _execute() не успеет
# гарантированно доиграть, даже если сама способность уже ушла и из сумки, и
# из быстрого слота (см. комментарий в use_current). 5 секунд — с большим
# запасом больше самого долгого _execute() в игре (звук питья ~1-2 сек)
func _keep_alive_during_execution(ability: Ability) -> void:
	_pending_execution.append(ability)
	await get_tree().create_timer(5.0, true, false, true).timeout
	_pending_execution.erase(ability)


# Предмет израсходован — освобождаем слот. Сначала сигнал, потом удаление:
# подписчику нужна сама способность, чтобы показать её иконку/имя в сообщении
func _drop_depleted(index: int, ability: Ability) -> void:
	emit_signal("ability_depleted", ability)
	remove_ability(index)


func get_current_ability() -> Ability:
	if abilities.is_empty() or current_index >= abilities.size():
		return null
	return abilities[current_index]


## Отдых у костра: перезарядки обнуляются молча, без вспышки Руны Жертвы
func clear_cooldowns() -> void:
	_shelved_cooldowns.clear()
	for ab in abilities:
		ab.reset_cooldown()


func reset_all_cooldowns(except: Ability = null) -> void:
	_shelved_cooldowns.clear()
	for i in abilities.size():
		if abilities[i] == except:
			continue
		abilities[i].reset_cooldown()
		emit_signal("cooldown_updated", i, abilities[i].get_cooldown_progress())
	emit_signal("cooldowns_reset")
