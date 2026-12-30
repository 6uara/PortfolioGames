class_name MatchDirector
extends Node
## Lleva la partida: cuándo empieza cada ronda, quién la ganó y el puntaje. Decide solo
## el servidor; los demás reciben la misma foto y la guardan.
##
## El resultado se decide con ticks de hace `final_state_delay_ticks`, que ya no pueden
## cambiar: un disparo que todavía está viajando puede dar vuelta una ronda.

signal changed
signal round_decided(plan: RoundPlan, winner: int, reason: RoundJudge.Reason)

@export var session: Session

var schedule := RoundSchedule.new()
var score: PackedInt32Array = [0, 0]
## Resultado de la última ronda decidida (ver RoundJudge).
var winner: int = RoundJudge.NOBODY
var reason: RoundJudge.Reason = RoundJudge.Reason.NONE
var match_over: bool = false
var vaquita_health: float = 0.0
## Equipo que se llevó la Vaquita en esta ronda, o -1.
var vaquita_team: int = -1

## Solo en el servidor, en segundos de pelea. -1 = no pasó.
var first_hit_s: float = -1.0
var decided_at_s: float = -1.0

var _config: MatchConfig = Balance.MATCH
var _judge: RoundJudge
var _judged_tick: int = -1
var _next_round_id: int = 1
var _start_requested: bool = false
## jugador -> vida en la que ya se contó su muerte (una muerte puede re-simularse).
var _counted_deaths: Dictionary[int, int] = {}
var _vaquita_hits: Array[TickEvents.Entry] = []


func _ready() -> void:
	NetworkTime.after_tick_loop.connect(_after_tick_loop)
	session.player_added.connect(_on_player_added)
	session.ended.connect(func(_reason: String) -> void: _reset())


func is_active() -> bool:
	return session.is_running and session.options.is_match()


## El anfitrión empieza sin esperar a que se llene la sala.
func request_start() -> void:
	_start_requested = true


func players_of(team: int) -> Array[NetPlayer]:
	return session.all_players().filter(
		func(player: NetPlayer) -> bool: return player.team == team)


## La Vaquita está en el mapa en ese tick.
func vaquita_present(tick: int) -> bool:
	var plan: RoundPlan = schedule.at(tick)
	return _config.vaquita_enabled and plan != null and plan.is_live(tick) \
		and plan.elapsed(tick) >= _config.vaquita_time and vaquita_health > 0.0


func _after_tick_loop() -> void:
	if not is_active():
		return
	if session.arena != null and session.arena.vaquita != null:
		session.arena.vaquita.set_present(vaquita_present(NetworkTime.tick))
	if not multiplayer.is_server():
		return
	var plan: RoundPlan = schedule.latest()
	if plan == null:
		_try_start()
	elif players_of(0).is_empty() or players_of(1).is_empty():
		_abort()
	elif plan.end_tick == RoundPlan.NOT_YET:
		_judge_final_ticks(plan)
	elif NetworkTime.tick >= _next_prep_tick(plan) - _config.event_lead_ticks:
		_schedule_next(plan)


# --- Rondas ---

func _try_start() -> void:
	if players_of(0).is_empty() or players_of(1).is_empty():
		_start_requested = false
		return
	if not _start_requested and session.all_players().size() < session.options.max_players:
		return
	_start_requested = false
	score = [0, 0]
	match_over = false
	_begin_round(1, NetworkTime.tick + _config.event_lead_ticks)


func _begin_round(number: int, prep_tick: int) -> void:
	var plan: RoundPlan = RoundPlan.create(_next_round_id, number, prep_tick, _config)
	_next_round_id += 1
	_judge = RoundJudge.new()
	_judged_tick = plan.live_tick
	_vaquita_hits.clear()
	first_hit_s = -1.0
	vaquita_health = _config.vaquita_health
	vaquita_team = -1
	schedule.put(plan)
	_share()


func _next_prep_tick(plan: RoundPlan) -> int:
	var pause: float = _config.match_end_time if match_over else _config.round_end_time
	return plan.end_tick + roundi(pause * Balance.NETWORK.tickrate)


func _schedule_next(plan: RoundPlan) -> void:
	var prep_tick: int = _next_prep_tick(plan)
	var number: int = plan.number if winner == RoundJudge.REPEAT else plan.number + 1
	if match_over:
		score = [0, 0]
		match_over = false
		number = 1
	_begin_round(number, prep_tick)


## Se fue el último de un equipo: vuelven todos al calentamiento.
func _abort() -> void:
	schedule.clear()
	score = [0, 0]
	winner = RoundJudge.NOBODY
	match_over = false
	_share()


func _judge_final_ticks(plan: RoundPlan) -> void:
	var last_final: int = NetworkTime.tick - Balance.NETWORK.final_state_delay_ticks
	while _judged_tick < last_final:
		_judged_tick += 1
		_count_damage(plan, _judged_tick)
		_settle_vaquita(_judged_tick)
		if _judge.observe(_alive(0, _judged_tick), _alive(1, _judged_tick)):
			_close_round(plan)
			return


func _close_round(plan: RoundPlan) -> void:
	plan.end_tick = NetworkTime.tick + _config.event_lead_ticks
	winner = _judge.winner
	reason = _judge.reason
	decided_at_s = plan.elapsed(_judged_tick)
	if winner != RoundJudge.REPEAT:
		score[winner] += 1
		match_over = score[winner] >= _config.rounds_to_win
	round_decided.emit(plan, winner, reason)
	_share()


func _alive(team: int, tick: int) -> int:
	var count: int = 0
	for player: NetPlayer in players_of(team):
		var sample: PoseSample = player.target.history.exact(tick)
		# Sin muestra de ese tick se sigue con la última que hay.
		if sample == null:
			sample = player.target.history.sample_at(tick)
		count += int(sample != null and sample.alive)
	return count


## El estado del tick T incluye los eventos agendados para T - 1.
func _count_damage(plan: RoundPlan, tick: int) -> void:
	for player: NetPlayer in session.all_players():
		var before: PoseSample = player.target.history.exact(tick - 1)
		if before == null or not before.alive:
			continue
		var remaining: float = before.health
		for event: TickEvents.Entry in player.events.at(tick - 1):
			if event.kind != TickEvents.Kind.DAMAGE or event.source == 0:
				continue
			var dealt: float = minf(event.value, remaining)
			remaining -= dealt
			if first_hit_s < 0.0:
				first_hit_s = plan.elapsed(tick)
			_judge.add_damage(1 - player.team, dealt)


# --- Golpes y muertes (servidor) ---

func _on_player_added(player: NetPlayer) -> void:
	if not multiplayer.is_server() or not session.options.is_match():
		return
	player.shot_fired.connect(_on_shot.bind(player))
	player.died.connect(_on_died.bind(player))
	# Al que entra le falta la foto; a los demás les llega repetida y no cambia nada.
	_share()


func _on_shot(tick: int, result: ShotResolver.Result, _frame: InputFrame, _origin: Vector3,
		shooter: NetPlayer) -> void:
	if result.target == null:
		return
	if session.arena.vaquita != null and result.target == session.arena.vaquita.target:
		_vaquita_hits.append(TickEvents.Entry.new(
			tick, TickEvents.Kind.DAMAGE, result.damage, shooter.peer_id))
	elif result.target.team != HitTarget.NO_TEAM:
		shooter.events.add(tick + 1, TickEvents.Kind.PAUSE,
			_config.attrition_pause * Balance.NETWORK.tickrate)


func _on_died(killer_id: int, victim: NetPlayer) -> void:
	if _counted_deaths.get(victim.peer_id, -1) == victim.life:
		return
	_counted_deaths[victim.peer_id] = victim.life
	var killer: NetPlayer = session.player_of(killer_id)
	if killer != null and _config.kill_refund_enabled:
		killer.events.add(NetworkTime.tick + 1, TickEvents.Kind.REFUND, 0.0)


## El último tiro se decide por el tick en que se disparó, no por cuál llegó primero.
func _settle_vaquita(tick: int) -> void:
	var pending: Array[TickEvents.Entry] = []
	for hit: TickEvents.Entry in _vaquita_hits:
		if hit.tick > tick:
			pending.append(hit)
			continue
		var shooter: NetPlayer = session.player_of(hit.source)
		if vaquita_health <= 0.0 or shooter == null:
			continue
		vaquita_health = maxf(vaquita_health - hit.value, 0.0)
		if vaquita_health <= 0.0:
			_award_vaquita(shooter.team)
		_share()
	_vaquita_hits = pending


func _award_vaquita(team: int) -> void:
	vaquita_team = team
	var now: int = NetworkTime.tick + 1
	var plan: RoundPlan = schedule.latest()
	if not MatchRules.can_heal(plan.elapsed(now), _config):
		return
	var alive: Array[NetPlayer] = players_of(team).filter(
		func(player: NetPlayer) -> bool: return player.is_alive())
	for player: NetPlayer in alive:
		player.events.add(now, TickEvents.Kind.HEAL, MatchRules.vaquita_share(alive.size(), _config))


# --- Foto para todos ---

func _share() -> void:
	var plan: RoundPlan = schedule.latest()
	_receive.rpc(plan.to_ints() if plan != null else PackedInt32Array(), score, winner, reason,
		match_over, vaquita_health, vaquita_team)


@rpc("authority", "call_local", "reliable")
func _receive(plan: PackedInt32Array, p_score: PackedInt32Array, p_winner: int, p_reason: int,
		p_match_over: bool, p_vaquita_health: float, p_vaquita_team: int) -> void:
	if not multiplayer.is_server():
		if plan.is_empty():
			schedule.clear()
		else:
			schedule.put(RoundPlan.from_ints(plan))
		score = p_score
		winner = p_winner
		reason = p_reason as RoundJudge.Reason
		match_over = p_match_over
		vaquita_health = p_vaquita_health
		vaquita_team = p_vaquita_team
	changed.emit()


func _reset() -> void:
	schedule.clear()
	score = [0, 0]
	winner = RoundJudge.NOBODY
	match_over = false
	_start_requested = false
	_counted_deaths.clear()
	_vaquita_hits.clear()
	_next_round_id = 1
