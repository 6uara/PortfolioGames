class_name PlayerState
extends RefCounted
## Todo el estado registrado de un jugador (spec §4), en un solo paquete por tick.
##
## Por qué no una propiedad de netfox por variable: con 8 jugadores el costo del
## anfitrión crece con propiedades x jugadores x peers x ticks re-simulados, y se
## iba muy por encima del presupuesto. Además netfox manda solo las propiedades que
## cambiaron: una que el invitado predijo mal y en el anfitrión no cambió quedaba mal
## hasta el próximo estado completo. En un paquete, el estado llega entero o no llega.
##
## Es un valor: cada lectura arma un array nuevo. Si una variable influye en el tick
## siguiente, va en las dos funciones de abajo y en el mismo orden.
## Los enteros entran exactos en un float de 32 bits hasta 16 millones (77 horas).

const SIZE: int = 43


static func encode(player: NetPlayer) -> PackedFloat32Array:
	var movement: MovementSim = player.movement
	var grapple: GrappleSim = player.grapple
	var weapon: WeaponSim = player.weapon
	var status: StatusSim = player.status
	var position: Vector3 = player.position
	var velocity: Vector3 = player.velocity
	var dash: Vector3 = movement.dash_direction
	var anchor: Vector3 = grapple.anchor
	return PackedFloat32Array([
		position.x, position.y, position.z,
		velocity.x, velocity.y, velocity.z,
		player.look_yaw, player.look_pitch,
		player.health, player.dead_left, player.life, player.state_tick, player.events_tick,
		movement.state, movement.dash_time_left, dash.x, dash.y, dash.z,
		float(movement.slide_boost_spent), movement.coyote_left, movement.jump_buffer_left,
		movement.prev_buttons, movement.head_height, float(movement.head_lowered),
		movement.dash_recharge_0, movement.dash_recharge_1,
		float(grapple.is_grappling), anchor.x, anchor.y, anchor.z,
		grapple.cooldown_left, grapple.flight_time,
		weapon.weapon_id, weapon.fire_cooldown_left, weapon.reload_left, weapon.ammo,
		weapon.shot_count,
		status.slow_start_tick, status.slow_end_tick, status.stun_start_tick, status.stun_end_tick,
		player.round_id, player.attrition_pause_end,
	])


static func decode(player: NetPlayer, data: PackedFloat32Array) -> void:
	if data.size() != SIZE:
		push_error("Estado de jugador con tamaño inesperado: %d" % data.size())
		return
	player.look_yaw = data[6]
	player.look_pitch = data[7]
	player.transform = Transform3D(Basis(Vector3.UP, data[6]), Vector3(data[0], data[1], data[2]))
	player.velocity = Vector3(data[3], data[4], data[5])
	player.health = data[8]
	player.dead_left = data[9]
	player.life = int(data[10])
	player.state_tick = int(data[11])
	player.events_tick = int(data[12])

	var movement: MovementSim = player.movement
	movement.state = int(data[13])
	movement.dash_time_left = data[14]
	movement.dash_direction = Vector3(data[15], data[16], data[17])
	movement.slide_boost_spent = data[18] != 0.0
	movement.coyote_left = data[19]
	movement.jump_buffer_left = data[20]
	movement.prev_buttons = int(data[21])
	movement.head_height = data[22]
	movement.head_lowered = data[23] != 0.0
	movement.dash_recharge_0 = data[24]
	movement.dash_recharge_1 = data[25]

	var grapple: GrappleSim = player.grapple
	grapple.is_grappling = data[26] != 0.0
	grapple.anchor = Vector3(data[27], data[28], data[29])
	grapple.cooldown_left = data[30]
	grapple.flight_time = data[31]

	var weapon: WeaponSim = player.weapon
	weapon.weapon_id = int(data[32])
	weapon.fire_cooldown_left = data[33]
	weapon.reload_left = data[34]
	weapon.ammo = int(data[35])
	weapon.shot_count = int(data[36])

	var status: StatusSim = player.status
	status.slow_start_tick = int(data[37])
	status.slow_end_tick = int(data[38])
	status.stun_start_tick = int(data[39])
	status.stun_end_tick = int(data[40])

	player.round_id = int(data[41])
	player.attrition_pause_end = int(data[42])
