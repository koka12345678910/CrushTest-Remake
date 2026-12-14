extends Node
## outskirts_night.gd — время и погода пригорода: те же часы Weather, что в
## Хольмвике (солнце идёт своим ходом), чтобы на переходе не менялись день и
## ночь. Тот же weather_link.gd, что подключает immersion.gd города.
## night_lock = true вернёт прежнюю вечную ночь дизайнера.

const WEATHER_SCRIPT := preload("res://reference_map_level/scripts/weather_link.gd")
const GROUND_BLEND := preload("res://reference_map_level/scripts/ground_blend.gd")
const NORTH_MASSIFS := preload("res://outskirts_level/scripts/north_massifs.gd")
const SURFACE := preload("res://outskirts_level/scripts/surface_provider.gd")

@export var night_lock := false
@export var night_hour := 1.0
## Час и погода, если пригород открыт первым за сессию («Продолжить») —
## как старт Хольмвика
@export var start_hour := 17.0


func _ready() -> void:
	var wl: Node = WEATHER_SCRIPT.new()
	wl.name = "WeatherLink"
	wl.set("start_hour", night_hour if night_lock else start_hour)
	wl.set("start_weather", 0)
	wl.set("night_lock", night_lock)
	wl.set("night_hour", night_hour)
	add_child(wl)
	wl.call("setup", get_parent(), 1.0)
	_raise_mountains.call_deferred()
	_blend_bases.call_deferred()
	_add_surfaces.call_deferred()


## Звук шагов по поверхности
func _add_surfaces() -> void:
	var sp: Node = SURFACE.new()
	sp.name = "Surface"
	get_parent().add_child(sp)
	sp.setup(get_parent())


## Большие горы по северному краю (декор)
func _raise_mountains() -> void:
	var nm: Node = NORTH_MASSIFS.new()
	nm.name = "NorthMassifs"
	get_parent().add_child(nm)
	nm.setup(get_parent())
	print("Пригород, горы: ", nm.stats)


## Низ домов и предметов тонет в земле пригорода (тень в стыке и рваные клочки),
## как в городе
func _blend_bases() -> void:
	var map := get_parent()
	var ground := map.get_node_or_null("Ground") as CanvasItem
	if ground == null or not (ground.material is ShaderMaterial):
		return
	var mat := ground.material as ShaderMaterial
	var gb: Node = GROUND_BLEND.new()
	gb.name = "GroundBlend"
	gb.ground_material = mat
	var rect: Variant = mat.get_shader_parameter("mask_rect")
	if rect is Vector4:
		gb.world = Rect2(rect.x, rect.y, rect.z, rect.w)
	var roads := _image(mat, "ground_mask")
	if roads:
		gb.hard_masks = [[roads, 0.45]]
	gb.water_mask = _image(mat, "ground_mask2")
	gb.skip_textures = ["res://outskirts_level/textures/outskirts_mountains",
			"res://outskirts_level/textures/outskirts_highland",
			"res://outskirts_level/textures/outskirts_nature"]
	gb.patch_scale = 0.7
	# Только постройки и хозяйство вокруг них
	gb.only_names = ["massif_", "storehouse", "cottage", "craft_house", "burnt_", "gallery_house", "bar2_", "longhouse",
			"naust", "fort_", "tower", "tent_", "b_", "pal_", "yard_", "l_woodstack", "l_baskets", "r_", "wagon",
			"cart_", "wheelbarrow", "trough", "haystack", "gallows", "siege_", "rubble", "pile_", "sacks",
			"crates", "barrel", "fence", "br_wall", "br_stakes", "supply", "weapon_rack", "rack", "table",
			"port_crates", "stone_altar", "ds_altar", "cheval", "cauldron"]
	map.add_child(gb)
	gb.setup(map)
	print("Пригород, стык построек с землёй: ", gb.stats)


func _image(mat: ShaderMaterial, param: String) -> Image:
	var tex := mat.get_shader_parameter(param) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img and img.is_compressed():
		img.decompress()
	return img
