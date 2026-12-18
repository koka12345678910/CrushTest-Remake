extends Node2D
## bonfire.gd — точка отдыха: костёр или КАМЕНЬ КЛЯТВЫ (если задана маска
## свечения рун art_glow — см. группу «Камень клятвы»: руны загораются
## голубым, огня нет, свои тексты — text()). Ниже — про костёр, у камня
## всё то же самое, только «Принести клятву» вместо «Зажечь костёр».
##
## Незажжённый: каменное кольцо с золой и воткнутый в неё меч, едва тлеет.
## Подойти и нажать E (действие "interact"):
##   - первый раз — «Зажечь костёр»: вспышка, надпись «КОСТЁР ЗАЖЖЁН»,
##     костёр запоминается в сейве и становится точкой появления;
##   - дальше — «Отдохнуть у костра»: здоровье, выносливость, Одр/Сейд и
##     концентрация полные, все враги уровня возрождаются на исходных местах
##     (bonfire_world.gd), костёр становится точкой появления, игра
##     сохраняется, открывается панель костра (bonfire_ui.gd): перемещение
##     между зажжёнными кострами, сумка, «Покинуть костёр».
## Как в DS3, отдыхать нельзя, пока рядом враг тебя видит.
##
## Костры находят друг друга по группе "bonfire"; id в сейве — сцена уровня +
## путь узла (как у лута, loot_item.gd::loot_id): переименуешь узел — для
## сейва это новый костёр.

const BonfireWorld := preload("res://Levels/bonfire/bonfire_world.gd")
const BonfireUI := preload("res://Levels/bonfire/bonfire_ui.gd")
const LootUI := preload("res://Levels/loot/loot_ui.gd")
const CampfireScene := preload("res://Levels/props/campfire.tscn")
const GP_SHEET := preload("res://TileMap/ground/ground_&_props.png")
## Каменное кольцо с поленьями из листа ground_&_props (то же, что у
## костров лагеря в генераторе, graveyard_generator.gd GP_SPR "campfire_ring")
const RING_RECT := Rect2(471, 767, 68, 65)
const KINDLE_SOUND := preload("res://Sound/pulse.mp3")
const REST_SOUND := preload("res://Sound/ambient_sound/recover_breath.mp3")

## Имя в панели и в списке перемещения
@export var bonfire_name := "Костёр"
## Где встаёт герой, отдыхая и появляясь у костра (от центра костра)
@export var rest_offset := Vector2(30, 16)
## С какого расстояния (от ног героя) можно взаимодействовать
@export var interact_radius := 46.0
## Враг, который видит героя ближе этого, не даёт отдохнуть
@export var enemy_block_radius := 420.0
@export var ring_scale := 0.6
## Слой кольца камней. -17 — сразу над землёй кладбища (её слои на -19..-18).
## У карт, где земля лежит на z 0 (reference_map), кольцо с -17 ушло бы под
## тайлы — там ставится 0
@export var ring_z_index := -17

@export_group("Готовая картинка")
## Если задана — костёр рисуется картинкой (кольцо, зола, меч целиком), а не
## спрайтом кольца и мечом из полигонов. Две картинки в одном кадре: потухший
## и зажжённый. Без них костёр как на кладбище
@export var art_unlit: Texture2D
@export var art_lit: Texture2D
## Смещение картинки: центр кольца камней — в точке узла
@export var art_offset := Vector2.ZERO
@export var art_scale := 0.5
## Коллизия: круг в центре кольца (сквозь камни и меч не пройти)
@export var art_body_radius := 22.0
## Пламя (Levels/props/campfire.tscn) над углями зажжённой картинки
@export var art_flame_offset := Vector2(0, -6)
@export var art_flame_scale := 1.0
## Рисованное пиксельное пламя (Glow в campfire.tscn). У готовой картинки
## угли нарисованы, а пиксельное пламя ложится на меч жёлтым пятном —
## по умолчанию остаются только свет и искры
@export var art_flame_sprite := false

@export_group("Камень клятвы")
## Маска свечения рун (светящиеся руны на чёрном, тот же кадр, что art_unlit/
## art_lit). Задана — это КАМЕНЬ КЛЯТВЫ, а не костёр: огня нет, руны
## загораются голубым по змею снизу вверх, вокруг — холодный свет. Тексты
## («Принести клятву», «КЛЯТВА ПРИНЕСЕНА»…) — тоже от камня
@export var art_glow: Texture2D
@export var glow_color := Color(0.42, 0.78, 1.0)
## Голубой свет на землю вокруг камня (виден издалека на тёмной карте)
@export var glow_light_energy := 1.1
@export var glow_light_range := 4.5

const GLOW_SHADER := preload("res://Levels/bonfire/oath_glow.gdshader")
const REVEAL_SHADER := preload("res://Levels/bonfire/oath_reveal.gdshader")
## Мип-карты маски свечения — один раз на все камни (ореол берётся из них)
static var _glow_cache := {}

var lit := false
var _art_lit: Sprite2D
var _glow: Sprite2D
var _glow_mat: ShaderMaterial
var _lit_mat: ShaderMaterial
var _rune_light: PointLight2D
## Вспышка свечения (клятва) — гаснет сама
var _glow_flare := 0.0
var _reveal_tween: Tween
var _art: Sprite2D
var _near := false
var _flame: Node2D
var _ember_light: PointLight2D
var _smolder: CPUParticles2D
var _sword: Node2D
var _t := 0.0


func _ready() -> void:
	add_to_group("bonfire")
	_build_visuals()
	BonfireWorld.of(get_tree(), _level())
	lit = SaveManager.is_bonfire_lit(bonfire_id())
	_apply_lit(lit, false)


## Корень уровня. Костёр может стоять во вложенной локации (кладбище внутри
## reference_map — Levels/graveyard/graveyard_location.tscn): тогда его owner —
## корень локации, а уровень — owner уже её. Берём самый внешний, чтобы у всей
## карты был один BonfireWorld: иначе отдых у одного костра убирал бы и врагов
## чужого списка, а вернул бы только своих
func _level() -> Node:
	var level: Node = owner
	while level != null and level.owner != null:
		level = level.owner
	return level if level else get_parent()


## Постоянный id костра в сохранении (см. шапку)
func bonfire_id() -> String:
	var level := _level() if owner else get_tree().current_scene
	if level == null:
		return String(get_path())
	return "%s#%s" % [level.scene_file_path, level.get_path_to(self)]


func rest_position() -> Vector2:
	return global_position + rest_offset


## Камень клятвы вместо костра (задана маска свечения рун)
func is_oath_stone() -> bool:
	return art_glow != null


## Тексты точки отдыха: у камня клятвы свои слова. Ключи перевода — эти же
## русские строки (Localization/strings_en.gd)
func text(key: String) -> String:
	var oath := is_oath_stone()
	match key:
		"kindle":
			return "Принести клятву" if oath else "Зажечь костёр"
		"rest":
			return "Отдохнуть у камня" if oath else "Отдохнуть у костра"
		"banner":
			return "КЛЯТВА ПРИНЕСЕНА" if oath else "КОСТЁР ЗАЖЖЁН"
		"leave":
			return "Отойти от камня" if oath else "Покинуть костёр"
		"none_lit":
			return "Других пробуждённых камней нет" if oath else "Других зажжённых костров нет"
		"title":
			return "Камень клятвы" if oath else "Костёр"
	return key


static func find(tree: SceneTree, id: String) -> Node2D:
	for b in tree.get_nodes_in_group("bonfire"):
		if b.bonfire_id() == id:
			return b
	return null


# ===================== ВИД =====================

func _build_visuals() -> void:
	if art_unlit:
		_build_art()
	else:
		_build_ring_and_sword()
	if is_oath_stone():
		_build_oath()
	else:
		_build_smolder()


## Камень клятвы: поверх тёмного камня — тот же камень с горящими рунами
## (проступает снизу вверх при клятве), над ним — свечение рун сложением и
## голубой свет на землю
func _build_oath() -> void:
	_lit_mat = ShaderMaterial.new()
	_lit_mat.shader = REVEAL_SHADER
	_lit_mat.set_shader_parameter("reveal", 0.0)
	_art_lit = Sprite2D.new()
	_art_lit.name = "ArtLit"
	_art_lit.texture = art_lit if art_lit else art_unlit
	_art_lit.centered = false
	_art_lit.offset = art_offset
	_art_lit.scale = Vector2.ONE * art_scale
	_art_lit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art_lit.material = _lit_mat
	add_child(_art_lit)

	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = GLOW_SHADER
	_glow_mat.set_shader_parameter("tint", glow_color)
	_glow_mat.set_shader_parameter("intensity", 0.0)
	_glow_mat.set_shader_parameter("reveal", 1.0)
	_glow = Sprite2D.new()
	_glow.name = "RuneGlow"
	_glow.texture = _mipmapped(art_glow)
	_glow.centered = false
	_glow.offset = art_offset
	_glow.scale = Vector2.ONE * art_scale
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_glow.material = _glow_mat
	add_child(_glow)

	# Свет на землю — от середины рун (камень высокий, свет не из основания)
	_rune_light = PointLight2D.new()
	_rune_light.texture = _radial(128)
	_rune_light.color = glow_color
	_rune_light.energy = 0.0
	_rune_light.texture_scale = glow_light_range
	var tex_h := (art_unlit.get_height() if art_unlit else 0)
	_rune_light.position = art_offset * art_scale + Vector2(art_unlit.get_width() * 0.5, tex_h * 0.55) * art_scale
	add_child(_rune_light)


## Маска с мип-картами: из них шейдер берёт мягкий ореол
static func _mipmapped(tex: Texture2D) -> Texture2D:
	var key := tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if _glow_cache.has(key):
		return _glow_cache[key]
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	var out := ImageTexture.create_from_image(img)
	_glow_cache[key] = out
	return out


## Костёр одной картинкой. Узел стоит в y-sort уровня точкой центра кольца:
## герой за костром закрыт мечом, перед костром — сам поверх камней
func _build_art() -> void:
	_art = Sprite2D.new()
	_art.name = "Art"
	_art.texture = art_unlit
	_art.centered = false
	_art.offset = art_offset
	_art.scale = Vector2.ONE * art_scale
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_art)
	var body := StaticBody2D.new()
	body.name = "Body"
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = art_body_radius
	cs.shape = circle
	body.add_child(cs)
	add_child(body)


func _build_ring_and_sword() -> void:
	# Кольцо камней с золой — плоско на земле, под всем
	var ring := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = GP_SHEET
	at.region = RING_RECT
	ring.texture = at
	ring.scale = Vector2.ONE * ring_scale
	ring.position = Vector2(0, 2)
	ring.z_index = ring_z_index
	add_child(ring)

	# Меч, воткнутый в золу — сортируется с героем по точке костра
	_sword = _make_sword()
	add_child(_sword)


func _build_smolder() -> void:
	# Тление: пара искр и слабый жар, пока костёр не зажжён
	_ember_light = PointLight2D.new()
	_ember_light.texture = _radial(64)
	_ember_light.color = Color(1.0, 0.45, 0.18)
	_ember_light.energy = 0.35
	_ember_light.texture_scale = 0.9
	_ember_light.position = Vector2(0, -2)
	add_child(_ember_light)
	_smolder = CPUParticles2D.new()
	_smolder.amount = 6
	_smolder.lifetime = 1.6
	_smolder.position = Vector2(0, -2)
	_smolder.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_smolder.emission_sphere_radius = 6.0
	_smolder.direction = Vector2(0, -1)
	_smolder.spread = 25.0
	_smolder.gravity = Vector2(0, -8)
	_smolder.initial_velocity_min = 4.0
	_smolder.initial_velocity_max = 10.0
	_smolder.scale_amount_min = 0.8
	_smolder.scale_amount_max = 1.4
	_smolder.color_ramp = _ramp([Color(1, 0.6, 0.25, 0.9), Color(1, 0.3, 0.1, 0.0)])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_smolder.material = mat
	add_child(_smolder)


## Меч в золе: клинок под небольшим наклоном, гарда, рукоять в обмотке и
## навершие. Рисуется полигонами, чтобы не зависеть от спрайта
func _make_sword() -> Node2D:
	var s := Node2D.new()
	s.position = Vector2(1, -1)
	s.rotation = deg_to_rad(-6)
	var steel_dark := Color(0.32, 0.31, 0.3)
	var steel := Color(0.56, 0.55, 0.52)
	var edge := Color(0.78, 0.76, 0.7)
	var blade := Polygon2D.new()
	blade.polygon = PackedVector2Array([Vector2(-1.6, 0), Vector2(1.6, 0), Vector2(1.4, -15), Vector2(-1.4, -15)])
	blade.color = steel
	s.add_child(blade)
	var line := Line2D.new()
	line.points = PackedVector2Array([Vector2(0.6, -1), Vector2(0.6, -15)])
	line.width = 0.8
	line.default_color = edge
	s.add_child(line)
	var guard := Polygon2D.new()
	guard.polygon = PackedVector2Array([Vector2(-5, -15), Vector2(5, -15), Vector2(4.5, -17), Vector2(-4.5, -17)])
	guard.color = steel_dark
	s.add_child(guard)
	var grip := Polygon2D.new()
	grip.polygon = PackedVector2Array([Vector2(-1.1, -17), Vector2(1.1, -17), Vector2(1.1, -24), Vector2(-1.1, -24)])
	grip.color = Color(0.22, 0.14, 0.09)
	s.add_child(grip)
	# Обмотка — витой спиралью, как у меча в костре Dark Souls
	var coil := Line2D.new()
	coil.points = PackedVector2Array([Vector2(-1.4, -3), Vector2(1.6, -5), Vector2(-1.4, -7), Vector2(1.6, -9), Vector2(-1.4, -11)])
	coil.width = 0.9
	coil.default_color = Color(0.2, 0.17, 0.15)
	s.add_child(coil)
	var pommel := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(Vector2.from_angle(TAU * i / 8.0) * 1.8 + Vector2(0, -25.5))
	pommel.polygon = pts
	pommel.color = steel_dark
	s.add_child(pommel)
	return s


func _apply_lit(on: bool, animate: bool) -> void:
	lit = on
	if is_oath_stone():
		_apply_oath(on, animate)
		return
	_smolder.emitting = not on
	_ember_light.visible = not on
	if _art:
		_art.texture = art_lit if on and art_lit else art_unlit
	if on and _flame == null:
		_flame = CampfireScene.instantiate()
		var size := 1.15
		if _art:
			# Пламя поверх картинки (угли нарисованы в ней)
			_flame.position = art_flame_offset
			size = art_flame_scale
			add_child(_flame)
			var glow := _flame.get_node_or_null("Glow") as CanvasItem
			if glow and not art_flame_sprite:
				glow.visible = false
		else:
			_flame.position = Vector2(0, -1)
			add_child(_flame)
			move_child(_flame, _sword.get_index())
		if animate:
			_flame.scale = Vector2.ZERO
			var tw := create_tween()
			tw.tween_property(_flame, "scale", Vector2.ONE * size * 1.26, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(_flame, "scale", Vector2.ONE * size, 0.6)
		else:
			_flame.scale = Vector2.ONE * size


## Камень клятвы: руны проступают снизу вверх (клятва) или сразу горят
## (уже принесённая клятва из сейва)
func _apply_oath(on: bool, animate: bool) -> void:
	if _reveal_tween:
		_reveal_tween.kill()
	if not on:
		_lit_mat.set_shader_parameter("reveal", 0.0)
		_glow_mat.set_shader_parameter("reveal", 1.0)
		return
	if not animate:
		_lit_mat.set_shader_parameter("reveal", 1.0)
		_glow_mat.set_shader_parameter("reveal", 1.0)
		return
	# Клятва: руны загораются по змею от хвоста к голове
	_glow_flare = 1.6
	_reveal_tween = create_tween().set_parallel(true)
	_reveal_tween.tween_method(func(v: float):
		_lit_mat.set_shader_parameter("reveal", v)
		_glow_mat.set_shader_parameter("reveal", v), 0.0, 1.0, 1.4)\
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


# ===================== ВЗАИМОДЕЙСТВИЕ =====================

func _process(delta: float) -> void:
	_t += delta
	if is_oath_stone():
		_update_oath_glow(delta)
	elif not lit:
		_ember_light.energy = 0.3 + 0.08 * sin(_t * 3.1) + 0.05 * sin(_t * 7.3)
	var ui := BonfireUI.of(get_tree())
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	var near: bool = hero != null and not ui.is_busy() and not bool(hero.get("is_in_shop")) \
			and (hero.global_position + Vector2(0, 14)).distance_to(global_position) <= interact_radius
	if near != _near:
		_near = near
		LootUI.of(get_tree()).show_prompt(near, text("rest") if lit else text("kindle"))
	if near and Input.is_action_just_pressed("interact"):
		_interact(hero)


## Свечение рун: пробуждённый камень медленно «дышит» и хорошо виден
## издалека; спящий — руны едва тлеют, редкой волной (подсказка: камень
## можно пробудить). После клятвы — вспышка, гаснущая к обычному дыханию
func _update_oath_glow(delta: float) -> void:
	_glow_flare = move_toward(_glow_flare, 0.0, delta * 1.1)
	var breath := 0.5 + 0.5 * sin(_t * 1.25)
	var glow: float
	var light: float
	if lit:
		glow = 0.78 + 0.22 * breath + _glow_flare
		light = glow_light_energy * (0.82 + 0.18 * breath) + _glow_flare * 0.9
	else:
		var wave := pow(0.5 + 0.5 * sin(_t * 0.7), 6.0)
		glow = 0.05 + 0.13 * wave
		light = glow_light_energy * 0.12 * wave
	_glow_mat.set_shader_parameter("intensity", glow)
	_rune_light.energy = light


func _interact(hero: Node2D) -> void:
	if not lit:
		_kindle(hero)
		return
	if _enemy_nearby():
		LootUI.of(get_tree()).show_pickup(null, tr("Нельзя отдохнуть"), tr("Рядом враги"))
		return
	_near = false
	LootUI.of(get_tree()).show_prompt(false)
	BonfireUI.of(get_tree()).open_rest(self, hero)


func _kindle(hero: Node2D) -> void:
	_apply_lit(true, true)
	# Зажжённый (активированный) — сразу точка появления: после смерти герой
	# встаёт у последнего активированного камня, даже если ещё не отдыхал
	SaveManager.set_last_bonfire(bonfire_id(), hero)
	_play(KINDLE_SOUND, -2.0, 0.55)
	_burst()
	Juice.shake(3.0)
	Juice.flash(0.18)
	BonfireUI.of(get_tree()).show_banner(text("banner"))
	# Подсказка сменится на «Отдохнуть» на следующем кадре
	_near = false
	LootUI.of(get_tree()).show_prompt(false)


## Видит ли героя кто-то из живых врагов поблизости
func _enemy_nearby() -> bool:
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e.get("see_player") == true and global_position.distance_to(e.global_position) <= enemy_block_radius:
			return true
	return false


## Отдых: всё восполняется, мир возрождается, костёр — точка появления, сейв.
## Зовёт панель (bonfire_ui.gd) под затемнением экрана
func rest(hero: Node2D) -> void:
	var world := get_parent().get_node_or_null("BonfireWorld")
	if world == null and owner:
		world = _level().get_node_or_null("BonfireWorld")
	# Мир возрождается от отдыха одного или хоста коопа. Враги в коопе у хоста:
	# его сброс сам разойдётся всем (Net: список врагов), а сброс у клиента
	# выкинул бы копии врагов и поставил своих, которых нет у хоста
	if world and not Net.is_client():
		world.reset()
	restore_hero(hero)
	SaveManager.set_last_bonfire(bonfire_id(), hero)
	_play(REST_SOUND, -6.0, 1.0)


## Восполнить героя: здоровье, выносливость, Одр/Сейд, концентрацию, кулдауны
static func restore_hero(hero: Node) -> void:
	# Эффекты расходников — до лечения: они держат максимумы
	var fx = hero.get("effects")
	if fx:
		fx.clear()
	var bar = hero.get("health_bar")
	if bar:
		bar.heal(bar.max_hp)
		bar.current_stamina = bar.max_stamina
		bar.set_posture(0.0)
	if "health" in hero and "max_health" in hero:
		hero.health = hero.max_health
	if "current_posture" in hero:
		hero.current_posture = 0.0
	var magic = hero.get("magic")
	if magic and "odr" in magic and "max_odr" in magic:
		magic.odr = magic.max_odr
	if "seid" in hero and "max_seid" in hero:
		hero.seid = hero.max_seid
	# Рост Сольвейг (druid.gd) и её Второе дыхание — снова готово
	if "growth" in hero and "max_growth" in hero:
		hero.growth = hero.max_growth
	if "second_breath_used" in hero:
		hero.second_breath_used = false
	var slots = hero.get("ability_system")
	if slots and slots.has_method("clear_cooldowns"):
		slots.clear_cooldowns()
	if hero.has_method("clear_negative_effects"):
		hero.clear_negative_effects()


# ===================== ЭФФЕКТЫ =====================

func _burst() -> void:
	var oath := is_oath_stone()
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 36
	p.lifetime = 0.9
	# У камня искры летят из середины рун, у костра — из углей
	p.position = _rune_light.position if oath else Vector2(0, -6)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 5.0
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, 30)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	if oath:
		# Рунные искры: холодные, бело-голубые, гаснут синим
		p.color_ramp = _ramp([Color(0.9, 0.97, 1, 1), Color(glow_color, 0.9), Color(0.1, 0.3, 0.9, 0)])
		p.emission_sphere_radius = 14.0
		p.gravity = Vector2(0, -20)
	else:
		p.color_ramp = _ramp([Color(1, 0.85, 0.5, 1), Color(1, 0.45, 0.12, 0.9), Color(0.8, 0.2, 0.05, 0)])
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	p.material = add
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	var light := PointLight2D.new()
	light.texture = _radial(64)
	light.color = glow_color if oath else Color(1.0, 0.6, 0.3)
	light.energy = 2.2
	light.texture_scale = 3.0
	light.position = p.position
	add_child(light)
	var tw := create_tween()
	tw.tween_property(light, "energy", 0.0, 0.7)
	tw.tween_callback(light.queue_free)


func _play(stream: AudioStream, db: float, pitch: float) -> void:
	var a := AudioStreamPlayer2D.new()
	a.stream = stream
	a.volume_db = db
	a.pitch_scale = pitch
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()


static func _ramp(cols: Array) -> Gradient:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	for i in cols.size():
		offs.append(float(i) / float(cols.size() - 1))
	g.offsets = offs
	g.colors = PackedColorArray(cols)
	return g


static func _radial(size: int) -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.gradient = _ramp([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = size
	t.height = size
	return t
