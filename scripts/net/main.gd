class_name Main
extends Node
## Punto de entrada: lee los argumentos y une pantalla, sesión, bots y medición.

## Cuánto se mide el ping real de Steam antes de sumarle demora artificial.
const _PING_SAMPLE_S: float = 5.0
## El anfitrión corta después que el invitado, para no cerrarle la corrida.
const _HOST_EXTRA_S: float = 4.0
const _HEADLESS_FPS: int = 240
## Una corrida automática que no arranca (falta alguien) no puede quedar colgada.
const _START_TIMEOUT_S: float = 30.0
## Por Steam alguien tiene que pasar el ID de la sala a mano.
const _STEAM_START_TIMEOUT_S: float = 600.0

var _options: LaunchOptions
var _proxy: LagProxy
var _elapsed: float = 0.0
var _waited: float = 0.0
var _debuff_left: float = 0.0
var _next_debuff: int = 0
var _injected: bool = false
var _measuring: bool = false

@onready var _session: Session = $Session
@onready var _director: MatchDirector = $MatchDirector
@onready var _metrics: NetMetrics = $NetMetrics
@onready var _screen: StartScreen = $UI/StartScreen
@onready var _hud: Hud = $UI/Hud
@onready var _room: PanelContainer = $UI/Room
@onready var _room_label: Label = $UI/Room/Row/Label
@onready var _invite: Button = $UI/Room/Row/Invite
@onready var _copy: Button = $UI/Room/Row/Copy


func _ready() -> void:
	_options = LaunchOptions.from_cmdline()
	if not _options.errors.is_empty():
		for error: String in _options.errors:
			printerr(error)
		get_tree().quit(2)
		return
	if DisplayServer.get_name() == "headless":
		Engine.max_fps = _HEADLESS_FPS
	if _options.proxy:
		_run_proxy()
		return
	_session.ended.connect(_on_session_ended)
	_session.status_changed.connect(_on_status)
	_session.player_added.connect(_on_player_added)
	_director.round_decided.connect(_on_round_decided)
	_screen.start_requested.connect(_start)
	_invite.pressed.connect(func() -> void: _session.transport.open_invite())
	_copy.pressed.connect(_copy_lobby_id)
	_hud.visible = false
	_room.visible = false
	if _options.wants_game():
		_start(_options)


func _unhandled_input(event: InputEvent) -> void:
	var player: NetPlayer = _session.local_player() if _session.is_running else null
	if player == null:
		return
	if event.is_action_pressed(&"start_match") and multiplayer.is_server():
		_director.request_start()
	elif event.is_action_pressed(&"release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var human := player.input.source as HumanInput
		if human != null:
			human.handle_mouse(event as InputEventMouseMotion)
	elif event.is_action_pressed(&"weapon_rifle"):
		player.input.weapon_choice = Balance.WEAPON_RIFLE
	elif event.is_action_pressed(&"weapon_heavy_pistol"):
		player.input.weapon_choice = Balance.WEAPON_HEAVY_PISTOL


func _process(delta: float) -> void:
	if _proxy != null:
		_elapsed += delta
		if _options.seconds > 0.0 and _elapsed > _options.seconds:
			_finish_proxy()
		return
	if _room.visible != (_session.is_running and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
		_room.visible = not _room.visible
	if not _session.is_running or not _everyone_is_here():
		_waited += delta
		var timeout: float = _STEAM_START_TIMEOUT_S if _options.transport == "steam" \
			else _START_TIMEOUT_S
		if _options.seconds > 0.0 and _waited > timeout:
			printerr("Nadie llegó a tiempo: se cancela la corrida")
			get_tree().quit(1)
		return
	_elapsed += delta
	if not _measuring:
		if _elapsed >= _options.warmup:
			_begin_measuring()
		return
	if multiplayer.is_server():
		_run_host_script(delta)
	var limit: float = _options.seconds + (_HOST_EXTRA_S if _options.host else 0.0)
	if _options.seconds > 0.0 and _metrics.recorded_seconds() >= limit:
		_finish_run()


# --- Inicio ---

func _start(options: LaunchOptions) -> void:
	_options = options
	# El invitado de Steam mide el ping antes de empezar: el anfitrión lo espera, para no
	# cortarle el final de la corrida.
	if options.transport == "steam" and options.seconds > 0.0:
		_options.warmup = maxf(_options.warmup, _PING_SAMPLE_S * 2.0)
	_elapsed = 0.0
	_measuring = false
	_injected = false
	_screen.show_status("Conectando...")
	_session.start(options)


func _on_player_added(player: NetPlayer) -> void:
	if not player.is_local():
		return
	_screen.visible = false
	_hud.visible = true
	if _options.bot.is_empty():
		player.input.source = HumanInput.new(player.spawn_transform.basis.get_euler().y)
	else:
		player.input.source = BotInput.new(
			player, _options.bot, _options.random_seed, _options.aim_at == "rival",
			_session.arena.bot_route, _director.schedule)
	if not _options.host and _options.transport == "steam" and _options.rtt_ms > 0.0:
		_add_steam_lag()


## Steam suma demora artificial al ping real: primero hay que medirlo (spec §11).
func _add_steam_lag() -> void:
	_options.warmup = maxf(_options.warmup, _PING_SAMPLE_S * 2.0)
	var samples: Array[float] = []
	while samples.size() < int(_PING_SAMPLE_S * 4.0):
		await get_tree().create_timer(0.25).timeout
		if _session.transport == null:
			return
		var ping: float = _session.transport.ping_ms()
		samples.append(ping if ping >= 0.0 else NetworkTime.remote_rtt * 1000.0)
	samples.sort()
	_metrics.real_ping_ms = samples[samples.size() / 2]
	_session.transport.apply_lag(_options.rtt_ms - _metrics.real_ping_ms, _options.loss_percent)
	print("Ping real: %.0f ms. Objetivo: %.0f ms." % [_metrics.real_ping_ms, _options.rtt_ms])


## Registro mínimo para las corridas con bots; el CSV por ronda es del hito J6.
func _on_round_decided(plan: RoundPlan, winner: int, reason: RoundJudge.Reason) -> void:
	if DisplayServer.get_name() != "headless":
		return
	print("Ronda %d: %s, %s, a los %.1f s (primer daño %.1f s). Puntaje %d a %d" % [
		plan.number, "se repite" if winner == RoundJudge.REPEAT else "gana el equipo %d" % winner,
		RoundJudge.Reason.keys()[reason].to_lower(), _director.decided_at_s, _director.first_hit_s,
		_director.score[0], _director.score[1]])


func _on_status(text: String) -> void:
	_screen.show_status(text)
	_room_label.text = text
	_invite.visible = _options.transport == "steam" and _options.host
	_copy.visible = _invite.visible
	if DisplayServer.get_name() == "headless":
		print(text)


func _copy_lobby_id() -> void:
	var steam := _session.transport as SteamTransport
	if steam != null:
		DisplayServer.clipboard_set(str(steam.lobby_id()))


func _on_session_ended(reason: String) -> void:
	if _measuring and not _options.out_dir.is_empty():
		_metrics.save(_options.out_dir)
	_measuring = false
	_hud.visible = false
	_room.visible = false
	_screen.visible = true
	_screen.show_status(reason)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not _options.bot.is_empty() or DisplayServer.get_name() == "headless":
		print("Fin: ", reason)
		get_tree().quit(0 if _options.seconds > 0.0 and _elapsed > _options.warmup else 1)


# --- Corridas automáticas ---

func _everyone_is_here() -> bool:
	var needed: int = _options.max_players if _options.host else 2
	return _options.seconds <= 0.0 or _session.all_players().size() >= needed \
		or _measuring


func _begin_measuring() -> void:
	_measuring = true
	_debuff_left = _options.debuff_every
	_metrics.start_recording()


func _run_host_script(delta: float) -> void:
	if _options.inject_error_at > 0.0 and not _injected \
			and _metrics.recorded_seconds() >= _options.inject_error_at:
		_injected = true
		_for_each_rival(func(player: NetPlayer) -> void: _session.nudge(player.peer_id, 1.0))
	if _options.debuff.is_empty():
		return
	_debuff_left -= delta
	if _debuff_left > 0.0:
		return
	_debuff_left += _options.debuff_every
	var kind: int = StatusSim.NAMES.find(_options.debuff)
	if kind < 0:
		kind = _next_debuff % StatusSim.NAMES.size()
	_next_debuff += 1
	_for_each_rival(func(player: NetPlayer) -> void: _session.apply_status(player.peer_id, kind))


func _for_each_rival(action: Callable) -> void:
	for player: NetPlayer in _session.all_players():
		if not player.is_local():
			action.call(player)


func _finish_run() -> void:
	if not _options.out_dir.is_empty():
		_metrics.save(_options.out_dir)
	_measuring = false
	_session.stop("Corrida terminada")
	if DisplayServer.get_name() != "headless":
		get_tree().quit()


func _run_proxy() -> void:
	_screen.visible = false
	_hud.visible = false
	_room.visible = false
	Engine.max_fps = 1000
	_proxy = LagProxy.new()
	add_child(_proxy)
	var error: Error = _proxy.start(_options)
	if error != OK:
		printerr("El proxy no pudo escuchar en %d (error %d)" % [_options.listen_port, error])
		get_tree().quit(1)
		return
	print("Proxy de lag: %d -> %s, %.0f ms ida y vuelta, %.1f%% de pérdida por sentido" % [
		_options.listen_port, _options.target_address, _options.rtt_ms, _options.loss_percent])


func _finish_proxy() -> void:
	if not _options.out_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_options.out_dir)
		var file: FileAccess = FileAccess.open(_options.out_dir.path_join("proxy.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_proxy.stats(), "\t"))
	_proxy.close()
	get_tree().quit()
