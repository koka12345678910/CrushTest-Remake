shader_type canvas_item;
// Новая земля reference_map поверх старых тайлов (tools/build_terrain.gd).
//
// Слой рисует свои тайлы как раньше, но там, где в атласе была «листва» или
// грязь (маска атласа), цвет заменяется землёй из присланного набора,
// уложенной в мировых координатах: стыков клеток нет, рисунок един по всей
// карте. Мостовая, ямы, вода и прочее из атласа остаются.
//
// Пиксель-арт: всё считается на сетке «арт-пикселей» (pixel_size мировых px),
// плитки без сглаживания, с ограниченной палитрой (её делает build_terrain.gd),
// и вместо полупрозрачного смешивания каждый пиксель берёт цвет одной
// плитки — по «высоте» рисунка. Переходы трава/земля получаются рваными
// по пикселям, а не размытыми.
//
// Слои ground_layers: 0 грязь, 1 грязь с галькой, 2 грязь с камнями,
// 3 крупные камни, 4 редкая трава, 5 трава пятнами, 6 трава, 7/8 густая.

uniform sampler2DArray ground_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_medieval : filter_linear;
uniform sampler2D mask_reskin : filter_linear;
uniform sampler2D mask_canyon : filter_linear;
uniform sampler2D wear_map : filter_linear;
uniform vec4 wear_rect = vec4(-3520.0, -704.0, 9408.0, 5120.0);
// Тропинки (tools/forest_paths.gd): 1 — середина тропы
uniform sampler2D path_map : filter_linear;
uniform vec4 path_rect = vec4(-3520.0, -704.0, 9408.0, 5120.0);
// Размер арт-пикселя в мировых px: 0 — полная детализация без пиксельной
// сетки (плитки 256 px), 1 — пиксель-арт (плитки 112 px, build_terrain PIXEL_GROUND)
uniform float pixel_size = 0.0;
uniform float tile_world = 112.0;
uniform float brightness = 0.82;
uniform vec3 tint : source_color = vec3(1.0, 0.97, 0.9);
// +: больше травы, -: больше голой земли
uniform float grass_bias = 0.0;
// Как «жилое место» (у домов, дорог; R в wear_map) меняет траву: 1.15 — голая
// вытоптанная земля, 0 — как везде, меньше нуля — в деревне больше травы
// (лужайки у домов, голые только тропы и небольшие пятна)
uniform float wear_grass = -0.6;
// Ветер в траве (immersion.gd включает на карте): травинки колышутся
// волнами (сдвиг рисунка травы, мировые px), по траве бегут светлые полосы
// порывов — ветер приминает траву. Только на траве, не на тропах и камне.
// 0 — выключено (как было)
uniform float grass_wind = 0.0;
uniform float grass_gust = 0.0;
uniform float wind_strength = 1.0;
// Тропа: насколько светлее земли вокруг и её оттенок
uniform float path_light = 0.05;
uniform vec3 path_tint : source_color = vec3(1.02, 0.98, 0.93);
// Слои провала (Canyon, Chasm): старый серый камень кромки уходит в темноту —
// видимую стену кромки рисует CanyonFace (build_terrain.gd), а боковые и
// дальние стенки с этой камеры не видны
uniform float rock_to_void = 0.0;
// Зоны (build_terrain.gd, шаг zones): R — болото, там трава уступает болотной
// грязи (слой 9)
uniform sampler2D zone_map : filter_linear;
uniform vec4 zone_rect = vec4(-3520.0, -704.0, 9408.0, 5120.0);
// G — проклятый лес: там трава уступает багровому мху (слой 10).
// zone_force — заменять всю землю слоя, кроме серого камня (сейчас не нужен)
uniform float zone_force = 0.0;
// Доля «разбитой колеями» мостовой на улицах города; масштаб плит площади
// относительно мостовой (меньше 1 — плиты крупнее)
uniform float cobble_ruts = 0.3;
// (партия 8: плиты мелкие — плита ≈ 16 px мира, треть-половина героя)
uniform float cobble_plaza_k = 1.45;
// Двор храма Бальдра (арена босса) и площадка у его ворот: там на площади
// свои плиты (срез 6), на прочих площадях — срезы 4 и 5 вперемешку
uniform vec4 temple_rect = vec4(780.0, 880.0, 630.0, 445.0);
// Брусчатка (tools/cobble_road.gd): 7 плиток (0 — обычная, 1 — замшелая,
// 2 — разорённая улица, 3 — колеи, 4/5 — плиты площади, 6 — двор храма;
// вид — B маски, 2.0 — двор храма по temple_rect),
// в альфе «высота» камня. Маска мира: R — мягкая «тут дорога»,
// G — клетка старой мостовой атласа, которую рисуем заново целиком
uniform sampler2DArray cobble_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_map : filter_linear;
uniform vec4 cobble_rect = vec4(-3520.0, -704.0, 9408.0, 5120.0);
// Сторона плитки брусчатки в мировых px (≈9 камней поперёк, камень ~16 px)
uniform float cobble_world = 150.0;
uniform float cobble_light = 1.1;
// Доля замшелых пятен
uniform float cobble_moss = 0.35;
// Ширина края: насколько камни по одному выходят за край дороги / тонут
uniform float cobble_edge = 0.7;

// Рельеф для света огня (tools/normal_bake.gd, шаг ground_layers/cobble_layers):
// массивы нормалей той же раскладки, что ground_layers и cobble_layers.
// Нормаль берётся ровно из той выборки, чей цвет победил (Gs.at), поэтому
// рельеф совпадает с рисунком камень в камень. Свет считает normal_light
uniform sampler2DArray ground_normals : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray cobble_normals : filter_linear_mipmap_anisotropic, repeat_enable;
// Включает scripts/normal_maps.gd, когда выставит массивы (без них — плоско)
uniform bool use_normals = false;
// Солнечные тени для клочков в стыках (scripts/sun_shadows.gd)
uniform sampler2D sun_mask : filter_linear;
uniform vec4 sun_color = vec4(0.0);

// Слабая видеокарта (качество НИЗКОЕ): на ячейку треугольной сетки берётся
// одна плитка вместо трёх с выбором «чья выше». Втрое меньше выборок текстур,
// цена — более ровные стыки ячеек. Включается из immersion.gd
uniform bool fast_ground = false;

#include "res://reference_map_level/shaders/normal_light.gdshaderinc"

// Стык построек с землёй (scripts/ground_blend.gd): тот же материал рисует
// клочки земли поверх нижнего края домов и стен — их узнают по размеру
// заготовки 480×96

varying vec2 world_pos;
varying vec4 vert_color;

// Выборка земли: цвет и откуда он взят (uv со сдвигом, слой массива)
struct Gs {
	vec4 c;
	vec3 at;
};

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vert_color = COLOR;
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float lum(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

// «Высота» пикселя: трава и светлые камни сверху
float height_of(vec3 c) {
	return clamp(lum(c) * 1.4 + (c.g - c.b) * 2.0, 0.0, 1.0);
}

// Плитка без видимого повтора: треугольная сетка, в каждой вершине своя
// случайная подвижка плитки (на целое число пикселей); из трёх выборок
// берётся одна — где рисунок «выше». Цвет остаётся из палитры плитки.
Gs hex_sample(vec2 uv, float layer, vec2 ddx, vec2 ddy) {
	vec2 g = uv * 2.2;
	vec2 s = vec2(g.x - 0.57735027 * g.y, 1.15470054 * g.y);
	vec2 base = floor(s);
	vec2 f = fract(s);
	float z = 1.0 - f.x - f.y;
	vec3 w;
	vec2 v1;
	vec2 v2;
	vec2 v3;
	if (z > 0.0) {
		w = vec3(z, f.y, f.x);
		v1 = base;
		v2 = base + vec2(0.0, 1.0);
		v3 = base + vec2(1.0, 0.0);
	} else {
		w = vec3(-z, 1.0 - f.y, 1.0 - f.x);
		v1 = base + vec2(1.0, 1.0);
		v2 = base + vec2(1.0, 0.0);
		v3 = base + vec2(0.0, 1.0);
	}
	float n = pixel_size > 0.0 ? tile_world / pixel_size : 65536.0;
	if (fast_ground) {
		vec2 v = (w.x >= w.y && w.x >= w.z) ? v1 : (w.y >= w.z ? v2 : v3);
		vec3 a = vec3(uv + floor(hash22(v + layer * 13.1) * n) / n, layer);
		return Gs(textureGrad(ground_layers, a, ddx, ddy), a);
	}
	vec3 a1 = vec3(uv + floor(hash22(v1 + layer * 13.1) * n) / n, layer);
	vec3 a2 = vec3(uv + floor(hash22(v2 + layer * 13.1) * n) / n, layer);
	vec3 a3 = vec3(uv + floor(hash22(v3 + layer * 13.1) * n) / n, layer);
	vec4 c1 = textureGrad(ground_layers, a1, ddx, ddy);
	vec4 c2 = textureGrad(ground_layers, a2, ddx, ddy);
	vec4 c3 = textureGrad(ground_layers, a3, ddx, ddy);
	vec3 h = vec3(lum(c1.rgb), lum(c2.rgb), lum(c3.rgb));
	w = w * (0.55 + h * 1.8);
	if (w.x >= w.y && w.x >= w.z) {
		return Gs(c1, a1);
	}
	return w.y >= w.z ? Gs(c2, a2) : Gs(c3, a3);
}

// Брусчатка без видимого повтора: та же треугольная сетка, но крупнее, в
// каждой вершине свой сдвиг и своя плитка (обычная/замшелая); на стыке
// побеждает тот рисунок, где камень выше, — камни ложатся поверх щелей
// Срез массива брусчатки по виду камня (B маски): старая дорога —
// обычная/замшелая (0/1), улица города — разорённая/колеи (2/3), площадь —
// плиты (4 и 5 вперемешку), двор храма Бальдра — свои плиты (6)
float cobble_layer(float h, float moss, float style) {
	if (style > 1.5) {
		return 6.0;
	}
	if (style > 0.75) {
		return h < 0.5 ? 4.0 : 5.0;
	}
	if (style > 0.25) {
		return h < cobble_ruts ? 3.0 : 2.0;
	}
	return step(h, moss);
}

Gs cobble_sample(vec2 uv, vec2 ddx, vec2 ddy, float moss, float style) {
	vec2 g = uv * 0.6;
	vec2 s = vec2(g.x - 0.57735027 * g.y, 1.15470054 * g.y);
	vec2 base = floor(s);
	vec2 f = fract(s);
	float z = 1.0 - f.x - f.y;
	vec3 w;
	vec2 v1;
	vec2 v2;
	vec2 v3;
	if (z > 0.0) {
		w = vec3(z, f.y, f.x);
		v1 = base;
		v2 = base + vec2(0.0, 1.0);
		v3 = base + vec2(1.0, 0.0);
	} else {
		w = vec3(-z, 1.0 - f.y, 1.0 - f.x);
		v1 = base + vec2(1.0, 1.0);
		v2 = base + vec2(1.0, 0.0);
		v3 = base + vec2(0.0, 1.0);
	}
	if (fast_ground) {
		vec2 v = (w.x >= w.y && w.x >= w.z) ? v1 : (w.y >= w.z ? v2 : v3);
		vec3 a = vec3(uv + hash22(v + 3.1), cobble_layer(hash22(v + 7.7).x, moss, style));
		return Gs(textureGrad(cobble_layers, a, ddx, ddy), a);
	}
	float l1 = cobble_layer(hash22(v1 + 7.7).x, moss, style);
	float l2 = cobble_layer(hash22(v2 + 7.7).x, moss, style);
	float l3 = cobble_layer(hash22(v3 + 7.7).x, moss, style);
	vec3 a1 = vec3(uv + hash22(v1 + 3.1), l1);
	vec3 a2 = vec3(uv + hash22(v2 + 3.1), l2);
	vec3 a3 = vec3(uv + hash22(v3 + 3.1), l3);
	vec4 c1 = textureGrad(cobble_layers, a1, ddx, ddy);
	vec4 c2 = textureGrad(cobble_layers, a2, ddx, ddy);
	vec4 c3 = textureGrad(cobble_layers, a3, ddx, ddy);
	// Резкие веса: почти везде рисунок одной вершины целиком, и только
	// в узкой полосе на стыке решает высота (иначе три рисунка мешаются
	// по пикселям в кашу)
	w = w * w * w;
	w = w * w * w;
	w = w * (0.3 + vec3(c1.a, c2.a, c3.a) * 1.4);
	if (w.x >= w.y && w.x >= w.z) {
		return Gs(c1, a1);
	}
	return w.y >= w.z ? Gs(c2, a2) : Gs(c3, a3);
}

// Выбор между двумя землями по высоте: на переходе трава прорастает
// сквозь грязь отдельными пикселями
Gs hpick(Gs a, Gs b, float t) {
	float ha = height_of(a.c.rgb) + (1.0 - t);
	float hb = height_of(b.c.rgb) + t;
	return ha >= hb ? a : b;
}

Gs level_color(int lv, vec2 uv, vec2 ddx, vec2 ddy, float nv, float rocky) {
	if (lv <= 0) {
		float t = smoothstep(0.4, 0.6, nv);
		Gs d;
		if (t < 0.01) {
			d = hex_sample(uv, 0.0, ddx, ddy);
		} else if (t > 0.99) {
			d = hex_sample(uv, 1.0, ddx, ddy);
		} else {
			d = hpick(hex_sample(uv, 0.0, ddx, ddy), hex_sample(uv, 1.0, ddx, ddy), t);
		}
		if (rocky > 0.01) {
			d = hpick(d, hex_sample(uv, 2.0, ddx, ddy), rocky);
		}
		return d;
	}
	if (lv >= 4) {
		float t = smoothstep(0.4, 0.6, nv);
		if (t < 0.01) {
			return hex_sample(uv, 7.0, ddx, ddy);
		} else if (t > 0.99) {
			return hex_sample(uv, 8.0, ddx, ddy);
		}
		return hpick(hex_sample(uv, 7.0, ddx, ddy), hex_sample(uv, 8.0, ddx, ddy), t);
	}
	return hex_sample(uv, float(lv + 3), ddx, ddy);
}

void fragment() {
	vec4 orig = COLOR;
	// Старый рисунок атласа (там, где земля не заменяется) — плоский
	NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	// Центр арт-пикселя: всё ниже одинаково для всех точек экрана внутри него
	vec2 wp = pixel_size > 0.0 ? (floor(world_pos / pixel_size) + 0.5) * pixel_size : world_pos;
	vec2 uv = wp / tile_world;
	// Производные — по непрерывным координатам (у ступенчатых они рваные)
	vec2 ddx = dFdx(world_pos / tile_world);
	vec2 ddy = dFdy(world_pos / tile_world);
	vec2 cuv = wp / cobble_world;
	vec2 cdx = dFdx(world_pos / cobble_world);
	vec2 cdy = dFdy(world_pos / cobble_world);
	vec3 cmap = texture(cobble_map, (wp - cobble_rect.xy) / cobble_rect.zw).rgb;

	// Тропа: R — тропа, G — «вне города», B — узкая старая каменная дорожка
	// в лесу (тоже становится земляной тропой). Край рваный по пикселям
	vec3 pm = texture(path_map, (wp - path_rect.xy) / path_rect.zw).rgb;
	float p = max(pm.r, pm.b);
	float jag = hash22(floor(world_pos) * 0.731 + 5.3).x - 0.5;
	float on_hard = step(0.5, p + jag * 0.45);
	// Для земли — мягкий переход (трава → подстилка → тропа), без жёсткой кромки
	float on_path = smoothstep(0.06, 0.94, p + jag * 0.16);
	// Кромка тропы: узкая полоса вокруг неё — темнее (читается и издалека)
	float rim = step(0.22, p + jag * 0.45) * (1.0 - on_hard);

	vec2 ts = 1.0 / TEXTURE_PIXEL_SIZE;
	bool skirt = abs(ts.x - 480.0) < 0.5 && abs(ts.y - 96.0) < 0.5;
	if (skirt && COLOR.a < 0.01) {
		discard;
	}
	float m = 0.0;
	if (abs(ts.x - 1024.0) < 0.5 && abs(ts.y - 8192.0) < 0.5) {
		m = texture(mask_medieval, UV).r;
	} else if (abs(ts.x - 4096.0) < 0.5 && abs(ts.y - 7424.0) < 0.5) {
		m = texture(mask_reskin, UV).r;
		// Старые каменные дорожки в лесу (мостовая — ряды клеток 48..71 и юг 184+
		// атласа) под тропой становятся землёй; в городе камень остаётся
		// Юг (184+) — только найденные узкие дорожки (B): вдоль провала
		// маршруты идут рядом с его каменной кромкой, её не трогаем
		float row = UV.y * 7424.0 / 32.0;
		float trail = step(0.22, pm.b + jag * 0.45);
		bool cobble_row = row >= 48.0 && row < 72.0;
		bool south_row = row >= 184.0;
		if (row >= 40.0 && row < 88.0 && cmap.g > 0.5) {
			// Старая мостовая рисуется заново: брусчатка или земля у края
			m = 1.0;
		} else if (pm.g > 0.5 && lum(orig.rgb) > 0.09
				&& ((cobble_row && on_hard + rim > 0.5) || (south_row && trail > 0.5))) {
			m = 1.0;
		}
	} else if (abs(ts.x - 3008.0) < 0.5 && abs(ts.y - 4736.0) < 0.5) {
		m = texture(mask_canyon, UV).r;
	}
	// Внутри проклятого леса старая тёмная листва тоже становится землёй (мох)
	float zgf = texture(zone_map, (wp - zone_rect.xy) / zone_rect.zw).g;
	if ((zone_force > 0.0 || zgf + jag * 0.3 > 0.62) && orig.a > 0.5 && lum(orig.rgb) < 0.45) {
		float zmx = max(orig.r, max(orig.g, orig.b));
		float zmn = min(orig.r, min(orig.g, orig.b));
		if (zmx - zmn > 0.06 || lum(orig.rgb) < 0.1) {
			m = 1.0;
		}
	}

	if (skirt) {
		m = 1.0;
	}

	if (rock_to_void > 0.0 && m < 0.5) {
		float mx = max(orig.r, max(orig.g, orig.b));
		float mn = min(orig.r, min(orig.g, orig.b));
		float l = lum(orig.rgb);
		if (orig.a > 0.5 && mx - mn < 0.09 && l > 0.1 && l < 0.66) {
			COLOR.rgb = orig.rgb * mix(1.0, 0.14, rock_to_void);
		}
	}

	if (m > 0.5) {
		// R — вытоптанность, G/B/A — запечённые шумы (см. build_terrain.gd, шаг wear)
		vec4 wm = texture(wear_map, (wp - wear_rect.xy) / wear_rect.zw);
		float wear = wm.r;
		float n1 = wm.g;
		float n2 = wm.b;
		float n3 = wm.a;
		// Трава: крупные пятна шумом, у дорог, домов и на тропах — вытоптано
		float g = clamp((n1 - 0.5) * 2.4 + 0.62 + grass_bias - wear * wear_grass - p * 0.9, 0.0, 1.0);
		g *= 1.0 - on_path;
		float rocky = smoothstep(0.5, 0.85, wear) * smoothstep(0.5, 0.72, n3) * 0.85;
		rocky *= 1.0 - on_path * 0.7;
		float L = g * 4.0;
		int i0 = int(min(floor(L), 3.0));
		float t = L - float(i0);
		// Ветер в траве: порыв — широкие полосы, бегут по ветру; травинки
		// колышутся мелкими волнами, в порыв — сильнее
		vec2 guv = uv;
		float gust_k = 0.0;
		if (grass_wind > 0.0 || grass_gust > 0.0) {
			float gm = smoothstep(0.12, 0.55, g);
			float tt = TIME;
			float b1 = sin(world_pos.x * 0.0055 - world_pos.y * 0.0021 - tt * 0.85) * 0.5 + 0.5;
			float b2 = sin(world_pos.x * 0.0105 + world_pos.y * 0.0042 - tt * 1.35 + 1.7) * 0.5 + 0.5;
			float gst = smoothstep(0.5, 0.95, b1 * 0.65 + b2 * 0.35 + (n2 - 0.5) * 0.35) * wind_strength;
			float sway = sin(world_pos.y * 0.071 + world_pos.x * 0.029 - tt * 2.2) * 0.6
					+ sin(world_pos.y * 0.13 + world_pos.x * 0.047 - tt * 3.4) * 0.4;
			guv.x += sway * (0.35 + gst) * grass_wind * gm / tile_world;
			gust_k = gst * gm;
		}
		Gs terr;
		if (t < 0.02) {
			terr = level_color(i0, guv, ddx, ddy, n2, rocky);
		} else if (t > 0.98) {
			terr = level_color(i0 + 1, guv, ddx, ddy, n2, rocky);
		} else {
			terr = hpick(level_color(i0, guv, ddx, ddy, n2, rocky),
					level_color(i0 + 1, guv, ddx, ddy, n2, rocky), t);
		}
		// Болото: трава уступает грязи с лужами, граница — пятнами по шуму
		float zr = texture(zone_map, (wp - zone_rect.xy) / zone_rect.zw).r;
		if (zr > 0.01) {
			float ts_ = smoothstep(0.35, 0.65, zr * 0.78 + (n2 - 0.5) * 0.9) * (1.0 - on_path * 0.7);
			if (ts_ > 0.01) {
				terr = hpick(terr, hex_sample(uv, 9.0, ddx, ddy), ts_);
			}
		}
		// Проклятый лес (G зон): трава уступает багровому мху, край — пятнами
		float zg = texture(zone_map, (wp - zone_rect.xy) / zone_rect.zw).g;
		if (zg > 0.01) {
			float tz = smoothstep(0.4, 0.6, zg + (n2 - 0.5) * 0.7) * smoothstep(0.0, 0.3, g) * (1.0 - on_path);
			if (tz > 0.01) {
				terr = hpick(terr, hex_sample(uv, 10.0, ddx, ddy), tz);
			}
		}
		// Неровность освещения крупными пятнами. Тропа — светлая тёплая
		// утоптанная земля, кромка вокруг — темнее: дорожка видна издалека
		float shade = (0.88 + 0.24 * n3) * (1.0 + on_path * path_light) * (1.0 - rim * 0.04);
		vec3 tone = mix(tint, path_tint, on_path);
		// Брусчатка поверх земли. У края дороги сначала уходят щели, потом
		// камни пониже — высокие камни держатся дольше всех и выступают
		// в землю по одному, край не повторяет клетки
		bool cob = false;
		if (cmap.r > 0.02) {
			// Площадь — плиты крупнее камня мостовой
			float pk = cmap.b > 0.75 ? cobble_plaza_k : 1.0;
			float cstyle = cmap.b;
			if (cstyle > 0.75 && all(greaterThan(wp, temple_rect.xy)) && all(lessThan(wp, temple_rect.xy + temple_rect.zw))) {
				cstyle = 2.0;
			}
			Gs cb = cobble_sample(cuv * pk, cdx * pk, cdy * pk, cobble_moss, cstyle);
			if (cmap.r + (cb.c.a - 0.5) * cobble_edge + jag * 0.04 > 0.5) {
				terr = cb;
				cob = true;
			}
		}
		if (cob) {
			COLOR.rgb = terr.c.rgb * tint * brightness * cobble_light * (0.9 + 0.2 * n3) * vert_color.rgb;
			if (use_normals) {
				NORMAL_MAP = textureGrad(cobble_normals, terr.at, cdx, cdy).rgb;
			}
		} else {
			// Земля у самой дороги чуть темнее — забитая грязью кромка
			shade *= 1.0 - smoothstep(0.05, 0.45, cmap.r) * 0.08;
			COLOR.rgb = terr.c.rgb * tone * brightness * shade * vert_color.rgb;
			// Примятая порывом трава показывает светлую изнанку листьев
			COLOR.rgb *= 1.0 + gust_k * grass_gust;
			if (use_normals) {
				NORMAL_MAP = textureGrad(ground_normals, terr.at, ddx, ddy).rgb;
			}
		}
	}
	// Клочки в стыках лежат поверх солнечной тени — берут её из той же маски
	if (skirt && sun_color.a > 0.0) {
		COLOR.rgb = mix(COLOR.rgb, sun_color.rgb, texture(sun_mask, SCREEN_UV).a * sun_color.a);
	}
}
