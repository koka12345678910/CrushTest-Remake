extends Area2D
## exit_zone.gd — выход с карты пригорода: герой вошёл в зону — смена сцены
## через SceneLoader (автозагрузка, экран загрузки).
## Пустой target_scene — выход закрыт (северная дорога, пока следующей
## локации нет): зона стоит, но ничего не делает.

@export_file("*.tscn") var target_scene := ""
## Размер зоны (px мира), центр — в точке узла
@export var size := Vector2(64, 160)
## Имя узла на новой сцене, где появится герой (пусто — как обычно: камень
## клятвы или старт)
@export var target_entry := ""

var _used := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0xFFFFFFFF
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body_entered)
	# В коопе переход выключен: проём в стене карты закрываем
	var net := get_node_or_null("/root/Net")
	if net and net.call("is_online"):
		var wall := StaticBody2D.new()
		var ws := CollisionShape2D.new()
		ws.shape = shape
		wall.add_child(ws)
		add_child(wall)


func _on_body_entered(body: Node) -> void:
	if _used or target_scene == "" or not body.is_in_group("player"):
		return
	# В коопе переход не синхронизирован: один игрок ушёл бы на другую карту
	var net := get_node_or_null("/root/Net")
	if net and net.call("is_online"):
		return
	var loader := get_node_or_null("/root/SceneLoader")
	if loader == null:
		push_warning("[exit_zone] нет автозагрузки SceneLoader")
		return
	_used = true
	loader.call_deferred("change_scene", target_scene, target_entry)
