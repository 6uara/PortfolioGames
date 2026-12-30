class_name Hud
extends Control
## Mira, vida, balas, cargas y gancho. El marcador de impacto espera al servidor.

const _MARKER_SECONDS: float = 0.15
const _TRACER_SECONDS: float = 0.06

@export var session: Session

var _player: NetPlayer
var _marker_left: float = 0.0
var _marker_color: Color = Color.WHITE

@onready var _stats: Label = $Stats
@onready var _crosshair: Control = $Crosshair
@onready var _message: Label = $Message
@onready var _tracers: Node3D = $Tracers


func _ready() -> void:
	_crosshair.draw.connect(_draw_crosshair)
	session.player_added.connect(_on_player_added)
	session.shot_confirmed.connect(_on_shot_confirmed)


func _process(delta: float) -> void:
	_marker_left = maxf(_marker_left - delta, 0.0)
	_crosshair.queue_redraw()
	if not is_instance_valid(_player):
		_stats.text = ""
		_message.text = ""
		return
	var weapon: WeaponSim = _player.weapon
	var ammo: String = "recargando" if weapon.reload_left > 0.0 \
		else "%d / %d" % [weapon.ammo, weapon.config().magazine_size]
	var hook: float = _player.grapple.cooldown_left
	_stats.text = "Vida %d\n%s  %s\nDash %d   Gancho %s\n%.1f m/s" % [
		ceili(_player.health),
		"Rifle" if weapon.weapon_id == Balance.WEAPON_RIFLE else "Pistola", ammo,
		_player.movement.dash_charges_available(),
		"listo" if hook <= 0.0 else "%.1f s" % hook,
		Vector2(_player.velocity.x, _player.velocity.z).length()]
	_message.text = _status_text()


func _status_text() -> String:
	if not _player.is_alive():
		return "Te eliminaron. Próxima arma: %s     1: rifle   2: pistola" % (
			"rifle" if _player.input.weapon_choice == Balance.WEAPON_RIFLE else "pistola")
	if _player.status.is_stunned(NetworkTime.tick):
		return "ATURDIDO"
	if _player.status.is_slowed(NetworkTime.tick):
		return "LENTO"
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return "Hacé clic para moverte"
	return ""


func _on_player_added(player: NetPlayer) -> void:
	if player.is_local():
		_player = player
		player.shot_fired.connect(_on_own_shot)


func _on_shot_confirmed(_tick: int, zone: StringName, _damage: float) -> void:
	if zone == HitMath.ZONE_NONE:
		return
	_marker_left = _MARKER_SECONDS
	_marker_color = Color(1.0, 0.3, 0.2) if zone == HitMath.ZONE_HEAD else Color.WHITE


## La trazadora es inmediata: solo muestra que disparaste, no que pegaste.
func _on_own_shot(_tick: int, result: ShotResolver.Result, _frame: InputFrame,
		origin: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var from: Vector3 = origin + _player.camera.global_basis * Vector3(0.25, -0.2, -0.5)
	var length: float = from.distance_to(result.end_point)
	if length < 0.1:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.02, 0.02, length)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.9, 0.5)
	mesh.material = material
	var tracer := MeshInstance3D.new()
	tracer.mesh = mesh
	_tracers.add_child(tracer)
	tracer.look_at_from_position((from + result.end_point) * 0.5, result.end_point,
		Vector3.UP if absf(from.direction_to(result.end_point).y) < 0.99 else Vector3.RIGHT)
	get_tree().create_timer(_TRACER_SECONDS).timeout.connect(tracer.queue_free)


func _draw_crosshair() -> void:
	if not is_instance_valid(_player) or not _player.is_alive():
		return
	var can_hook: bool = _player.grapple.cooldown_left <= 0.0 and _looking_at_anchor()
	var color: Color = Color(1.0, 0.6, 0.15) if can_hook else Color(1, 1, 1, 0.85)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_crosshair.draw_line(direction * 4.0, direction * 10.0, color, 2.0)
	if can_hook:
		_crosshair.draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, color, 2.0)
	if _marker_left > 0.0:
		for direction: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_crosshair.draw_line(direction * 7.0, direction * 14.0, _marker_color, 2.5)


func _looking_at_anchor() -> bool:
	var camera: Camera3D = _player.camera
	return not GrappleSim.find_anchor(_player.get_world_3d(), camera.global_position,
		-camera.global_basis.z).is_empty()
