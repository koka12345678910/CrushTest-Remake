extends RefCounted
## ui_sounds.gd — звуки интерфейса всей игры в одном месте: главное меню,
## инвентарь, магазин, древо навыков, костры.
##
## Звуки в духе souls-like: глухой низкий удар, холодный металлический отзвук
## и каменный зал. Синтезированы (tools/audio/make_ui.gd), чужих записей нет.
## Общая громкость — шина "UI": она тише эффектов на BUS_DB и отправляет звук
## в шину эффектов — ползунок «Эффекты» действует и на неё. Шину создаёт
## GameSettings при запуске (ensure_bus).

## Наведение/перемещение по пунктам — тихий сухой тик
const MOVE := preload("res://Sound/UI_button/souls/move.wav")
## Выбор/подтверждение — тяжёлый удар и долгий холодный звон
const SELECT := preload("res://Sound/UI_button/souls/select.wav")
## Назад — ниже и глуше выбора
const BACK := preload("res://Sound/UI_button/souls/back.wav")
## Переключатель, ползунок — металл о камень
const TOGGLE := preload("res://Sound/UI_button/souls/toggle.wav")
## Отказ (не хватает денег, Одра, места) — два глухих диссонирующих удара
const ERROR := preload("res://Sound/UI_button/souls/error.wav")
## Открыть окно — вздох и низкий гонг
const OPEN := preload("res://Sound/UI_button/souls/open.wav")
## Закрыть окно — глухое эхо
const CLOSE := preload("res://Sound/UI_button/souls/close.wav")
## Подобран предмет — мерцающий восходящий звон
const PICKUP := preload("res://Sound/UI_button/souls/pickup.wav")

const BUS := &"UI"
## Отправка — в шину эффектов (GameSettings.BUS_SFX)
const SEND := &"Combat"
## Насколько интерфейс тише полной громкости файла
const BUS_DB := -11.0


static func ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, BUS)
	AudioServer.set_bus_volume_db(idx, BUS_DB)
	AudioServer.set_bus_send(idx, SEND if AudioServer.get_bus_index(SEND) >= 0 else &"Master")


## Шина для плеера интерфейса (Master, если UI ещё не создана)
static func bus() -> StringName:
	return BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
