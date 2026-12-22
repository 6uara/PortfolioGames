extends SceneTree
## Regenera data/resources/*.tres desde data/balance/*.csv:
##   godot --headless --path . -s tools/import_balance.gd


func _init() -> void:
	var importer := BalanceImporter.new()
	var resources: Dictionary[String, Resource] = importer.build_all()
	if not importer.errors.is_empty():
		for error: String in importer.errors:
			printerr(error)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(BalanceImporter.OUT_DIR)
	for path: String in resources:
		var error: Error = ResourceSaver.save(resources[path], path)
		if error != OK:
			printerr("No se pudo guardar %s (error %d)" % [path, error])
			quit(1)
			return
		print("Generado ", path)
	quit(0)
