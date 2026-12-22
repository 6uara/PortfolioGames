@tool
extends EditorPlugin
## Agrega el panel "Pan y Queso" al editor.

const _PANEL: GDScript = preload("res://addons/pyq_tools/panel.gd")

var _dock: EditorDock


func _enter_tree() -> void:
	_dock = EditorDock.new()
	_dock.title = "Pan y Queso"
	_dock.layout_key = "pyq_tools"
	_dock.default_slot = EditorDock.DOCK_SLOT_RIGHT_BL
	_dock.add_child(_PANEL.new())
	add_dock(_dock)


func _exit_tree() -> void:
	remove_dock(_dock)
	_dock.queue_free()
	_dock = null
