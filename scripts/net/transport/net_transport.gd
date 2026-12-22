class_name NetTransport
extends Node
## Lo único que el resto del juego sabe de la conexión. Solo esta carpeta conoce
## Steam o ENet.

## Hay un MultiplayerPeer listo para usar.
signal peer_ready(peer: MultiplayerPeer)
signal failed(reason: String)
signal status_changed(text: String)


func host(_options: LaunchOptions) -> void:
	failed.emit("Transporte sin implementar")


func join(_options: LaunchOptions) -> void:
	failed.emit("Transporte sin implementar")


## Demora y pérdida artificiales en este proceso. Devuelve false si no las maneja.
func apply_lag(_rtt_ms: float, _loss_percent: float) -> bool:
	return false


## Ida y vuelta medida por el transporte, en ms; -1 si no la sabe.
func ping_ms() -> float:
	return -1.0


## bytes_sent_per_s, bytes_received_per_s y, si se puede saber, max_packet_bytes.
func traffic() -> Dictionary[String, Variant]:
	return {}


func open_invite() -> void:
	pass


func close() -> void:
	pass
