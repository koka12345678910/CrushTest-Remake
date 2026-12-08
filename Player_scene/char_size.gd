extends RefCounted
## char_size.gd — общий размер персонажей на карте: героев и врагов.
##
## Картинки и коллизии в сценах нарисованы под прежний масштаб; здесь они
## уменьшаются одним множителем в момент появления персонажа — до того, как
## DepthComponent (Player_scene/depth_component.gd) и enemy.gd (_rest_scale)
## запомнят свой «исходный» размер, поэтому лестницы, дома, сжатие от
## движения и замах врага работают от уже уменьшенной базы.
##
## Масштаб — вокруг корня тела (точки у ног): позиции детей тоже умножаются,
## так что ноги остаются на месте, а полоски HP опускаются к голове.
## Тронуто: картинки, коллизия тела, оклюдер тени, зоны получения урона
## (Hurtbox/HurtBox/Hitbox — свои CollisionShape2D), маркеры, EnemyUI.
## НЕ тронуто: зоны ударов (Atack_hitbox, PlayerHitbox, KickHitbox) — дальность
## атак остаётся прежней; зона зрения; камера.

## Множитель для героев (рыцарь, лучница, маг, друид)
const HERO := 0.85
## Множитель для врагов (всё, что на enemy.gd)
const ENEMY := 0.85

## Зоны получения урона: их фигуры уменьшаются вместе с телом
const HURT_AREAS := ["Hurtbox", "HurtBox", "Hitbox"]


static func apply(body: Node2D, k: float) -> void:
	if body == null or is_equal_approx(k, 1.0) or body.has_meta("char_size"):
		return
	body.set_meta("char_size", k)
	for ch in body.get_children():
		if ch is AnimatedSprite2D or ch is Sprite2D or ch is GPUParticles2D \
				or ch is CPUParticles2D:
			_mul(ch, k, true)
		elif ch is CollisionShape2D or ch is CollisionPolygon2D or ch is LightOccluder2D:
			_mul(ch, k, true)
		elif ch is Marker2D:
			_mul(ch, k, false)
		elif ch is Area2D:
			if String(ch.name) in HURT_AREAS:
				for s in ch.get_children():
					if s is CollisionShape2D or s is CollisionPolygon2D:
						_mul(s, k, true)
		elif ch.name == &"EnemyUI" and ch is Node2D:
			_mul(ch, k, false)


static func _mul(n: Node2D, k: float, with_scale: bool) -> void:
	n.position *= k
	if with_scale:
		n.scale *= k
