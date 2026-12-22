class_name WeaponSim
extends Node
## Cadencia, cargador y recarga. Dice cuándo sale un disparo; dónde pega lo
## resuelve ShotResolver.

# --- Estado registrado (spec §4) ---
var weapon_id: int = Balance.WEAPON_RIFLE
var fire_cooldown_left: float = 0.0
var reload_left: float = 0.0
var ammo: int = 0
## Solo para mostrar los disparos del rival: cuenta cuántos hizo.
var shot_count: int = 0


func equip(id: int) -> void:
	weapon_id = id
	fire_cooldown_left = 0.0
	reload_left = 0.0
	ammo = config().magazine_size


func config() -> WeaponConfig:
	return Balance.weapon(weapon_id)


## Devuelve true si en este tick sale un disparo.
func tick(input: InputFrame, delta: float) -> bool:
	# El sobrante negativo se conserva mientras se dispara: 9 por segundo no es
	# un número entero de ticks. Nunca se acumula más de un tick.
	fire_cooldown_left = maxf(fire_cooldown_left - delta, -delta)

	if reload_left > 0.0:
		reload_left = maxf(reload_left - delta, 0.0)
		if reload_left > 0.0:
			return false
		ammo = config().magazine_size

	var wants_reload: bool = input.pressed(InputFrame.RELOAD) and ammo < config().magazine_size
	if wants_reload or ammo <= 0:
		reload_left = config().reload_time
		return false

	var trigger: bool = input.held(InputFrame.FIRE) if config().automatic \
		else input.pressed(InputFrame.FIRE)
	if not trigger or fire_cooldown_left > 0.0:
		return false
	fire_cooldown_left += 1.0 / config().fire_rate
	ammo -= 1
	shot_count += 1
	return true
