extends Node
## LevelMusicManager.gd
## Динамическая музыка уровня, как в Sekiro: пока ни один враг не видит
## игрока — играет спокойный трек, как только враг замечает игрока
## (see_player = true) — плавный кроссфейд на боевой трек, и обратно,
## когда все враги теряют игрока из виду.

@export var calm_music: AudioStream
@export var combat_music: AudioStream
@export var crossfade_time := 1.5
@export var check_interval := 0.3

# Дождь — постоянная атмосфера уровня: обычная громкость в спокойствии,
# приглушается (не выключается), когда враг заметил игрока и звучит музыка.
# Сам поток дождя, зацикливание (в импорте) и autoplay заданы прямо в сцене
# на узле RainPlayer — как в главном меню, где такой же дождь стабильно играет.
# Здесь мы им НЕ управляем через play(), только держим громкость.
## Тише, чем было (-15 / -12): шум дождя утомлял в долгой игре
@export var rain_volume_calm := -20.0
@export var rain_volume_combat := -17.0
# Пока открыт магазин — дождь приглушается почти полностью (как звук за дверью
# в Sekiro), но не обрывается мгновенно, а плавно уходит за то же время,
# что идёт анимация открытия/закрытия окна магазина
@export var rain_volume_shop := -60.0

# Вороны — очень редкий звук (раз в несколько минут, днём, не в бою и не в
# доме): на прежних 12–30 с карканье надоедало. Поэтому
# играем его через случайные паузы (тот же приём, что и для грома в
# directional_light_2d.gd)
@export var crows_interval_min := 150.0
@export var crows_interval_max := 330.0
@export var crows_pitch_variation := 0.08
# "Расстояние" до каркающей вороны — рандомим каждый крик в сторону дальнего
# плана (0 = близко, 1 = у горизонта), чтобы звук читался как "где-то вдалеке",
# а не как ворона сидит у игрока на плече
@export var crows_distance_min := 0.5
@export var crows_distance_max := 1.0
@export var crows_volume_near := -22.0
@export var crows_volume_far := -32.0
# Дальний звук теряет верха — имитируем это фильтром: чем дальше, тем ниже срез
@export var crows_filter_freq_near := 9000.0
@export var crows_filter_freq_far := 1000.0
# Небольшой эхо-хвост (не пещерный гул, а лёгкая естественная реверберация
# открытого пространства) — своя аудио-шина, чтобы не трогать эффектами
# остальные звуки уровня
const CROWS_BUS := "CrowsEcho"

# --- Даккинг музыки под сильные удары ---
# Приём из файтингов: на мощном попадании музыка на доли секунды проседает,
# освобождая место удару, и тут же возвращается. Ухо не успевает распознать
# это как "музыку сделали тише" — оно считывает удар как более весомый.
# Давим ШИНУ, а не volume_db плееров: их громкость уже занята кроссфейдом
# спокойного/боевого трека, и второй твин на то же свойство дрался бы с ним
const MUSIC_BUS := "Music"
@export var duck_depth_db := -7.0   # насколько проседает на максимально сильном ударе
@export var duck_attack := 0.05     # уход вниз почти мгновенный
@export var duck_release := 0.4     # возврат плавный, чтобы не "выпрыгивало"
var _duck_tween: Tween

@onready var calm_player: AudioStreamPlayer = $CalmPlayer
@onready var combat_player: AudioStreamPlayer = $CombatPlayer
@onready var rain_player: AudioStreamPlayer = $RainPlayer
@onready var crows_player: AudioStreamPlayer = $CrowsPlayer

var _in_combat := false
var _in_shop := false
var _in_house := false
var _house_rain_db := 0.0
var _check_timer := 0.0
var _fade_tween: Tween
var _rain_tween: Tween
# Громкость дождя по состоянию (бой/магазин/дом) — её ведёт tween; к ней в
# _process прибавляется погода (Weather.rain_db()): нет дождя — нет и звука,
# дождь нарастает — звук нарастает вместе с ним
var _rain_base_db := 0.0
var _crows_timer := 0.0
var _next_crows_time := 0.0

const SILENT_DB := -80.0

func _ready() -> void:
	add_to_group("level_music")
	_force_loop(calm_music)
	_force_loop(combat_music)

	calm_player.stream = calm_music
	combat_player.stream = combat_music

	# Оба трека всегда играют синхронно — переключаем только громкость,
	# так музыка не дёргается и не сбивается с такта при смене состояния
	calm_player.volume_db = 0.0
	combat_player.volume_db = SILENT_DB
	# Дождь стартует сам (autoplay в сцене); задаём его спокойную громкость.
	# Зацикливаем НЕ через loop_mode потока (менять его на живом autoplay-
	# воспроизведении рвёт звук — с невалидным loop_end получается петля нулевой
	# длины и тишина), а перезапуском: когда одноразовый поток доигрывает,
	# сигнал finished запускает его заново.
	_rain_base_db = rain_volume_calm
	rain_player.volume_db = _rain_base_db + Weather.rain_db()
	if not rain_player.finished.is_connected(_replay_rain):
		rain_player.finished.connect(_replay_rain)

	_setup_crows_bus()
	_next_crows_time = randf_range(crows_interval_min, crows_interval_max)
	_setup_ambience()
	_setup_world_music()
	# Шины живут дольше сцены: если прошлый забег оборвался посреди просадки,
	# музыка так и осталась бы приглушённой после рестарта уровня.
	# Возвращаем именно на уровень из настроек, а не на 0 дБ
	_set_music_bus_db(_music_base_db())

	# Стартуем музыку на следующий кадр, а не в тот же, когда узел только вошёл
	# в дерево — иначе AudioStreamPlayer иногда сразу "финиширует"
	await get_tree().process_frame
	if calm_music:
		calm_player.play()
	if combat_music:
		combat_player.play()


# Отдельная шина с лёгкой реверберацией — создаём один раз (шины AudioServer
# переживают перезагрузку сцены, но не перезапуск игры), чтобы вороны звучали
# с естественным эхо открытого пространства, а не сухо поверх остальной атмосферы
func _setup_crows_bus() -> void:
	if AudioServer.get_bus_index(CROWS_BUS) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, CROWS_BUS)
		AudioServer.set_bus_send(idx, "Master")
		# Эффект 0: реверберация открытого пространства — чуть больше комнаты
		# и хвоста, чем раньше, чтобы крик "уходил вдаль", но wet всё ещё в
		# пределах умеренного, не гулкого эффекта
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.75
		reverb.damping = 0.7
		reverb.spread = 1.0
		reverb.wet = 0.3
		reverb.dry = 1.0
		AudioServer.add_bus_effect(idx, reverb)
		# Эффект 1: срез верхних частот — на дальних криках cutoff двигается
		# ниже в _play_crows(), имитируя, как расстояние глушит высокие частоты
		var lowpass := AudioEffectLowPassFilter.new()
		lowpass.cutoff_hz = crows_filter_freq_near
		AudioServer.add_bus_effect(idx, lowpass)
	crows_player.bus = CROWS_BUS


func _replay_rain() -> void:
	# Бесшовно-ish перезапуск дождя, когда поток доиграл до конца
	rain_player.play()


func _process(delta: float) -> void:
	rain_player.volume_db = maxf(_rain_base_db + Weather.rain_db(), SILENT_DB)
	_update_ambience(delta)
	_update_world_music(delta)
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = check_interval
		_update_combat_state()

	_crows_timer += delta
	if _crows_timer >= _next_crows_time:
		_crows_timer = 0.0
		_next_crows_time = randf_range(crows_interval_min, crows_interval_max)
		if not _in_combat and not _in_house and (not Weather.is_active() or Weather.night < 0.5):
			_play_crows()


# Вызывается игроком при сильном попадании. power — тот же множитель веса
# удара, что управляет тряской камеры, хитстопом и громкостью звука, поэтому
# просадка музыки соразмерна остальной отдаче: вихрь давит заметно, удар на
# бегу — чуть-чуть
func duck_music(power := 1.0, max_power := 2.2) -> void:
	var idx := AudioServer.get_bus_index(MUSIC_BUS)
	if idx == -1:
		return
	var t: float = clamp((power - 1.0) / max(max_power - 1.0, 0.001), 0.0, 1.0)
	# Проседаем ОТНОСИТЕЛЬНО громкости, выставленной игроком в настройках.
	# Раньше здесь стоял жёсткий 0.0 как "нормальный" уровень, и первый же
	# сильный удар возвращал музыку на полную громкость, затирая настройку
	var base: float = _music_base_db()
	var depth: float = base + lerpf(0.0, duck_depth_db, t)

	# Новый удар перебивает предыдущую просадку, а не складывается с ней —
	# иначе в быстром комбо музыка уезжала бы в тишину и не успевала вернуться
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_music_bus_db, AudioServer.get_bus_volume_db(idx), depth, duck_attack)
	_duck_tween.tween_method(_set_music_bus_db, depth, base, duck_release)


# Уровень музыки, к которому возвращается даккинг. Берём из настроек, а не
# запоминаем текущее значение шины: если прошлый забег оборвался посреди
# просадки, мы бы запомнили приглушённый уровень как нормальный
func _music_base_db() -> float:
	# Автозагрузка живёт как узел в /root — на случай запуска сцены в отрыве
	# от проекта падать не хотим, поэтому проверяем наличие
	var gs := get_node_or_null("/root/GameSettings")
	if gs:
		return gs.get_music_base_db()
	return 0.0


func _set_music_bus_db(value: float) -> void:
	var idx := AudioServer.get_bus_index(MUSIC_BUS)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, value)


func _play_crows() -> void:
	var distance := randf_range(crows_distance_min, crows_distance_max)
	crows_player.volume_db = lerpf(crows_volume_near, crows_volume_far, distance)
	crows_player.pitch_scale = randf_range(1.0 - crows_pitch_variation, 1.0 + crows_pitch_variation)

	var bus_idx := AudioServer.get_bus_index(CROWS_BUS)
	if bus_idx != -1:
		var lowpass := AudioServer.get_bus_effect(bus_idx, 1) as AudioEffectLowPassFilter
		if lowpass:
			lowpass.cutoff_hz = lerpf(crows_filter_freq_near, crows_filter_freq_far, distance)

	crows_player.play()


func _update_combat_state() -> void:
	var engaged := false
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.is_dead and e.see_player:
			engaged = true
			break

	if engaged == _in_combat:
		return
	_in_combat = engaged

	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween().set_parallel(true)
	if _in_combat:
		_fade_tween.tween_property(calm_player, "volume_db", SILENT_DB, crossfade_time)
		_fade_tween.tween_property(combat_player, "volume_db", 0.0, crossfade_time)
	else:
		_fade_tween.tween_property(calm_player, "volume_db", 0.0, crossfade_time)
		_fade_tween.tween_property(combat_player, "volume_db", SILENT_DB, crossfade_time)
	_apply_rain_volume(crossfade_time)


# Вызывается магазином (и любым другим UI) при открытии/закрытии — duration
# передаётся снаружи, чтобы приглушение шло РОВНО столько же, сколько длится
# анимация открытия/закрытия этого конкретного окна, а не по своей отдельной
# константе, которая могла бы разъехаться с реальной анимацией
func set_shop_open(is_open: bool, duration: float) -> void:
	_in_shop = is_open
	_apply_rain_volume(duration)


# Вызывается домом (Levels/house_interior.gd), когда игрок заходит внутрь или
# выходит: под крышей дождь слышен глухо, но не пропадает. Громкость задаёт
# сам дом — у разных построек могут быть разные стены
func set_indoors(is_inside: bool, duration: float, volume_db: float) -> void:
	_in_house = is_inside
	_house_rain_db = volume_db
	_apply_rain_volume(duration)


# Единая точка, откуда управляется громкость дождя — и по боевому состоянию,
# и по магазину. Раньше это делал ещё один tween внутри _update_combat_state,
# и он бы конфликтовал с этим, борясь за одно и то же свойство rain_player
func _apply_rain_volume(duration: float) -> void:
	var target := rain_volume_combat if _in_combat else rain_volume_calm
	if _in_house:
		target = minf(target, _house_rain_db)
	if _in_shop:
		target = rain_volume_shop
	if _rain_tween:
		_rain_tween.kill()
	_rain_tween = create_tween()
	_rain_tween.tween_property(self, "_rain_base_db", target, duration)


func _force_loop(stream: AudioStream) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD


# ===================== ЭМБИЕНТ МИРА =====================
# Зацикленные слои, все играют постоянно, громкость плавно идёт за погодой и
# временем суток (Levels/weather.gd): ветер — всегда, по силе ветра; лес —
# днём; глухой гул — в доме. В доме уличные слои почти гаснут, в магазине
# приглушено всё. Нет файла — слоя просто нет.
# Сверчков (ambience/crickets_loop.wav) больше нет: непрерывный высокий звон
# всю ночь слышался как писк в ушах и давил на голову. Вернуть — включить
# ambience_crickets_enabled
# Громкости убавлены (было: ветер -13, лес -10, дом -2) — фон шумел

const SoundBank := preload("res://Levels/sound_bank.gd")
## Громкость слоя на полную (дБ)
@export var ambience_wind_db := -19.0
@export var ambience_crickets_enabled := false
@export var ambience_crickets_db := -18.0
@export var ambience_forest_db := -16.0
@export var ambience_indoor_db := -11.0
## Шелест травы и листвы — по силе ветра
@export var ambience_grass_db := -17.0
@export var ambience_leaves_db := -25.0
## Как быстро слой меняет громкость (доля полной громкости в секунду)
@export var ambience_fade_speed := 0.25

## имя -> {player, level (текущая доля 0..1), db}
var _ambience := {}


func _setup_ambience() -> void:
	_add_ambience("wind", "ambience/wind_loop.wav", ambience_wind_db)
	if ambience_crickets_enabled:
		_add_ambience("crickets", "ambience/crickets_loop.wav", ambience_crickets_db)
	_add_ambience("forest", "ambience/forest_day_loop.wav", ambience_forest_db)
	_add_ambience("grass", "ambience/grass_loop.wav", ambience_grass_db)
	_add_ambience("leaves", "ambience/leaves_loop.wav", ambience_leaves_db)
	_add_ambience("indoor", "ambience/indoor_loop.ogg", ambience_indoor_db)
	await get_tree().process_frame
	for k in _ambience:
		var p: AudioStreamPlayer = _ambience[k]["player"]
		# С разного места, чтобы слои не совпадали швами
		p.play(randf() * p.stream.get_length() * 0.8)


func _add_ambience(id: String, rel: String, db: float) -> void:
	var st := SoundBank.loop_stream(rel)
	if st == null:
		return
	var p := AudioStreamPlayer.new()
	p.name = "Ambience_" + id
	p.stream = st
	p.volume_db = SILENT_DB
	add_child(p)
	_ambience[id] = {"player": p, "level": 0.0, "db": db}


func _ambience_target(id: String) -> float:
	var outside := 0.0 if _in_house else 1.0
	var active: bool = Weather.is_active()
	var night: float = Weather.night if active else 1.0
	var rain: float = Weather.rain if active else 0.0
	var k := 0.0
	match id:
		"wind":
			var w: float = clampf(Weather.wind / 2.2, 0.0, 1.0) if active else 0.5
			k = lerpf(0.2, 1.0, w) * maxf(outside, 0.18)
		"grass", "leaves":
			var gust: float = clampf(Weather.wind / 2.2, 0.0, 1.0) if active else 0.5
			k = lerpf(0.3, 1.0, gust) * outside * (1.0 - rain * 0.5)
		"crickets":
			k = night * (1.0 - rain) * outside
		"forest":
			k = (1.0 - night) * (1.0 - rain * 0.7) * outside
		"indoor":
			k = 1.0 - outside
	if _in_shop:
		k *= 0.1
	elif _in_combat:
		k *= 0.75
	return k


func _update_ambience(delta: float) -> void:
	for id in _ambience:
		var a: Dictionary = _ambience[id]
		a["level"] = move_toward(a["level"], _ambience_target(id), ambience_fade_speed * delta)
		var p: AudioStreamPlayer = a["player"]
		p.volume_db = maxf(a["db"] + linear_to_db(maxf(a["level"], 0.0001)), SILENT_DB)


# ===================== МУЗЫКА МИРА =====================
# Тихая музыка «про мир»: трек, долгая пауза, следующий — так она не
# надоедает и не тянет на себя внимание (как в souls-like и открытых мирах).
# Под ней еле слышная подложка: днём одна, ночью другая. В бою музыка уходит,
# остаются лязг и дыхание. Работает, только если у уровня не задан свой
# calm_music. Треки и авторы — Sound/CREDITS_sound_pass.txt.

# Треки и поправка громкости каждого, дБ (записаны с разной громкостью)
const WORLD_TRACKS := {"res://Soundtrack/world/exploration.mp3": 3.0, "res://Soundtrack/world/lament.mp3": -2.0}
const BED_DAY := "res://Soundtrack/world/bed_day.ogg"
const BED_NIGHT := "res://Soundtrack/world/bed_night.ogg"

@export var world_music_db := -15.0
@export var world_bed_db := -22.0
## Пауза между треками, с
@export var world_music_gap_min := 45.0
@export var world_music_gap_max := 100.0
@export var world_music_first := 6.0

var _tracks: Array[AudioStream] = []
var _track_db: Array[float] = []
var _cur_db := 0.0
var _world_player: AudioStreamPlayer
var _bed_day: AudioStreamPlayer
var _bed_night: AudioStreamPlayer
var _world_wait := 0.0
var _world_level := 0.0
var _bed_level := 0.0
var _track_i := 0


func _setup_world_music() -> void:
	if calm_music != null:
		return
	for path in WORLD_TRACKS:
		if ResourceLoader.exists(path):
			_tracks.append(load(path))
			_track_db.append(WORLD_TRACKS[path])
	_world_wait = world_music_first
	_track_i = randi() % maxi(_tracks.size(), 1)
	_world_player = _music_player("WorldMusic", null)
	_bed_day = _music_player("BedDay", _looped(BED_DAY))
	_bed_night = _music_player("BedNight", _looped(BED_NIGHT))


func _looped(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var st: AudioStream = load(path).duplicate()
	_force_loop(st)
	return st


func _music_player(id: String, st: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = id
	p.stream = st
	p.volume_db = SILENT_DB
	if AudioServer.get_bus_index(MUSIC_BUS) != -1:
		p.bus = MUSIC_BUS
	add_child(p)
	return p


func _update_world_music(delta: float) -> void:
	if _world_player == null:
		return
	# музыка: уходит за 2 с, возвращается за 6
	var want := 0.0 if _in_combat else (0.5 if _in_shop else 1.0)
	_world_level = move_toward(_world_level, want, delta / (2.0 if want < _world_level else 6.0))
	_bed_level = move_toward(_bed_level, 0.35 if _in_combat else 1.0, delta / 4.0)
	if not _tracks.is_empty() and not _world_player.playing and not _in_combat:
		_world_wait -= delta
		if _world_wait <= 0.0:
			_world_player.stream = _tracks[_track_i % _tracks.size()]
			_cur_db = _track_db[_track_i % _tracks.size()]
			_track_i += 1
			_world_wait = randf_range(world_music_gap_min, world_music_gap_max)
			_world_level = 0.0
			_world_player.play()
	_world_player.volume_db = maxf(world_music_db + _cur_db + linear_to_db(maxf(_world_level, 0.0001)), SILENT_DB)
	var night: float = Weather.night if Weather.is_active() else 1.0
	_set_bed(_bed_day, _bed_level * (1.0 - night))
	_set_bed(_bed_night, _bed_level * night)


func _set_bed(p: AudioStreamPlayer, level: float) -> void:
	if p.stream == null:
		return
	if level <= 0.01:
		if p.playing:
			p.stop()
		return
	p.volume_db = world_bed_db + linear_to_db(level)
	if not p.playing:
		p.play()
