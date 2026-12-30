class_name RemoteView
extends Node3D
## Lo que se ve del rival: una pose del pasado, interpolada. Nunca predice.
## Para el jugador propio solo dibuja la cuerda del gancho.

const _FLASH_SECONDS: float = 0.05
const _BODY_COLORS: Array[Color] = [Color(0.35, 0.65, 1.0), Color(1.0, 0.45, 0.35)]

const _REVEALED_COLOR: Color = Color(1.0, 0.25, 0.15, 0.55)

var _history: StateHistory
var _is_own: bool = false
var _shown_shots: int = -1
var _flash_left: float = 0.0
var _material := StandardMaterial3D.new()

@onready var _body: MeshInstance3D = $Body
@onready var _head: Node3D = $Head
@onready var _hand: Marker3D = $Head/Hand
@onready var _flash: MeshInstance3D = $Head/Hand/Flash
@onready var _rope: MeshInstance3D = $Rope


func setup(history: StateHistory, is_own: bool, color_index: int) -> void:
	_history = history
	_is_own = is_own
	_body.visible = not is_own
	($Head/Mesh as MeshInstance3D).visible = not is_own
	_flash.visible = false
	_rope.visible = false
	_material.albedo_color = _BODY_COLORS[color_index % _BODY_COLORS.size()]
	_body.material_override = _material


## En partida: azul compañero, rojo rival. `revealed` lo muestra a través de las paredes.
func set_relation(ally: bool, revealed: bool) -> void:
	_material.albedo_color = _BODY_COLORS[0 if ally else 1]
	if revealed == (_body.material_overlay != null):
		return
	var silhouette: StandardMaterial3D = null
	if revealed:
		silhouette = StandardMaterial3D.new()
		silhouette.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		silhouette.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		silhouette.no_depth_test = true
		silhouette.albedo_color = _REVEALED_COLOR
	_body.material_overlay = silhouette
	($Head/Mesh as MeshInstance3D).material_overlay = silhouette


func _process(delta: float) -> void:
	var pose: PoseSample = _current_pose()
	if pose == null:
		visible = false
		return
	visible = pose.alive
	global_position = pose.position
	rotation = Vector3(0.0, pose.yaw, 0.0)
	_head.position.y = pose.head_height
	_head.rotation.x = pose.pitch
	var top: float = pose.head_height - Balance.PLAYER.head_radius
	_body.position.y = top * 0.5
	_body.scale.y = top / (_body.mesh as CapsuleMesh).height
	_update_flash(pose, delta)
	_update_rope(pose)


func _current_pose() -> PoseSample:
	if _history == null:
		return null
	if _is_own:
		return (get_parent() as NetPlayer).make_sample()
	return _history.sample_at(RenderClock.current.render_tick) if RenderClock.current != null \
		else null


func _update_flash(pose: PoseSample, delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _shown_shots >= 0 and pose.shot_count > _shown_shots:
		_flash_left = _FLASH_SECONDS
	_shown_shots = pose.shot_count
	_flash.visible = _flash_left > 0.0


## La cuerda sale de la mano y termina exacto en el ancla.
func _update_rope(pose: PoseSample) -> void:
	_rope.visible = pose.grappling
	if not pose.grappling:
		return
	var from: Vector3 = _hand.global_position
	var length: float = from.distance_to(pose.anchor)
	if length < 0.01:
		return
	var along: Vector3 = (pose.anchor - from) / length
	var side: Vector3 = along.cross(Vector3.UP if absf(along.y) < 0.99 else Vector3.RIGHT).normalized()
	_rope.global_transform = Transform3D(
		Basis(side, along * length, side.cross(along)), (from + pose.anchor) * 0.5)
