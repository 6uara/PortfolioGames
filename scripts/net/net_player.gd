class_name NetPlayer
extends CharacterBody3D
## Un jugador en red. La autoridad es siempre el anfitrión; el dueño solo manda
## `PlayerInput`. El jugador del anfitrión usa este mismo código, sin atajos.

## Primera vez que se simula un tick (nunca en re-simulaciones). Para cosas que no
## tocan la simulación: métricas, sonido, trazadoras.
signal ticked(tick: int)
signal shot_fired(tick: int, result: ShotResolver.Result, frame: InputFrame, origin: Vector3)
## Puede repetirse al re-simular: quien la use tiene que mirar `life`.
signal died(killer_id: int)

static var by_peer: Dictionary[int, NetPlayer] = {}

## Única propiedad que registra netfox. Ver PlayerState.
var packed_state: PackedFloat32Array:
	get:
		return PlayerState.encode(self)
	set(value):
		PlayerState.decode(self, value)

# --- Estado registrado (spec §4), junto con el de los nodos *Sim ---
var health: float = Balance.PLAYER.health
var look_yaw: float = 0.0
var look_pitch: float = 0.0
var dead_left: float = 0.0
## Impar mientras está muerto; cambia en cada muerte y en cada reaparición.
var life: int = 0
## Tick al que pertenece este estado. Distingue un estado recibido de uno repetido.
var state_tick: int = -1
## Hasta qué tick se aplicaron los eventos de `events`.
var events_tick: int = -1
## Última ronda que empezó este jugador. Ver RoundSchedule.
var round_id: int = -1
## Hasta qué tick no recibe desgaste, por haberle pegado a un rival.
var attrition_pause_end: int = -1

var peer_id: int = 1
var spawn_transform: Transform3D = Transform3D.IDENTITY
var events := TickEvents.new()
## Solo en partida. Sin `rounds` vale la prueba de red: reaparece solo.
var team: int = HitTarget.NO_TEAM
var rounds: RoundSchedule

@onready var input: PlayerInput = $PlayerInput
@onready var movement: MovementSim = $MovementSim
@onready var grapple: GrappleSim = $GrappleSim
@onready var weapon: WeaponSim = $WeaponSim
@onready var status: StatusSim = $StatusSim
@onready var target: HitTarget = $HitTarget
@onready var head_pivot: Node3D = $HeadPivot
@onready var camera: Camera3D = $HeadPivot/Camera3D
@onready var synchronizer: RollbackSynchronizer = $RollbackSynchronizer
@onready var interpolator: TickInterpolator = $TickInterpolator
@onready var remote_view: RemoteView = $RemoteView

var _snap_length: float = 0.0
var _is_local: bool = false


## Hay que llamarla antes de agregarlo al árbol: igual en todos los peers.
func setup(p_peer_id: int, p_spawn: Transform3D, weapon_id: int) -> void:
	peer_id = p_peer_id
	name = "Player%d" % peer_id
	spawn_transform = p_spawn
	transform = p_spawn
	look_yaw = p_spawn.basis.get_euler().y
	set_multiplayer_authority(1)
	var input_node: PlayerInput = get_node("PlayerInput")
	input_node.set_multiplayer_authority(peer_id)
	input_node.weapon_choice = weapon_id
	input_node.yaw = p_spawn.basis.get_euler().y
	var weapon_node: WeaponSim = get_node("WeaponSim")
	weapon_node.equip(weapon_id)
	var target_node: HitTarget = get_node("HitTarget")
	target_node.owner_id = peer_id


## Antes de agregarlo al árbol, solo en modo partida.
func join_match(p_team: int, p_rounds: RoundSchedule) -> void:
	team = p_team
	rounds = p_rounds
	(get_node("HitTarget") as HitTarget).team = p_team


func _enter_tree() -> void:
	by_peer[peer_id] = self


func _exit_tree() -> void:
	if by_peer.get(peer_id) == self:
		by_peer.erase(peer_id)


func _ready() -> void:
	_snap_length = floor_snap_length
	_is_local = input.is_multiplayer_authority()
	target.hit.connect(_on_hit)
	remote_view.setup(target.history, is_local(), 0 if peer_id == 1 else 1)
	interpolator.enabled = is_local()
	camera.current = is_local()
	# Las autoridades se pusieron antes de entrar al árbol; netfox las lee acá.
	synchronizer.process_settings()
	NetworkRollback.after_prepare_tick.connect(_record_received_state)


func is_local() -> bool:
	return _is_local


func is_alive() -> bool:
	return life % 2 == 0


func _process(_delta: float) -> void:
	head_pivot.position.y = movement.head_height
	if is_local():
		var look: Vector2 = input.live_look()
		camera.global_basis = Basis.from_euler(Vector3(look.y, look.x, 0.0))


func _rollback_tick(delta: float, tick: int, is_fresh: bool) -> void:
	simulate(input.to_frame(movement.prev_buttons), delta, tick, is_fresh)
	if multiplayer.is_server():
		target.history.record(make_sample())
	if is_fresh:
		ticked.emit(tick)


## Un tick completo. No sabe nada de la red: por eso se prueba sin conectar nada.
func simulate(frame: InputFrame, delta: float, tick: int, is_fresh: bool) -> void:
	var raw_buttons: int = frame.buttons
	var plan: RoundPlan = rounds.at(tick) if rounds != null else null
	_apply_look(frame.yaw, frame.pitch)
	if plan != null and plan.id != round_id:
		_enter_round(plan, tick)
	var killer_id: int = _apply_events(tick)
	if is_alive() and plan != null:
		_apply_environment(plan, delta, tick)
	if is_alive() and health <= 0.0:
		_die(killer_id)
	if plan != null and plan.is_prep(tick):
		frame.neutralize()
		_follow_weapon_choice()
	if is_alive():
		_tick_alive(frame, delta, tick, is_fresh)
	elif plan == null:
		_tick_dead(delta)
	else:
		velocity = Vector3.ZERO
	movement.prev_buttons = raw_buttons
	state_tick = tick + 1


func make_sample() -> PoseSample:
	var sample := PoseSample.new()
	sample.tick = state_tick
	sample.position = position
	sample.yaw = look_yaw
	sample.pitch = look_pitch
	sample.head_height = movement.head_height
	sample.life = life
	sample.alive = is_alive()
	sample.health = health
	sample.grappling = grapple.is_grappling
	sample.anchor = grapple.anchor
	sample.shot_count = weapon.shot_count
	return sample


func head_position() -> Vector3:
	return position + Vector3.UP * movement.head_height


func _tick_alive(frame: InputFrame, delta: float, tick: int, is_fresh: bool) -> void:
	_refresh_floor()
	movement.tick_timers(delta)
	grapple.tick_timers(delta)
	movement.speed_multiplier = status.speed_multiplier(tick)
	movement.excess_brake = Balance.SLOW.excess_brake_mps2
	if status.is_stunned(tick):
		frame.neutralize()
		movement.tick_stunned(delta)
	else:
		movement.tick(frame, delta)

	velocity *= NetworkTime.physics_factor
	move_and_slide()
	velocity /= NetworkTime.physics_factor

	movement.post_move(frame, delta)
	if weapon.tick(frame, delta) and is_fresh:
		_fire(frame, tick)


func _tick_dead(delta: float) -> void:
	velocity = Vector3.ZERO
	dead_left -= delta
	if dead_left > 0.0:
		return
	life += 1
	_spawn()


func _spawn() -> void:
	position = spawn_transform.origin
	velocity = Vector3.ZERO
	health = Balance.PLAYER.health
	dead_left = 0.0
	movement.reset_state()
	grapple.reset_state()
	status.reset_state()
	weapon.equip(_chosen_weapon())


## Ronda nueva: todos aparecen enteros. El que llega con la pelea empezada la mira.
func _enter_round(plan: RoundPlan, tick: int) -> void:
	round_id = plan.id
	attrition_pause_end = -1
	if tick < plan.live_tick:
		life += 2 if is_alive() else 1
		_spawn()
	elif is_alive():
		_die(0)


## En la preparación el cambio de arma es inmediato.
func _follow_weapon_choice() -> void:
	if weapon.weapon_id != _chosen_weapon():
		weapon.equip(_chosen_weapon())


func _chosen_weapon() -> int:
	return clampi(input.weapon_choice, 0, Balance.WEAPON_NAMES.size() - 1)


## Cierre y desgaste. El centro del mapa es el origen.
func _apply_environment(plan: RoundPlan, delta: float, tick: int) -> void:
	if not plan.is_live(tick):
		return
	var dps: float = MatchRules.environment_dps(plan.elapsed(tick),
		Vector2(position.x, position.z).length(), tick < attrition_pause_end, Balance.MATCH)
	health = maxf(health - dps * delta, 0.0)


func _die(killer_id: int) -> void:
	life += 1
	dead_left = Balance.PLAYER.respawn_time
	grapple.release(self, false)
	died.emit(killer_id)


func _apply_look(yaw: float, pitch: float) -> void:
	basis = Basis(Vector3.UP, yaw)
	look_yaw = yaw
	look_pitch = pitch


## Devuelve quién le bajó la vida a cero, o 0.
func _apply_events(tick: int) -> int:
	var killer_id: int = 0
	for event: TickEvents.Entry in events.due(events_tick, tick):
		match event.kind:
			TickEvents.Kind.DAMAGE:
				if is_alive() and _is_vulnerable(event.tick) and health > 0.0:
					health = maxf(health - event.value, 0.0)
					if health <= 0.0:
						killer_id = event.source
			TickEvents.Kind.STATUS:
				if is_alive():
					status.apply(int(event.value), event.tick)
			TickEvents.Kind.NUDGE:
				position.x += event.value
			TickEvents.Kind.HEAL:
				if is_alive():
					health = minf(health + event.value, Balance.PLAYER.health)
			TickEvents.Kind.REFUND:
				if is_alive():
					movement.refund_dash()
					grapple.cooldown_left = 0.0
			TickEvents.Kind.PAUSE:
				attrition_pause_end = maxi(attrition_pause_end, event.tick + int(event.value))
	events_tick = tick
	return killer_id


## Un disparo en viaje no puede matar a alguien que ya está en la ronda siguiente.
func _is_vulnerable(tick: int) -> bool:
	var plan: RoundPlan = rounds.at(tick) if rounds != null else null
	return plan == null or plan.is_live(tick)


## is_on_floor() es estado oculto de CharacterBody3D: al rebobinar queda viejo. Un
## movimiento nulo lo recalcula a partir de la posición. Sin snap, porque si no el
## primer tick de un salto volvería a pegarse al piso.
func _refresh_floor() -> void:
	var saved: Vector3 = velocity
	velocity = Vector3.ZERO
	floor_snap_length = 0.0
	move_and_slide()
	floor_snap_length = _snap_length
	velocity = saved


## Un disparo se resuelve una sola vez por tick, aunque el tick se re-simule.
func _fire(frame: InputFrame, tick: int) -> void:
	if not multiplayer.is_server() and not is_local():
		return
	var origin: Vector3 = head_position()
	var direction: Vector3 = HitMath.look_direction(frame.yaw, frame.pitch)
	var view_tick: float = ShotResolver.clamp_view_tick(frame.view_tick, tick)
	var result: ShotResolver.Result = ShotResolver.resolve(get_world_3d(), origin, direction,
		weapon.config(), view_tick, HitTarget.all(get_tree()), peer_id, team)
	if multiplayer.is_server() and result.target != null:
		result.target.hit.emit(tick, result.damage, peer_id)
	shot_fired.emit(tick, result, frame, origin)


## El daño entra en el tick siguiente al del disparo: la víctima pudo haberse
## simulado antes que el tirador en este mismo tick.
func _on_hit(tick: int, damage: float, shooter_id: int) -> void:
	events.add(tick + 1, TickEvents.Kind.DAMAGE, damage, shooter_id)


## En el invitado, el estado del rival llega por netfox y aparece al preparar el tick.
func _record_received_state(tick: int) -> void:
	events.trim(tick - NetworkRollback.history_limit * 2)
	if not multiplayer.is_server() and not is_local() and state_tick >= 0:
		target.history.record(make_sample())
