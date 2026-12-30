class_name BotInput
extends InputSource
## Reemplaza solo la lectura del teclado: usa el mismo PlayerInput y el mismo camino
## de red que una persona. El azar tiene semilla, así las corridas se repiten.

const KINDS: Array[String] = ["ground", "grapple", "strafe", "aim", "fight"]

## Circuito por piso, rampas, plataformas y escalones de la arena.
const _ROUTE: Array[Vector2] = [
	Vector2(24, 9), Vector2(3, 9), Vector2(3, 0), Vector2(-18, 0), Vector2(-26, 0),
	Vector2(-26, -9), Vector2(-8, -15), Vector2(8, -15), Vector2(-3, -8), Vector2(-3, 0),
	Vector2(18, 0), Vector2(26, 0), Vector2(24, -9), Vector2(3, -9), Vector2(-24, 9),
]
const _WAYPOINT_RADIUS: float = 2.0
const _TURN_SPEED: float = 9.0
const _GRAPPLE_MIN_DISTANCE: float = 7.0

## Error de puntería del bot que pelea: con mira perfecta las rondas duran un segundo.
const _FIGHT_AIM_ERROR: float = deg_to_rad(3.0)

var _player: NetPlayer
var _route: Array[Vector2] = []
var _rounds: RoundSchedule
var _aim_error: Vector2 = Vector2.ZERO
var _kind: String
var _aim_at_rival: bool
var _rng := RandomNumberGenerator.new()
var _ticks: int = 0
var _waypoint: int = 0
var _yaw: float = 0.0
var _pitch: float = 0.0
var _stuck_ticks: int = 0
var _last_position: Vector3 = Vector3.ZERO
var _side: float = 1.0
var _home: Vector3 = Vector3.ZERO
var _next_dash: int = 0
var _grapple_hold: int = 0
var _aim_settled: int = 0


func _init(player: NetPlayer, kind: String, random_seed: int, aim_at_rival: bool,
		route: PackedVector2Array = [], rounds: RoundSchedule = null) -> void:
	_player = player
	_kind = kind
	_aim_at_rival = aim_at_rival or kind == "fight"
	_rounds = rounds
	_route.assign(_ROUTE if route.is_empty() else Array(route))
	_rng.seed = random_seed
	_home = player.spawn_transform.origin
	_yaw = player.spawn_transform.basis.get_euler().y
	_waypoint = 0 if _home.x > 0.0 else _route.size() - 1
	if not route.is_empty():
		_waypoint = _rng.randi_range(0, _route.size() - 1)


func gather(input: PlayerInput) -> void:
	_ticks += 1
	input.move = Vector2.ZERO
	input.buttons = 0
	match _kind:
		"ground":
			_ground(input)
		"grapple":
			_grapple(input)
		"strafe":
			_strafe(input)
		"aim":
			_aim(input)
		"fight":
			_fight(input)
	input.yaw = _yaw
	input.pitch = _pitch


# --- Rutinas ---

## Correr, slide, salto, dash y cambio de dirección, en un ciclo de 3 segundos.
func _ground(input: PlayerInput) -> void:
	_follow_route(input)
	var phase: int = _ticks % 180
	if phase >= 40 and phase < 85:
		input.buttons |= InputFrame.CROUCH
	if (phase >= 70 and phase < 90) or (phase >= 150 and phase < 153):
		input.buttons |= InputFrame.JUMP
	if phase == 110 or (phase == 130 and _rng.randf() < 0.5):
		input.buttons |= InputFrame.DASH
	if phase >= 120 and phase < 135:
		input.move.x = 1.0 if (_ticks / 180) % 2 == 0 else -1.0
	_unstick(input)


## Buscar ancla, engancharse, soltar a mitad de camino y salir con un dash.
func _grapple(input: PlayerInput) -> void:
	if _player.grapple.is_grappling:
		_grapple_hold -= 1
		if _grapple_hold > 0:
			input.buttons |= InputFrame.GRAPPLE
		else:
			_next_dash = _ticks + 6
		return
	if _ticks == _next_dash:
		input.buttons |= InputFrame.DASH
	if _player.is_alive() and _player.grapple.cooldown_left <= 0.0:
		var anchor: Vector3 = _find_anchor()
		if anchor != Vector3.INF:
			_look_at(anchor)
			_aim_settled += 1
			# El botón se aprieta con la mira ya puesta: tiene que ser un apretón nuevo.
			if _aim_settled % 4 == 0:
				input.buttons |= InputFrame.GRAPPLE
				_grapple_hold = _rng.randi_range(20, 55)
			return
	_aim_settled = 0
	_pitch = 0.0
	_ground(input)


## Ir y venir de costado mirando al rival, con dashes al azar.
func _strafe(input: PlayerInput) -> void:
	_face_across()
	if (_player.position.z - _home.z) * _side > 4.0:
		_side = -_side
	input.move = _local_move(Vector3(0.0, 0.0, _side))
	if _ticks >= _next_dash:
		_next_dash = _ticks + _rng.randi_range(90, 300)
		input.buttons |= InputFrame.DASH


## Apuntar al centro del rival como se ve en pantalla y disparar.
func _aim(input: PlayerInput) -> void:
	if (_player.position.z - _home.z) * _side > 1.5:
		_side = -_side
	var pose: PoseSample = _visible_target()
	if pose == null:
		_face_across()
		return
	_look_at(pose.body_center())
	input.move = _local_move(Vector3(0.0, 0.0, _side))
	# El rifle mantiene; la pistola necesita un apretón nuevo por disparo.
	if _player.weapon.config().automatic or _ticks % 4 < 2:
		input.buttons |= InputFrame.FIRE


## Recorre el mapa y le dispara al rival que ve. Prueba las reglas de la partida de
## punta a punta; no pretende jugar bien.
func _fight(input: PlayerInput) -> void:
	var plan: RoundPlan = _rounds.at(NetworkTime.tick) if _rounds != null else null
	var pose: PoseSample = _visible_target()
	if pose == null:
		_pitch = 0.0
		if plan != null and plan.elapsed(NetworkTime.tick) > MatchRules.reveal_time(Balance.MATCH):
			_walk_to(input, Vector2.ZERO)
			_unstick(input)
		else:
			_ground(input)
		return
	if _ticks % 20 == 0:
		_aim_error = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) \
			* _FIGHT_AIM_ERROR
		_side = 1.0 if _rng.randf() < 0.5 else -1.0
	_look_at(pose.body_center())
	_yaw += _aim_error.x
	_pitch += _aim_error.y
	input.move = Vector2(_side, -0.5)
	if _player.weapon.config().automatic or _ticks % 4 < 2:
		input.buttons |= InputFrame.FIRE


# --- Auxiliares ---

func _follow_route(input: PlayerInput) -> void:
	var goal: Vector2 = _route[_waypoint]
	var here := Vector2(_player.position.x, _player.position.z)
	if here.distance_to(goal) < _WAYPOINT_RADIUS:
		_waypoint = (_waypoint + 1) % _route.size()
		goal = _route[_waypoint]
	_walk_to(input, goal)


func _walk_to(input: PlayerInput, goal: Vector2) -> void:
	var wanted: Vector2 = Vector2(_player.position.x, _player.position.z).direction_to(goal)
	_yaw = rotate_toward(_yaw, atan2(-wanted.x, -wanted.y), _TURN_SPEED * NetworkTime.ticktime)
	input.move = Vector2(0.0, -1.0)


## Si no avanza (un borde, un escalón), salta: mantener salto hace mantle.
func _unstick(input: PlayerInput) -> void:
	if _player.position.distance_to(_last_position) < 0.03:
		_stuck_ticks += 1
	else:
		_stuck_ticks = maxi(_stuck_ticks - 1, 0)
	_last_position = _player.position
	if _stuck_ticks > 8:
		input.buttons |= InputFrame.JUMP
	if _stuck_ticks > 90:
		_stuck_ticks = 0
		_waypoint = (_waypoint + 1) % _route.size()


func _find_anchor() -> Vector3:
	var origin: Vector3 = _player.head_position()
	var options: Array[Vector3] = []
	for node: Node in _player.get_tree().get_nodes_in_group(&"grapple_anchors"):
		var point: Vector3 = (node as Node3D).global_position
		var distance: float = origin.distance_to(point)
		if distance < _GRAPPLE_MIN_DISTANCE or distance > Balance.GRAPPLE.max_range - 1.0:
			continue
		if not GrappleSim.find_anchor(_player.get_world_3d(), origin,
				origin.direction_to(point)).is_empty():
			options.append(point)
	if options.is_empty():
		return Vector3.INF
	# Mientras apunta no cambia de idea: elige siempre la más cercana.
	options.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return origin.distance_squared_to(a) < origin.distance_squared_to(b))
	return options[0]


func _visible_target() -> PoseSample:
	if RenderClock.current == null:
		return null
	for target: HitTarget in HitTarget.all(_player.get_tree()):
		if target.owner_id == _player.peer_id or target.is_ally_of(_player.team) \
				or (target.owner_id != 0) != _aim_at_rival:
			continue
		var pose: PoseSample = target.history.sample_at(RenderClock.current.render_tick)
		if pose != null and pose.alive and (_kind != "fight" or _sees(pose.body_center())):
			return pose
	return null


func _sees(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		_player.head_position(), point, Balance.LAYER_WORLD)
	return _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _look_at(point: Vector3) -> void:
	var direction: Vector3 = _player.head_position().direction_to(point)
	_yaw = atan2(-direction.x, -direction.z)
	_pitch = asin(clampf(direction.y, -1.0, 1.0))


func _face_across() -> void:
	_yaw = _player.spawn_transform.basis.get_euler().y
	_pitch = 0.0


func _local_move(world_direction: Vector3) -> Vector2:
	var local: Vector3 = world_direction.rotated(Vector3.UP, -_yaw)
	return Vector2(local.x, local.z)
