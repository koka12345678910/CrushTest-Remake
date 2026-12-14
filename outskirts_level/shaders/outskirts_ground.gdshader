shader_type canvas_item;
// Земля пригорода Хольмвика. Те же плитки, что у города
// (reference_map_level/textures/terrain/ground_layers.png — только чтение),
// уложенные в мировых координатах тем же способом, что в terrain_ground.gdshader
// (треугольная сетка со сдвигами, выбор «выше» по рисунку), — поэтому стык при
// переходе из города не виден. Вместо масок города — своя маска
// (textures/ground_mask.res, её рисует tools/outskirts_blockout.gd):
//   R — дорога и тропы (грязь), G — лес (густая тёмная трава),
//   B — пашня (вскопанная земля), A — вытоптано (меньше травы);
// и вторая (textures/ground_mask2.res):
//   R — топь (мокрая грязь, слой 9), G — горы (каменистая земля, слой 2),
//   B — вода (ручей и окна топи; рисуется здесь же, с илистым берегом).
// Шум, который у города лежит в wear.res, здесь считается на месте.
//
// Слои ground_layers: 0 грязь, 1 грязь с галькой, 2 грязь с камнями,
// 3 хвоя, 4 лесная подстилка, 5..8 трава, 9 мокрая грязь, 10 багровый мох.

uniform sampler2DArray ground_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_mask : filter_linear;
uniform sampler2D ground_mask2 : filter_linear;
// Нагорье (партия 2): своя маска и свои плитки — 0 пустошь, 1 гранитные
// плиты, 2 старая мостовая, 3 галечный берег (textures/outskirts_ground_hl.res)
uniform sampler2D ground_mask3 : filter_linear;
uniform sampler2DArray hl_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Свет и тени (textures/ground_shade.res, рисуется после расстановки):
//   R — затенение рельефом (склон от света, тень массива на подножие),
//   B — подсветка склона к свету, G — тени предметов (скал, деревьев, стен).
// Без маски (чёрная) земля как раньше
uniform sampler2D ground_shade : filter_linear, hint_default_black;
uniform float hl_tile = 210.0;
uniform vec4 mask_rect = vec4(0.0, 0.0, 7040.0, 4800.0);
// Вода: тёмная середина, светлее у берега, медленные струи (ручей течёт на юг)
uniform vec3 water_deep : source_color = vec3(0.1, 0.13, 0.15);
uniform vec3 water_shallow : source_color = vec3(0.2, 0.23, 0.23);
uniform vec3 water_streak : source_color = vec3(0.38, 0.42, 0.44);
uniform float tile_world = 112.0;
uniform float brightness = 0.82;
uniform vec3 tint : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 path_tint : source_color = vec3(1.02, 0.98, 0.93);
uniform float path_light = 0.05;
// Насколько темнее земля под лесом (лес — тупик, он тёмный)
uniform float forest_shade = 0.6;

varying vec2 world_pos;
// Стык построек с землёй (reference_map_level/scripts/ground_blend.gd): тем же
// материалом рисуются клочки земли поверх низа домов — узнаются по размеру
// заготовки 480×96
varying vec4 vert_color;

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

float height_of(vec3 c) {
	return clamp(lum(c) * 1.4 + (c.g - c.b) * 2.0, 0.0, 1.0);
}

// Плавный шум 0..1 (вместо запечённого wear.res города)
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash22(i).x;
	float b = hash22(i + vec2(1.0, 0.0)).x;
	float c = hash22(i + vec2(0.0, 1.0)).x;
	float d = hash22(i + vec2(1.0, 1.0)).x;
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.6 + vnoise(p * 2.03 + 11.7) * 0.3 + vnoise(p * 4.1 + 3.3) * 0.1;
}

// Как hex_sample в terrain_ground.gdshader (pixel_size = 0)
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
	vec3 a1 = vec3(uv + hash22(v1 + layer * 13.1), layer);
	vec3 a2 = vec3(uv + hash22(v2 + layer * 13.1), layer);
	vec3 a3 = vec3(uv + hash22(v3 + layer * 13.1), layer);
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

// То же, что hex_sample, но по плиткам нагорья
Gs hex_hl(vec2 uv, float layer, vec2 ddx, vec2 ddy) {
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
	vec3 a1 = vec3(uv + hash22(v1 + layer * 7.7 + 31.0), layer);
	vec3 a2 = vec3(uv + hash22(v2 + layer * 7.7 + 31.0), layer);
	vec3 a3 = vec3(uv + hash22(v3 + layer * 7.7 + 31.0), layer);
	vec4 c1 = textureGrad(hl_layers, a1, ddx, ddy);
	vec4 c2 = textureGrad(hl_layers, a2, ddx, ddy);
	vec4 c3 = textureGrad(hl_layers, a3, ddx, ddy);
	vec3 h = vec3(lum(c1.rgb), lum(c2.rgb), lum(c3.rgb));
	w = w * (0.55 + h * 1.8);
	if (w.x >= w.y && w.x >= w.z) {
		return Gs(c1, a1);
	}
	return w.y >= w.z ? Gs(c2, a2) : Gs(c3, a3);
}

Gs hpick(Gs a, Gs b, float t) {
	float ha = height_of(a.c.rgb) + (1.0 - t);
	float hb = height_of(b.c.rgb) + t;
	return ha >= hb ? a : b;
}

Gs level_color(int lv, vec2 uv, vec2 ddx, vec2 ddy, float nv, float rocky) {
	if (lv <= 0) {
		// Тёмная мокрая грязь (слой 0) — только редкими мелкими пятнами,
		// иначе на дороге лежат большие чёрные кляксы, похожие на тени
		float t = smoothstep(0.02, 0.07, nv);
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
	vec2 ts = 1.0 / TEXTURE_PIXEL_SIZE;
	bool skirt = abs(ts.x - 480.0) < 0.5 && abs(ts.y - 96.0) < 0.5;
	float skirt_a = COLOR.a;
	if (skirt && skirt_a < 0.01) {
		discard;
	}
	vec2 wp = world_pos;
	vec2 uv = wp / tile_world;
	vec2 ddx = dFdx(uv);
	vec2 ddy = dFdy(uv);
	vec4 m = texture(ground_mask, (wp - mask_rect.xy) / mask_rect.zw);
	float n1 = fbm(wp / 300.0);
	float n2 = fbm(wp / 56.0 + 17.0);
	float n3 = fbm(wp / 45.0 + 5.0);
	float jag = hash22(floor(wp) * 0.731 + 5.3).x - 0.5;
	float p = max(m.r, m.b);
	float on_path = smoothstep(0.06, 0.94, p + jag * 0.16);
	float g = clamp((n1 - 0.5) * 2.4 + 0.62 + m.g * 0.5 - m.a * 0.7 - p * 0.9, 0.0, 1.0);
	g *= 1.0 - on_path;
	float rocky = smoothstep(0.55, 0.85, n3) * 0.6 * (1.0 - on_path * 0.7) * (1.0 - m.b);
	float L = g * 4.0;
	int i0 = int(min(floor(L), 3.0));
	float t = L - float(i0);
	Gs terr;
	if (t < 0.02) {
		terr = level_color(i0, uv, ddx, ddy, n2, rocky);
	} else if (t > 0.98) {
		terr = level_color(i0 + 1, uv, ddx, ddy, n2, rocky);
	} else {
		terr = hpick(level_color(i0, uv, ddx, ddy, n2, rocky),
				level_color(i0 + 1, uv, ddx, ddy, n2, rocky), t);
	}
	// Края зон (лес, камень, топь, вода) — по маскам, собранным на сетке 16 px.
	// Сдвиг выборки по плавному шуму превращает ступеньки сетки в живую линию
	vec2 warp = vec2(fbm(wp / 70.0 + 41.0) - 0.5, fbm(wp / 70.0 + 97.0) - 0.5) * 20.0;
	vec2 wz = wp + warp;
	vec4 m2 = texture(ground_mask2, (wz - mask_rect.xy) / mask_rect.zw);
	// лесная подстилка у края тропы — с более сильным сдвигом: без ровных
	// тёмных полос вдоль дороги
	vec2 wf = wp + vec2(fbm(wp / 45.0 + 7.0) - 0.5, fbm(wp / 45.0 + 63.0) - 0.5) * 44.0;
	m.g = texture(ground_mask, (wf - mask_rect.xy) / mask_rect.zw).g;
	// Нагорье: пустошь вместо травы (тропа остаётся грязью)
	vec4 m3 = texture(ground_mask3, (wz - mask_rect.xy) / mask_rect.zw);
	vec2 uvh = wp / hl_tile;
	vec2 hdx = dFdx(uvh);
	vec2 hdy = dFdy(uvh);
	bool slab = m3.g + (n3 - 0.5) * 0.3 > 0.5;
	if (m3.r > 0.02) {
		float th = smoothstep(0.3, 0.7, m3.r * (1.0 - on_path) + (n2 - 0.5) * 0.3);
		terr = hpick(terr, hex_hl(uvh, 0.0, hdx, hdy), th);
	}
	// Лесная подстилка под лесом, камень в горах, мокрая грязь в топи —
	// поверх травы «по высоте» рисунка, край рваный по шуму
	if (m.g > 0.05) {
		terr = hpick(terr, hex_sample(uv, 4.0, ddx, ddy), smoothstep(0.35, 0.75, m.g + (n2 - 0.5) * 0.5));
	}
	// горная земля (партия 3): щебень с лишайником, по ложбинам — тонкий дёрн
	float turfy = smoothstep(0.36, 0.56, n2 + (n1 - 0.5) * 0.35);
	Gs mtn = terr;
	if (m2.g > 0.02 || m2.a > 0.1) {
		mtn = hpick(hex_hl(uvh, 4.0, hdx, hdy), hex_hl(uvh, 5.0, hdx, hdy), turfy);
	}
	if (m2.g > 0.02) {
		float tr = smoothstep(0.3, 0.7, m2.g + (n2 - 0.5) * 0.45);
		Gs stone = slab ? hex_hl(uvh, 1.0, hdx, hdy) : mtn;
		terr = hpick(terr, stone, tr * (1.0 - on_path * 0.4));
	}
	if (m2.r > 0.02) {
		float ts = smoothstep(0.3, 0.7, m2.r + (n2 - 0.5) * 0.5);
		terr = hpick(terr, hex_sample(uv, 9.0, ddx, ddy), ts);
	}
	// Скальный массив (A маски 2): сплошной камень вместо земли — закрытое
	// выглядит закрытым; к краю прохода светлая кромка (верх уступа)
	float rock_mass = smoothstep(0.35, 0.65, m2.a + (n3 - 0.5) * 0.25);
	if (rock_mass > 0.01) {
		terr = hpick(terr, slab ? hex_hl(uvh, 1.0, hdx, hdy) : mtn, rock_mass);
	}
	// двор крепости — старая мостовая; у озера — галька
	if (m3.b > 0.02) {
		terr = hpick(terr, hex_hl(uvh, 2.0, hdx, hdy), smoothstep(0.3, 0.7, m3.b + (n2 - 0.5) * 0.25));
	}
	if (m3.a > 0.02) {
		terr = hpick(terr, hex_hl(uvh, 3.0, hdx, hdy), smoothstep(0.3, 0.7, m3.a + (n2 - 0.5) * 0.35));
	}
	// Пашня: борозды поперёк поля — светлее и темнее полосами
	float furrow = 1.0 - m.b * 0.18 * (0.5 + 0.5 * sin(wp.y * 0.42 + n2 * 2.0));
	float shade = (0.88 + 0.24 * n3) * (1.0 + on_path * path_light) * mix(1.0, forest_shade, m.g) * furrow;
	vec3 tone = mix(tint, path_tint, on_path);
	vec3 col = terr.c.rgb * tone * brightness * shade;
	// камень массива холоднее и темнее (без светлой кромки: она давала
	// двойные контуры-«горизонтали» вокруг скал)
	col = mix(col, col * vec3(0.86, 0.88, 0.93), rock_mass);
	// Объём гор: свет сверху слева. Тень холоднее света
	vec4 sh = texture(ground_shade, (wp - mask_rect.xy) / mask_rect.zw);
	col *= (1.0 - sh.r) * (1.0 + sh.b);
	col = mix(col, col * vec3(0.86, 0.92, 1.0), sh.r);
	// Вода с илистым тёмным берегом
	float wv = m2.b + (n3 - 0.5) * 0.22 + jag * 0.03;
	float water = smoothstep(0.5, 0.56, wv);
	float bank = smoothstep(0.04, 0.5, wv) * (1.0 - water);
	bank *= 1.0 - m3.a * 0.85;
	// берег: мокрая грязь (слой 9) переходит в траву, без жёсткого шва
	if (bank > 0.01) {
		Gs mud = hex_sample(uv, 9.0, ddx, ddy);
		col = mix(col, mud.c.rgb * tone * brightness * shade * 0.85, smoothstep(0.0, 0.7, bank));
	}
	col *= 1.0 - bank * 0.25;
	if (water > 0.0) {
		vec3 wc = mix(water_shallow, water_deep, smoothstep(0.55, 0.95, m2.b));
		vec2 fp = vec2(wp.x / 5.0, (wp.y - TIME * 18.0) / 34.0);
		float s = smoothstep(0.72, 0.95, vnoise(fp) * 0.7 + vnoise(fp * 2.3 + 4.0) * 0.3);
		wc = mix(wc, water_streak, s * 0.4);
		col = mix(col, wc, water);
	}
	// тени предметов мягкие, на воде слабее
	col *= 1.0 - sh.g * (1.0 - water * 0.5);
	COLOR = skirt ? vec4(col * vert_color.rgb, skirt_a) : vec4(col, 1.0);
}
