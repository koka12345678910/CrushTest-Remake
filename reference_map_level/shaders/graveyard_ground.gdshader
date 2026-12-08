shader_type canvas_item;
// Земля кладбища на reference_map (GroundSurface локации
// Levels/graveyard/graveyard_location.tscn; ставит tools/graveyard_art_apply.gd).
//
// Та же земля, что у Хольмвика (terrain_ground.gdshader): плитки
// ground_layers уложены в МИРОВЫХ координатах тем же шагом, так что у края
// локации трава кладбища продолжает траву карты без шва. Трава пятнами
// (шумы из wear_map карты), тропы — утоптанная земля с рваным краем,
// площадки (G маски кладбища) — каменистая земля.
//
// Маска кладбища (tools/graveyard_generator.gd, 1 тексель на 8 px земли):
// R — тропа, G — площадка. Координаты маски — координаты самого полигона.
//
// Слои ground_layers: 0 грязь, 1 грязь с галькой, 2 грязь с камнями,
// 3 крупные камни, 4 редкая трава, 5 трава пятнами, 6 трава, 7/8 густая.

uniform sampler2DArray ground_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_tex : filter_linear;
uniform vec2 map_px = vec2(3072.0, 1536.0);
// Шумы карты (G/B/A wear_map) — пятна травы такие же, как в городе
uniform sampler2D wear_map : filter_linear;
uniform vec4 wear_rect = vec4(-3520.0, -704.0, 9408.0, 5120.0);
uniform float tile_world = 112.0;
uniform float brightness = 0.82;
uniform vec3 tint : source_color = vec3(1.0, 0.97, 0.9);
// +: больше травы, -: больше голой земли
uniform float grass_bias = -0.05;
uniform float path_light = 0.05;
uniform vec3 path_tint : source_color = vec3(1.02, 0.98, 0.93);
// Рваность края тропы (крупные языки травы/земли)
uniform float edge_noise = 0.32;
// Насколько края троп и площадок гуляют волной, px земли
uniform float edge_warp = 34.0;
// Ветер в траве — как у земли карты
uniform float grass_wind = 1.3;
uniform float grass_gust = 0.14;
uniform float wind_strength = 1.0;

// Участки, где травы больше, чем дают шумы карты (координаты полигона):
// у домов кладбища — там под локацией у карты голая земля. Край мягкий,
// с рваными языками; тропы и площадки маски остаются землёй
uniform int grass_rect_count = 0;
uniform vec4 grass_rects[4];
uniform float grass_rect_boost = 0.55;
uniform float grass_rect_fade = 70.0;

// Край локации растворяется в землю карты (R — непрозрачность)
uniform bool use_edge_mask = false;
uniform sampler2D edge_mask : filter_linear, hint_default_white;
uniform vec4 edge_mask_rect = vec4(0.0, 0.0, 3072.0, 1536.0);

// Рельеф (scripts/normal_maps.gd выставляет массив и включает)
uniform sampler2DArray ground_normals : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_normals = false;

#include "res://reference_map_level/shaders/normal_light.gdshaderinc"

varying vec2 local_pos;
varying vec2 world_pos;
varying vec4 vert_color;

struct Gs {
	vec4 c;
	vec3 at;
};

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vert_color = COLOR;
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash22(i).x, hash22(i + vec2(1.0, 0.0)).x, u.x),
			mix(hash22(i + vec2(0.0, 1.0)).x, hash22(i + vec2(1.0, 1.0)).x, u.x), u.y);
}

float lum(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

float height_of(vec3 c) {
	return clamp(lum(c) * 1.4 + (c.g - c.b) * 2.0, 0.0, 1.0);
}

// Как в terrain_ground.gdshader: плитка без видимого повтора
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
	vec3 a1 = vec3(uv + floor(hash22(v1 + layer * 13.1) * 65536.0) / 65536.0, layer);
	vec3 a2 = vec3(uv + floor(hash22(v2 + layer * 13.1) * 65536.0) / 65536.0, layer);
	vec3 a3 = vec3(uv + floor(hash22(v3 + layer * 13.1) * 65536.0) / 65536.0, layer);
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
	NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	vec2 wp = world_pos;
	vec2 uv = wp / tile_world;
	vec2 ddx = dFdx(uv);
	vec2 ddy = dFdy(uv);

	vec4 wm = texture(wear_map, (wp - wear_rect.xy) / wear_rect.zw);
	float n1 = wm.g;
	float n2 = wm.b;
	float n3 = wm.a;

	// Маска кладбища: края рваные — крупные языки шумом, мелкие — по пикселям
	// Маска сложена из клеток (прямые кромки, прямоугольные площадки) —
	// выборка сдвигается плавным шумом, края идут волной, углы округляются
	vec2 wv = vec2(vnoise(local_pos / 53.0), vnoise(local_pos / 53.0 + 17.3)) - 0.5;
	wv += (vec2(vnoise(local_pos / 19.0 + 4.1), vnoise(local_pos / 19.0 + 9.7)) - 0.5) * 0.45;
	vec2 mk = texture(mask_tex, (local_pos + wv * edge_warp) / map_px).rg;
	// Площадки — без прямых углов: квадрат маски слегка «стаивает» по краю
	mk.g = smoothstep(0.15, 0.95, mk.g);
	float nn = vnoise(local_pos / 23.0) * 0.6 + vnoise(local_pos / 7.0) * 0.4 - 0.5;
	float jag = hash22(floor(world_pos) * 0.731 + 5.3).x - 0.5;
	float p = clamp(mk.r + nn * edge_noise, 0.0, 1.0);
	float on_path = smoothstep(0.25, 0.75, p + jag * 0.16);
	float on_hard = step(0.5, p + jag * 0.45);
	float rim = step(0.22, p + jag * 0.45) * (1.0 - on_hard);
	float st = smoothstep(0.35, 0.65, mk.g + nn * edge_noise + jag * 0.1);

	float boost = 0.0;
	for (int i = 0; i < grass_rect_count; i++) {
		vec4 r = grass_rects[i];
		vec2 d = max(r.xy - local_pos, local_pos - (r.xy + r.zw));
		float out_d = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
		// край гуляет теми же шумами, что и края троп
		out_d += (nn * 2.0 + (vnoise(local_pos / 61.0) - 0.5)) * grass_rect_fade * 0.6;
		boost = max(boost, 1.0 - smoothstep(-grass_rect_fade * 0.3, grass_rect_fade, out_d));
	}
	// внутри — пятнами, не сплошным ковром
	boost *= grass_rect_boost * (0.75 + 0.5 * vnoise(local_pos / 37.0 + 3.3));
	float g = clamp((n1 - 0.5) * 2.4 + 0.62 + grass_bias + boost - p * 0.9, 0.0, 1.0);
	g *= 1.0 - max(on_path, st);
	float rocky = max(st * 0.85, smoothstep(0.55, 0.85, n3) * 0.25 * on_path);
	float L = g * 4.0;
	int i0 = int(min(floor(L), 3.0));
	float t = L - float(i0);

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
	// Площадки: камни поверх утоптанной земли
	if (st > 0.01) {
		terr = hpick(terr, hex_sample(uv, n2 > 0.5 ? 3.0 : 2.0, ddx, ddy), st * 0.8);
	}
	float shade = (0.88 + 0.24 * n3) * (1.0 + on_path * path_light) * (1.0 - rim * 0.04);
	vec3 tone = mix(tint, path_tint, on_path);
	COLOR.rgb = terr.c.rgb * tone * brightness * shade * vert_color.rgb;
	COLOR.rgb *= 1.0 + gust_k * grass_gust;
	COLOR.a = vert_color.a;
	if (use_normals) {
		NORMAL_MAP = textureGrad(ground_normals, terr.at, ddx, ddy).rgb;
	}
	if (use_edge_mask) {
		COLOR.a *= texture(edge_mask, (local_pos - edge_mask_rect.xy) / edge_mask_rect.zw).r;
	}
}
