class_name HitMath
extends RefCounted
## Intersecciones exactas de rayo contra esfera y cápsula. Son matemáticas puras:
## así compensar el lag no obliga a rebobinar el motor de física.
## Todas devuelven la distancia al impacto, o -1.0 si no hay.

const MISS: float = -1.0

const ZONE_NONE: StringName = &""
const ZONE_HEAD: StringName = &"head"
const ZONE_BODY: StringName = &"body"


static func look_direction(yaw: float, pitch: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)


## `direction` tiene que estar normalizada. Desde adentro devuelve 0.
static func ray_sphere(origin: Vector3, direction: Vector3, center: Vector3, radius: float) -> float:
	var offset: Vector3 = origin - center
	var c: float = offset.length_squared() - radius * radius
	if c <= 0.0:
		return 0.0
	var b: float = offset.dot(direction)
	if b > 0.0:
		return MISS
	var discriminant: float = b * b - c
	if discriminant < 0.0:
		return MISS
	return -b - sqrt(discriminant)


## Cápsula entre `a` y `b` (centros de las semiesferas).
static func ray_capsule(origin: Vector3, direction: Vector3, a: Vector3, b: Vector3,
		radius: float) -> float:
	if Geometry3D.get_closest_point_to_segment(origin, a, b).distance_squared_to(origin) \
			<= radius * radius:
		return 0.0
	var best: float = MISS
	for center: Vector3 in [a, b]:
		best = _nearest(best, ray_sphere(origin, direction, center, radius))
	return _nearest(best, _ray_cylinder_side(origin, direction, a, b, radius))


static func _ray_cylinder_side(origin: Vector3, direction: Vector3, a: Vector3, b: Vector3,
		radius: float) -> float:
	var axis: Vector3 = b - a
	var length: float = axis.length()
	if is_zero_approx(length):
		return MISS
	axis /= length
	var offset: Vector3 = origin - a
	var d: Vector3 = direction - axis * direction.dot(axis)
	var o: Vector3 = offset - axis * offset.dot(axis)
	var qa: float = d.length_squared()
	if is_zero_approx(qa):
		return MISS
	var qb: float = o.dot(d)
	var discriminant: float = qb * qb - qa * (o.length_squared() - radius * radius)
	if discriminant < 0.0:
		return MISS
	var distance: float = (-qb - sqrt(discriminant)) / qa
	if distance < 0.0:
		return MISS
	var along: float = (offset + direction * distance).dot(axis)
	return distance if along >= 0.0 and along <= length else MISS


static func _nearest(a: float, b: float) -> float:
	if a < 0.0:
		return b
	if b < 0.0:
		return a
	return minf(a, b)
