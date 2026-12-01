extends Node
## ui_shot.gd — снимок экрана уровня для проверки UI без ручной игры
## (сцена tools/ui_shot.tscn). Запуск НЕ headless — нужен рендер:
##   godot --path . res://tools/ui_shot.tscn -- --out=C:/tmp/shot.png [--scene=...]
##       [--wait=6] [--do=hurt,boss,inv]
## --do — что сделать перед снимком:
##   hurt — герой теряет 70 % здоровья и половину выносливости (виден след урона);
##   boss — показать полосу босса (BossArena);
##   inv  — открыть инвентарь героя.
## Снимок — PNG в --out, затем выход.

var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	# --hero=archer|mage|druid|knight — кем играть (только без загруженного
	# слота: в сохранение снимок ничего не пишет)
	if _args.has("hero") and not SaveManager.is_loaded():
		SaveManager.character_id = String(_args["hero"])
	var path: String = _args.get("scene", "res://reference_map_level/reference_map.tscn")
	var target: Node = load(path).instantiate()
	get_tree().root.add_child.call_deferred(target)
	get_tree().set_deferred("current_scene", target)
	var wait := float(_args.get("wait", "6"))
	await get_tree().create_timer(wait).timeout
	for step in String(_args.get("do", "")).split(",", false):
		_do(step)
		await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(String(_args.get("out", "user://ui_shot.png")))
	get_tree().quit()


func _do(step: String) -> void:
	var hero := _hero()
	match step:
		"hurt":
			if hero and hero.get("health_bar"):
				hero.health_bar.take_damage(hero.health_bar.max_hp * 0.7)
				hero.health_bar.use_stamina(hero.health_bar.max_stamina * 0.5)
		"boss":
			var arena := get_tree().current_scene.find_child("BossArena", true, false)
			if arena and arena.get("_bar"):
				arena._bar.show_bar()
		"inv":
			if hero and hero.get("inventory_ui"):
				hero.inventory_ui.open()
		"skills":
			if hero and hero.get("inventory_ui"):
				hero.inventory_ui._on_tab_pressed(1)
		"select":
			# Главное меню: окно выбора героя (как после «Новая игра»)
			var menu := get_tree().current_scene
			if menu and menu.has_method("_get_character_panel"):
				menu._get_character_panel().open()
		"death":
			var ds = load("res://Levels/death/death_screen.gd").of(get_tree())
			ds.play(func(): pass)
		"loot":
			var lu = load("res://Levels/loot/loot_ui.gd").of(get_tree())
			lu.show_prompt(true)
		"confirm":
			var menu := get_tree().current_scene
			var d = load("res://Main_Menu/scripts/ConfirmDialog.gd").new()
			d.title = "Начать заново?"
			d.body = "Прошлое прохождение будет стёрто без возврата."
			d.danger = true
			menu.add_child(d)


func _hero() -> Node:
	for n in get_tree().get_nodes_in_group("player"):
		if n.is_multiplayer_authority():
			return n
	return null
