class_name MovementSim
extends Node
## Movimiento de Mayhem portado para rollback: misma máquina de estados y mismo
## orden, pero recibe la entrada, no lee relojes y todo su estado es por valor.
##
## Leyes de diseño (no "arreglar"): en el aire no hay freno, aterrizar no cuesta
## velocidad y volver a slide al aterrizar no da boost.

enum State { GROUNDED, AIRBORNE, SLIDING, DASHING, GRAPPLING }

@export var body: CharacterBody3D
@export var grapple: GrappleSim

# --- Estado registrado (spec §4) ---
var state: int = State.AIRBORNE
var dash_time_left: float = 0.0
var dash_direction: Vector3 = Vector3.ZERO
var slide_boost_spent: bool = false
var coyote_left: float = 0.0
var jump_buffer_left: float = 0.0
var prev_buttons: int = 0
var head_height: float = Balance.MOVEMENT.head_rest_height
## Mayhem deja la cámara baja si el slide termina en el aire; por eso no alcanza
## con mirar `state`.
var head_lowered: bool = false
var dash_recharge_0: float = 0.0
var dash_recharge_1: float = 0.0

## Lo escribe el jugador en cada tick a partir de StatusSim; no es estado.
var speed_multiplier: float = 1.0
var excess_brake: float = 0.0

var _config: MovementConfig = Balance.MOVEMENT
## Piso al empezar el tick. Solo vive dentro del tick.
var _on_floor: bool = false


## Pone todo el estado en su valor inicial (aparición y reaparición).
func reset_state() -> void:
	state = State.AIRBORNE
	dash_time_left = 0.0
	dash_direction = Vector3.ZERO
	slide_boost_spent = false
	coyote_left = 0.0
	jump_buffer_left = 0.0
	head_height = _config.head_rest_height
	head_lowered = false
	dash_recharge_0 = 0.0
	dash_recharge_1 = 0.0


func tick_timers(delta: float) -> void:
	dash_recharge_0 = DashCharges.tick(dash_recharge_0, delta)
	dash_recharge_1 = DashCharges.tick(dash_recharge_1, delta)


func refund_dash() -> void:
	match DashCharges.to_refund(dash_recharge_0, dash_recharge_1):
		0: dash_recharge_0 = 0.0
		1: dash_recharge_1 = 0.0


func dash_charges_available() -> int:
	return DashCharges.available(dash_recharge_0, dash_recharge_1)


## Primera mitad del tick: decide la velocidad. Después va move_and_slide().
func tick(input: InputFrame, delta: float) -> void:
	_on_floor = body.is_on_floor()

	if input.pressed(InputFrame.JUMP):
		jump_buffer_left = _config.jump_buffer_time
	jump_buffer_left = maxf(jump_buffer_left - delta, 0.0)

	var speed_before: float = _horizontal().length()
	var wish: Vector3 = input.wish_direction()
	_handle_actions(input, wish)

	match state:
		State.GROUNDED:
			_tick_grounded(input, wish, _speed_cap(speed_before, delta), delta)
		State.AIRBORNE:
			_tick_airborne(input, wish, _speed_cap(speed_before, delta), delta)
		State.SLIDING:
			_tick_sliding(input, wish, delta)
		State.DASHING:
			_tick_dashing(input, delta)
		State.GRAPPLING:
			_tick_grappling(input, delta)

	if speed_multiplier < 1.0 and state != State.DASHING and state != State.GRAPPLING:
		_set_horizontal(_horizontal().limit_length(_speed_cap(speed_before, delta)))


## Primera mitad del tick mientras dura el aturdimiento: solo inercia y gravedad.
func tick_stunned(delta: float) -> void:
	_on_floor = body.is_on_floor()
	interrupt()
	if state == State.SLIDING:
		_stand_up()
	jump_buffer_left = 0.0
	_apply_gravity(delta)


## Segunda mitad: lo que depende de dónde quedó el cuerpo.
func post_move(input: InputFrame, delta: float) -> void:
	var on_floor: bool = body.is_on_floor()

	# Subiendo no se renueva el coyote: en el tick del salto el cuerpo todavía
	# puede tocar el piso y eso regalaría un segundo salto.
	if on_floor and body.velocity.y <= 0.0:
		coyote_left = _config.coyote_time
	else:
		coyote_left = maxf(coyote_left - delta, 0.0)

	if state == State.DASHING and _hit_wall_head_on():
		_end_dash(input, body.velocity)
	elif state == State.GROUNDED and not on_floor:
		state = State.AIRBORNE
	elif state == State.AIRBORNE and on_floor:
		if input.held(InputFrame.CROUCH) and _horizontal().length() >= _config.slide_min_speed:
			_enter_slide(false)
		else:
			_stand_up()
	elif state == State.SLIDING and not on_floor:
		state = State.AIRBORNE

	_tick_head(delta)


## Corta dash y gancho sin frenar: el aturdimiento conserva la inercia.
func interrupt() -> void:
	if state == State.GRAPPLING:
		grapple.release(body, false)
		state = _fallback_state()
	elif state == State.DASHING:
		dash_time_left = 0.0
		state = _fallback_state()


# --- Estados ---

func _tick_grounded(input: InputFrame, wish: Vector3, max_speed: float, delta: float) -> void:
	_apply_gravity(delta)
	var horizontal: Vector3 = _horizontal()
	if wish != Vector3.ZERO:
		horizontal = horizontal.move_toward(wish * max_speed, _config.acceleration * delta)
	else:
		horizontal = horizontal.move_toward(Vector3.ZERO, _config.friction * delta)
	_set_horizontal(horizontal)
	if _consume_jump(input):
		_jump()


func _tick_airborne(input: InputFrame, wish: Vector3, max_speed: float, delta: float) -> void:
	_apply_gravity(delta)
	if _consume_jump(input):
		_jump()
		return
	if input.released(InputFrame.JUMP) and body.velocity.y > 0.0:
		body.velocity.y *= _config.jump_cut_multiplier
	if input.held(InputFrame.JUMP) and wish != Vector3.ZERO:
		_try_mantle(wish)
	# Solo gira: el control aéreo nunca acelera por encima de la velocidad actual.
	if wish != Vector3.ZERO:
		var horizontal: Vector3 = _horizontal()
		var limit: float = maxf(horizontal.length(), max_speed)
		_set_horizontal((horizontal + wish * _config.air_control * delta).limit_length(limit))


func _tick_sliding(input: InputFrame, wish: Vector3, delta: float) -> void:
	_apply_gravity(delta)
	var horizontal: Vector3 = _horizontal()

	var normal: Vector3 = body.get_floor_normal()
	var slope: Vector3 = Vector3.DOWN - normal * Vector3.DOWN.dot(normal)
	if slope.length_squared() > 0.0001:
		horizontal += slope * _config.gravity * _config.slope_accel_scale * delta

	if wish != Vector3.ZERO:
		var side: float = signf(wish.cross(horizontal.normalized()).y)
		horizontal = horizontal.rotated(Vector3.UP, -side * _config.slide_turn_rate * delta)

	horizontal = horizontal.move_toward(Vector3.ZERO, _config.slide_friction * delta)
	_set_horizontal(horizontal)

	if _consume_jump(input):
		_jump()
	elif not input.held(InputFrame.CROUCH) or horizontal.length() < _config.slide_min_speed:
		_stand_up()


func _tick_dashing(input: InputFrame, delta: float) -> void:
	dash_time_left -= delta
	body.velocity = dash_direction * _config.dash_speed
	if dash_time_left <= 0.0:
		_end_dash(input, body.velocity)


func _tick_grappling(input: InputFrame, delta: float) -> void:
	if grapple.should_release(body):
		grapple.release(body, true)
		state = _fallback_state()
		return
	body.velocity = grapple.pull_velocity(body, delta)
	if not input.held(InputFrame.GRAPPLE) or input.pressed(InputFrame.JUMP):
		grapple.release(body, true)
		state = _fallback_state()


# --- Transiciones ---

func _handle_actions(input: InputFrame, wish: Vector3) -> void:
	if state == State.DASHING or state == State.GRAPPLING:
		return
	if input.pressed(InputFrame.DASH):
		_try_dash(wish, input.yaw)
	elif input.pressed(InputFrame.GRAPPLE) \
			and grapple.try_fire(body, head_height, input.yaw, input.pitch):
		state = State.GRAPPLING
	elif input.pressed(InputFrame.CROUCH) and state == State.GROUNDED:
		_enter_slide(true)


func _try_dash(wish: Vector3, yaw: float) -> void:
	if dash_recharge_0 <= 0.0:
		dash_recharge_0 = _config.dash_cooldown
	elif dash_recharge_1 <= 0.0:
		dash_recharge_1 = _config.dash_cooldown
	else:
		return
	dash_direction = wish if wish != Vector3.ZERO else Vector3.FORWARD.rotated(Vector3.UP, yaw)
	dash_time_left = _config.dash_duration
	state = State.DASHING


## A diferencia de Mayhem, chocar de frente también termina el dash.
func _end_dash(input: InputFrame, exit_velocity: Vector3) -> void:
	dash_time_left = 0.0
	var exit_speed: float = _config.dash_speed * _config.dash_exit_speed_fraction
	_set_horizontal(Vector3(exit_velocity.x, 0.0, exit_velocity.z).limit_length(exit_speed))
	body.velocity.y = 0.0
	head_lowered = input.held(InputFrame.CROUCH) and body.is_on_floor() \
		and _horizontal().length() >= _config.slide_min_speed
	state = State.SLIDING if head_lowered else _fallback_state()


func _enter_slide(with_boost: bool) -> void:
	var horizontal: Vector3 = _horizontal()
	if horizontal.length() < _config.slide_min_speed:
		return
	if with_boost and not slide_boost_spent:
		_set_horizontal(horizontal + horizontal.normalized() * _config.slide_boost)
		slide_boost_spent = true
	head_lowered = true
	state = State.SLIDING


func _stand_up() -> void:
	state = State.GROUNDED
	slide_boost_spent = false
	head_lowered = false


## Tres formas de saltar: mantener (auto-bhop), buffer y coyote.
func _consume_jump(input: InputFrame) -> bool:
	if not _on_floor and coyote_left <= 0.0:
		return false
	if not input.held(InputFrame.JUMP) and jump_buffer_left <= 0.0:
		return false
	jump_buffer_left = 0.0
	coyote_left = 0.0
	return true


func _jump() -> void:
	body.velocity.y = _config.jump_velocity
	state = State.AIRBORNE
	head_lowered = false


## Pared a la altura del pecho con espacio libre arriba: es un borde.
func _try_mantle(wish: Vector3) -> void:
	if body.velocity.y > _config.mantle_max_rise_speed:
		return
	if not _world_ray(_config.mantle_chest_height, wish):
		return
	if _world_ray(_config.mantle_clear_height, wish):
		return
	body.velocity.y = _config.mantle_boost


# --- Auxiliares ---

func _world_ray(height: float, direction: Vector3) -> bool:
	var from: Vector3 = body.global_position + Vector3.UP * height
	var query := PhysicsRayQueryParameters3D.create(
		from, from + direction * _config.mantle_reach, Balance.LAYER_WORLD)
	return not body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _hit_wall_head_on() -> bool:
	return body.is_on_wall() \
		and body.get_wall_normal().dot(dash_direction) < -_config.dash_wall_stop_dot


## Velocidad máxima de este tick. Con Lento, el exceso baja de a poco.
func _speed_cap(current_speed: float, delta: float) -> float:
	var cap: float = _config.base_move_speed * speed_multiplier
	if speed_multiplier < 1.0:
		return maxf(cap, current_speed - excess_brake * delta)
	return cap


## La altura de la cabeza es estado simulado: de ahí salen los disparos y el gancho.
func _tick_head(delta: float) -> void:
	var drop: float = _config.slide_head_drop if head_lowered else 0.0
	var target: float = _config.head_rest_height - drop
	var step: float = _config.slide_head_drop / _config.head_height_time * delta
	head_height = move_toward(head_height, target, step)


func _fallback_state() -> int:
	return State.GROUNDED if body.is_on_floor() else State.AIRBORNE


func _apply_gravity(delta: float) -> void:
	if _on_floor:
		return
	var multiplier: float = 1.0 if body.velocity.y > 0.0 else _config.fall_gravity_scale
	body.velocity.y -= _config.gravity * multiplier * delta


func _horizontal() -> Vector3:
	return Vector3(body.velocity.x, 0.0, body.velocity.z)


func _set_horizontal(horizontal: Vector3) -> void:
	body.velocity.x = horizontal.x
	body.velocity.z = horizontal.z
