class_name StateHistory
extends RefCounted
## Los últimos N estados de un jugador, por tick. La usan el dibujo del rival y la
## compensación de lag, así que las dos cosas ven exactamente lo mismo.

var _size: int
var _samples: Array[PoseSample] = []
var _newest: int = -1


func _init(size: int = Balance.NETWORK.state_history_ticks) -> void:
	_size = size
	_samples.resize(size)


func clear() -> void:
	_samples.fill(null)
	_newest = -1


## Si el tick ya estaba (una re-simulación cambió el pasado), lo reemplaza.
func record(sample: PoseSample) -> void:
	if sample.tick < 0 or sample.tick <= _newest - _size:
		return
	_samples[sample.tick % _size] = sample
	_newest = maxi(_newest, sample.tick)


func newest_tick() -> int:
	return _newest


func exact(tick: int) -> PoseSample:
	if tick < 0 or tick > _newest or tick <= _newest - _size:
		return null
	var sample: PoseSample = _samples[tick % _size]
	return sample if sample != null and sample.tick == tick else null


## Pose en un tick con decimales. Si falta alguno interpola entre los que hay; más
## allá del último se queda quieto (no extrapola); antes del primero no hay dato.
func sample_at(tick: float) -> PoseSample:
	if _newest < 0:
		return null
	if tick >= float(_newest):
		return exact(_newest)
	var before: PoseSample = null
	var oldest: int = maxi(_newest - _size + 1, 0)
	var probe: int = floori(tick)
	while probe >= oldest and before == null:
		before = exact(probe)
		probe -= 1
	if before == null:
		return null
	var after: PoseSample = null
	probe = floori(tick) + 1
	while after == null:
		after = exact(probe)
		probe += 1
	return PoseSample.blend(before, after, (tick - before.tick) / float(after.tick - before.tick))
