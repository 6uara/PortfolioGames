extends SceneTree
## Imprime la tabla del criterio de una carpeta de corridas:
##   godot --headless --path . -s tools/summarize_runs.gd -- runs/final


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var root: String = args[0] if not args.is_empty() else "res://runs/bench"
	if root.is_relative_path():
		root = "res://" + root
	print(RunSummary.report(root))
	quit()
