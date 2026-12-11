extends Node2D
## Сияние рассвета и заката поверх мира (shaders/sun_glow.gdshader). Силу,
## цвет и сторону берёт из Weather. Заводит immersion.gd.

const GLOW := preload("res://reference_map_level/shaders/sun_glow.gdshader")

var _mat: ShaderMaterial


func _ready() -> void:
	z_index = 47
	process_priority = 1002
	light_mask = 0
	_mat = ShaderMaterial.new()
	_mat.shader = GLOW
	material = _mat
	visible = false


func _process(_delta: float) -> void:
	var w := get_node_or_null("/root/Weather")
	var s := 0.0
	if w and w.call("is_active"):
		s = w.get("golden")
	visible = s > 0.01
	if not visible:
		return
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var view := get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("strength", s)
	_mat.set_shader_parameter("side", w.get("sun_side"))
	_mat.set_shader_parameter("warm", w.get("sun_tint"))
	_mat.set_shader_parameter("aspect", view.x / maxf(view.y, 1.0))
	_mat.set_shader_parameter("cam_x", (inv * (view * 0.5)).x)
	queue_redraw()


func _draw() -> void:
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var r: Rect2 = inv * get_viewport().get_visible_rect()
	draw_rect(r.grow(16.0), Color.WHITE)
