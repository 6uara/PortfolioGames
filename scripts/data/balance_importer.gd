class_name BalanceImporter
extends RefCounted
## Convierte los CSV de data/balance en Resources tipados.
##
## Un parámetro del CSV que no existe en el Resource, o al revés, es un error:
## así un número nunca queda sin efecto en silencio.

const CSV_DIR: String = "res://data/balance/"
const OUT_DIR: String = "res://data/resources/"

var errors: PackedStringArray = []


## Devuelve ruta .tres -> Resource, sin guardar nada.
func build_all() -> Dictionary[String, Resource]:
	var result: Dictionary[String, Resource] = {}
	result[OUT_DIR + "movement.tres"] = _from_param_column("movement.csv", "value", MovementConfig.new())
	result[OUT_DIR + "grapple.tres"] = _from_param_column("grapple.csv", "value", GrappleConfig.new())
	result[OUT_DIR + "player.tres"] = _from_param_column("player.csv", "value", PlayerConfig.new())
	result[OUT_DIR + "network.tres"] = _from_param_column("network.csv", "value", NetworkConfig.new())
	result[OUT_DIR + "match.tres"] = _from_param_column("match.csv", "value", MatchConfig.new())
	for weapon: String in ["rifle", "heavy_pistol"]:
		result[OUT_DIR + "weapon_%s.tres" % weapon] = \
			_from_param_column("weapons.csv", weapon, WeaponConfig.new())
	for row: Dictionary in read_csv(CSV_DIR + "test_status.csv"):
		var values: Dictionary = row.duplicate()
		values.erase("id")
		var path: String = OUT_DIR + "status_%s.tres" % row["id"]
		result[path] = _fill(StatusConfig.new(), values, "test_status.csv")
	return result


static func read_csv(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return rows
	var header: PackedStringArray = file.get_csv_line()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() < header.size():
			continue
		var row: Dictionary = {}
		for i: int in header.size():
			row[header[i].strip_edges()] = line[i].strip_edges()
		rows.append(row)
	return rows


func _from_param_column(file_name: String, column: String, target: Resource) -> Resource:
	var values: Dictionary = {}
	for row: Dictionary in read_csv(CSV_DIR + file_name):
		values[row["param"]] = row[column]
	return _fill(target, values, file_name)


func _fill(target: Resource, values: Dictionary, file_name: String) -> Resource:
	var pending: Dictionary = values.duplicate()
	for property: Dictionary in target.get_property_list():
		if not (property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var key: String = property["name"]
		if not pending.has(key):
			errors.append("%s: falta el parámetro '%s'" % [file_name, key])
			continue
		var text: String = pending[key]
		pending.erase(key)
		if not text.is_valid_float():
			errors.append("%s: '%s' no es un número (%s)" % [file_name, key, text])
			continue
		match property["type"]:
			TYPE_INT:
				target.set(key, int(text.to_float()))
			TYPE_BOOL:
				target.set(key, text.to_float() != 0.0)
			_:
				target.set(key, text.to_float())
	for key: String in pending:
		errors.append("%s: nadie usa el parámetro '%s'" % [file_name, key])
	return target
