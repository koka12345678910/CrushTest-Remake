extends SceneTree
## Проверка после переноса карты в другой проект: все ли файлы игры, на которые
## она опирается, на месте, и открывается ли сцена.
## godot --headless --path . -s res://tools/outskirts_check_deps.gd

func _initialize() -> void:
	var missing := []
	for line in FileAccess.get_file_as_string("res://outskirts_level/dependencies.txt").split("\n", false):
		var p := "res://" + line.strip_edges()
		if not FileAccess.file_exists(p) and not ResourceLoader.exists(p):
			missing.append(p)
	print("[check] не хватает файлов: ", missing.size())
	for p in missing:
		print("[check]   ", p)
	var scene := load("res://outskirts_level/outskirts.tscn") as PackedScene
	var inst: Node = scene.instantiate() if scene else null
	print("[check] сцена открывается: ", "да" if inst else "НЕТ")
	if inst:
		inst.free()
	quit(0 if missing.is_empty() and scene else 1)
