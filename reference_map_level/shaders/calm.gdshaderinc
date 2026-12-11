// Приглушение «нарисованного солнца» в картинках карты. Во многих атласах
// блики и тёплый свет вписаны прямо в рисунок — дома, столбы, стены порта
// выбивались из земли. Здесь светлые места мягко прижимаются, засвеченное
// теряет желтизну, тени и огонь не меняются. Картинки не переписываются:
// всё регулируется двумя числами ниже.
//
// CALM_SHOULDER — как сильно гасить блики (0 — как нарисовано; 2.6 — самое
// светлое тускнеет почти вдвое). CALM_WARM — сколько тёплого цвета
// убирать со светлых мест (0..1)
const float CALM_SHOULDER = 2.6;
const float CALM_KNEE = 0.17;
const float CALM_WARM = 0.4;

vec3 calm(vec3 c) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	if (l <= 0.001) {
		return c;
	}
	// Ниже колена — как есть, выше — плавное плечо
	float over = max(l - CALM_KNEE, 0.0);
	float nl = min(l, CALM_KNEE) + over / (1.0 + over * CALM_SHOULDER);
	vec3 col = c * (nl / l);
	col = mix(col, vec3(nl), CALM_WARM * smoothstep(0.15, 0.55, l));
	// Огонь, угли, стёкла фонарей: насыщенный яркий красно-жёлтый — не трогаем
	float hi = max(c.r, max(c.g, c.b));
	float sat = (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.001);
	float flame = smoothstep(0.6, 0.75, sat) * smoothstep(0.7, 0.85, c.r) * step(c.b, c.g);
	return mix(col, c, flame);
}
