extends Reference
# Bounded accessors for Wonderdraft's editor nodes and globals. Each returns
# null when absent: no Wonderdraft (tests), or the editor rebuilding after a
# map open. Nothing here walks the tree.
#
# Names come from reading Wonderdraft 1.1.8.2's scripts (2026-12-03):
# the `global` autoload (canvas, editor, map_file_path, is_saving,
# symbol_layer_vis/lock/names, symbol_layers_enabled), the Canvas's
# paths/draw_path/move_path/history, and the editor's context_panel with
# layers_panel and path_panel. All of them were seen in use live on 1.1.8.2
# (live checks A-F, 2026-12-05).


static func _root():
	var loop = Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return null
	return loop.root


static func _node(name):
	var root = _root()
	if root == null or not root.has_node(name):
		return null
	return root.get_node(name)


# A child of `parent` by name, or null.
static func _child(parent, name):
	if parent == null or not parent.has_node(name):
		return null
	return parent.get_node(name)


static func _prop(obj, name):
	if obj == null:
		return null
	return obj.get(name)  # gd30-ok: Object.get


static func global():
	return _node("global")


static func editor():
	return _node("Editor")


static func canvas():
	return _prop(global(), "canvas")


static func paths_node():
	return _prop(canvas(), "paths")


static func draw_path():
	return _prop(canvas(), "draw_path")


static func move_path():
	return _prop(canvas(), "move_path")


static func history():
	return _prop(canvas(), "history")


static func layers_panel():
	return _prop(_prop(editor(), "context_panel"), "layers_panel")


static func path_panel():
	return _prop(_prop(editor(), "context_panel"), "path_panel")


static func layer_vis():
	return _prop(global(), "symbol_layer_vis")


static func layer_lock():
	return _prop(global(), "symbol_layer_lock")


static func layers_enabled():
	return _prop(global(), "symbol_layers_enabled")


static func layer_names():
	return _prop(global(), "symbol_layer_names")


# Wonderdraft sets map_file_path to null for a new, unsaved map.
static func map_path():
	var p = _prop(global(), "map_file_path")
	if typeof(p) != TYPE_STRING:
		return ""
	return p


static func is_saving():
	return _prop(global(), "is_saving")


# The editor's Export Options dialog (type, format, OK) and the Export_Dialog
# that renders (is_exporting). Node names read in Wonderdraft's scripts;
# the Universal VTT mod finds them by the same paths.
static func export_options():
	return _child(editor(), "Export_Options_Dialog")


static func export_dialog():
	return _child(editor(), "Export_Dialog")


static func is_exporting():
	return _prop(export_dialog(), "is_exporting") == true
