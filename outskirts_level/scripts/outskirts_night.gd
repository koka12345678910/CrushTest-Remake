extends Node
## outskirts_night.gd — время и погода пригорода: те же часы Weather, что в
## Хольмвике (солнце идёт своим ходом), чтобы на переходе не менялись день и
## ночь. Тот же weather_link.gd, что подключает immersion.gd города.
## night_lock = true вернёт прежнюю вечную ночь дизайнера.

const WEATHER_SCRIPT := preload("res://reference_map_level/scripts/weather_link.gd")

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
