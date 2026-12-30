class_name PoseSample
extends RefCounted
## Cómo estaba un jugador en un tick: lo justo para dibujarlo y para pegarle.

var tick: int = 0
var position: Vector3 = Vector3.ZERO
var yaw: float = 0.0
var pitch: float = 0.0
var head_height: float = 0.0
## Cambia al morir o reaparecer: entre dos vidas distintas no se interpola.
var life: int = 0
var alive: bool = true
## Solo para el árbitro: no se interpola.
var health: float = 0.0
var grappling: bool = false
var anchor: Vector3 = Vector3.ZERO
var shot_count: int = 0


static func blend(a: PoseSample, b: PoseSample, weight: float) -> PoseSample:
	if a.life != b.life or a.alive != b.alive:
		return b if weight >= 1.0 else a
	var result := PoseSample.new()
	result.tick = a.tick
	result.position = a.position.lerp(b.position, weight)
	result.yaw = lerp_angle(a.yaw, b.yaw, weight)
	result.pitch = lerpf(a.pitch, b.pitch, weight)
	result.head_height = lerpf(a.head_height, b.head_height, weight)
	result.life = a.life
	result.alive = a.alive
	result.grappling = a.grappling
	result.anchor = a.anchor
	result.shot_count = a.shot_count
	return result


func head_center() -> Vector3:
	return position + Vector3.UP * head_height


## Centro del torso: a donde apunta el bot.
func body_center() -> Vector3:
	return position + Vector3.UP * (head_height - Balance.PLAYER.head_radius) * 0.5
