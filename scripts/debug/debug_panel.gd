class_name DebugPanel
extends PanelContainer
## F1: números de red en vivo. F2 a F4 (solo anfitrión): Lento, Aturdido y corrimiento
## de 1 m sobre el rival.

const _NUDGE_METERS: float = 1.0

@export var session: Session
@export var metrics: NetMetrics

@onready var _label: Label = $Margin/Label


func _ready() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_panel"):
		visible = not visible
	if not session.is_running or not multiplayer.is_server():
		return
	for player: NetPlayer in session.all_players():
		if player.is_local():
			continue
		if event.is_action_pressed(&"debug_slow"):
			session.apply_status(player.peer_id, StatusSim.SLOW)
		elif event.is_action_pressed(&"debug_stun"):
			session.apply_status(player.peer_id, StatusSim.STUN)
		elif event.is_action_pressed(&"debug_nudge"):
			session.nudge(player.peer_id, _NUDGE_METERS)


func _process(_delta: float) -> void:
	if not visible or not session.is_running:
		return
	var is_server: bool = multiplayer.is_server()
	var lines: PackedStringArray = [
		"%s por %s" % ["Anfitrión" if is_server else "Invitado", session.options.transport],
		"Tick %d   |   viendo al rival en %.1f" % [NetworkTime.tick,
			RenderClock.current.render_tick if RenderClock.current != null else 0.0],
		"Simulación: %.2f ms por tick" % metrics.last_sim_ms,
	]
	if is_server:
		lines.append("F2 Lento   F3 Aturdido   F4 correr al rival 1 m")
	else:
		var minutes: float = maxf(metrics.recorded_seconds() / 60.0, 1.0 / 60.0)
		lines.append("Ping: %.0f ms" % (NetworkTime.remote_rtt * 1000.0))
		lines.append("Error de predicción: %.3f m" % metrics.last_error_m)
		lines.append("Correcciones: %d (%.1f por minuto), %d cerca de un debuff" % [
			metrics.events.count, metrics.events.count / minutes, metrics.events.near_debuff_count])
	lines.append("Impactos confirmados: %d de %d" % [metrics.shots_confirmed, metrics.shots_seen])
	_label.text = "\n".join(lines)
