extends SceneTree
## open_graveyard_route.gd — открыть дорогу из города на кладбище (за рекой и
## пропастью), чтобы до него можно было дойти в игре.
##
## Блокаут (tools/holmvik_blockout.gd) закрыл всё за рекой «до после демо»:
##   - завал на мосту через реку: коллизия Blockout/Walls/BridgeBlock и
##     картинка Objects/BO_BridgeJunk0;
##   - каменный мост через чёрную пропасть (BridgeDecks/Fort1, «viaduct»)
##     убран шагом clean, на его месте коллизия Blockout/Walls/GoneBridge0;
##   - камера не заходит восточнее x 2510 (PlayerSpawn.camera_limits).
## Здесь коллизии и завал убираются, камера раздвигается до восточного края
## кладбища, а через пропасть ставится мост партии 7 — северный каменный мост
## (textures/src/hd/bridges/chasm_bridge.png, ART_PROMPTS_HOLMVIK_7.md, раздел 3)
## вместо прежнего виадука из hd_props. Мостки причала (JettyBlock*) не трогаются.
##
## Запуск (повторять можно):
##   godot --headless --path . -s res://tools/open_graveyard_route.gd -- bake
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/open_graveyard_route.gd
##   godot --headless --path . -s res://tools/normal_bake.gd -- chasm_bridge_hd
##   godot --headless --path . -s res://tools/bake_navmesh.gd -- res://reference_map_level/reference_map.tscn res://reference_map_level/navmesh_tmp.res
##   (затем navmesh_tmp.res → navmesh.res)
## Вернуть как было — git checkout сцены и навмеша.

const AU := preload("res://tools/art_util.gd")
const SCENE := "res://reference_map_level/reference_map.tscn"
const SRC := "res://reference_map_level/textures/src/hd/bridges/"
const BRIDGE_SRC := "chasm_bridge"
const BRIDGE_TEX := "res://reference_map_level/textures/chasm_bridge_hd.png"
## Текселей на px мира (как у атласов стен)
const TS := 2.5
## px мира на px исходника: середина пролёта (без каменных устоев,
## x 380..1800 исходника) чуть шире пропасти (x 3260..3640 на y 1305)
const K := 0.29
## Точка исходника — середина настила между парапетами...
const DECK_SRC := Vector2(1090, 250)
## ...ложится на середину прохода через пропасть (навмеш: y 1302..1308)
const DECK_WORLD := Vector2(3450, 1305)
## Низ опор уходит в прозрачность: с этой доли высоты и до конца
const FADE_FROM := 0.7
## Камера: восточная граница — край кладбища (2900 + 3072)
const CAM_RIGHT := 6000


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	if args.has("bake"):
		_bake()
	else:
		_apply()
	quit()


func _bake() -> void:
	var img := AU.load_hd(SRC, BRIDGE_SRC)
	img = AU.clean_edges(img)
	var w := int(round(img.get_width() * K * TS))
	var h := int(round(img.get_height() * K * TS))
	img = AU.resize_clean(img, w, h)
	img = AU.unsharp(img, 0.3)
	var y0 := int(h * FADE_FROM)
	for y in range(y0, h):
		var t := float(y - y0) / float(h - y0)
		var f := 1.0 - t * t * (3.0 - 2.0 * t)
		for x in w:
			var c := img.get_pixel(x, y)
			c.a *= f
			c = c.darkened(t * 0.5)
			img.set_pixel(x, y, c)
	var err := img.save_png(ProjectSettings.globalize_path(BRIDGE_TEX))
	AU.write_import(BRIDGE_TEX, false)
	print("[open_route] мост: %dx%d текселей = %.0fx%.0f px мира -> %s (%s); дальше --import" % [
		w, h, w / TS, h / TS, BRIDGE_TEX, error_string(err)])


func _apply() -> void:
	var tex := load(BRIDGE_TEX) as Texture2D
	if tex == null:
		print("[open_route] ОШИБКА: нет %s — сначала -- bake и --import" % BRIDGE_TEX)
		return
	var lvl := (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var report: Array[String] = []
	for p in ["Blockout/Walls/BridgeBlock", "Objects/BO_BridgeJunk0", "Blockout/Walls/GoneBridge0"]:
		var n := lvl.get_node_or_null(p)
		if n:
			n.get_parent().remove_child(n)
			n.free()
			report.append("убрано: " + p)
		else:
			report.append("нет (уже убрано?): " + p)
	var decks := lvl.get_node("BridgeDecks")
	var old := decks.get_node_or_null("Fort1")
	if old:
		decks.remove_child(old)
		old.free()
	var s := Sprite2D.new()
	s.name = "Fort1"
	s.position = DECK_WORLD
	s.scale = Vector2.ONE / TS
	s.texture = tex
	s.centered = false
	s.offset = -DECK_SRC * K * TS
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Шаги по нему — каменные (scripts/hero_response.gd)
	s.set_meta("stone_deck", true)
	decks.add_child(s)
	s.owner = lvl
	report.append("мост через пропасть: BridgeDecks/Fort1 @%s, %s" % [DECK_WORLD, tex.get_size() / TS])
	var spawn := lvl.get_node("Objects/PlayerSpawn")
	var lim: Rect2i = spawn.get("camera_limits")
	if lim.end.x < CAM_RIGHT:
		lim.size.x = CAM_RIGHT - lim.position.x
		spawn.set("camera_limits", lim)
	report.append("камера: %s" % lim)
	var ps := PackedScene.new()
	var err := ps.pack(lvl)
	if err == OK:
		err = ResourceSaver.save(ps, SCENE)
	report.append("записано: %s (%s)" % [SCENE, error_string(err)])
	for r in report:
		print("[open_route] ", r)
	lvl.free()
