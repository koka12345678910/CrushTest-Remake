extends Node
## Что под ногами в пригороде — по маскам, которыми нарисована земля
## (tools/outskirts_blockout.gd): mask R дорога, G лес, B пашня, A вытоптано;
## mask2 R топь, G камень гор, B вода. Мосты и настилы — по спрайтам.
## Звук шага спрашивает через группу "surface_provider" (sound_bank.gd).

const WOOD := ["bridge_wood", "pier_", "gati"]

var _mask: Image
var _mask2: Image
var _rect := Rect2()
var _wood: Array[Sprite2D] = []


func setup(map: Node) -> void:
	var ground := map.get_node_or_null("Ground") as CanvasItem
	if ground == null or not (ground.material is ShaderMaterial):
		return
	var mat := ground.material as ShaderMaterial
	var r: Variant = mat.get_shader_parameter("mask_rect")
	_rect = Rect2(r.x, r.y, r.z, r.w) if r is Vector4 else Rect2(-3520, -4480, 10560, 9280)
	_mask = _image(mat, "ground_mask")
	_mask2 = _image(mat, "ground_mask2")
	for s in map.find_children("*", "Sprite2D", true, false):
		var nm := String(s.name)
		if WOOD.any(func(p): return nm.begins_with(p)):
			_wood.append(s)
	add_to_group("surface_provider")


func _image(mat: ShaderMaterial, param: String) -> Image:
	var tex := mat.get_shader_parameter(param) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img and img.is_compressed():
		img.decompress()
	return img


func _sample(img: Image, at: Vector2) -> Color:
	if img == null:
		return Color(0, 0, 0, 0)
	var uv := ((at - _rect.position) / _rect.size).clamp(Vector2.ZERO, Vector2(0.999, 0.999))
	return img.get_pixel(int(uv.x * img.get_width()), int(uv.y * img.get_height()))


func surface_at(at: Vector2) -> String:
	for s in _wood:
		if is_instance_valid(s) and s.get_rect().has_point(s.to_local(at)):
			return "wood"
	var b := _sample(_mask2, at)
	if b.b > 0.4:
		return "water"
	if b.r > 0.5:
		return "mud"
	if b.g > 0.5:
		return "stone"
	var a := _sample(_mask, at)
	if a.r > 0.45 or a.b > 0.45 or a.a > 0.45:
		return "dirt"
	return "grass"
