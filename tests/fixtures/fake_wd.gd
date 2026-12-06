extends Reference
# A tiny stand-in for the parts of Wonderdraft that main.gd reads, written
# from the accessor names in advanced-layers/wd.gd. Not Wonderdraft code.


class FakeGlobal extends Node:
	var canvas
	var map_file_path
	var is_saving = false
	var symbol_layers_enabled = true
	var symbol_layer_vis = []
	var symbol_layer_lock = []
	var symbol_layer_names = []
	var is_modified = false

	func _init():
		for i in range(11):
			symbol_layer_vis.append(true)
			symbol_layer_lock.append(false)
			symbol_layer_names.append("L%d" % i)


# A global that has Wonderdraft's set_modified() call.
class FakeGlobalSM extends FakeGlobal:
	var set_modified_calls = 0

	func set_modified():
		set_modified_calls += 1


class FakeCanvas extends Node2D:
	var current_tool
	var paths
	var draw_path
	var move_path
	var history


class FakeDrawPath extends Node2D:
	var path
	var draw_in_front = false


class FakeMovePath extends Node2D:
	var selected = {}
	var highlighted
	var prev_position
	var is_dragging
	var ui_updates = 0

	func update_ui():
		ui_updates += 1


# A path panel with the parts the Layer control reads: the in_front switch is
# a direct child of the panel, with a row before and after it.
class FakePathPanel extends VBoxContainer:
	var in_front
	var container
	var delete
	var edit_points
	var native_calls = []   # values the native toggled handler received

	func _on_In_Front_CheckButton_toggled(value):
		native_calls.append(value)

	func _init():
		var color = Control.new()
		color.name = "Path_Color_Button"
		add_child(color)
		in_front = CheckButton.new()
		in_front.name = "In_Front_CheckButton"
		in_front.connect("toggled", self, "_on_In_Front_CheckButton_toggled")
		add_child(in_front)
		delete = Button.new()
		delete.name = "Delete_Button"
		add_child(delete)


# The Layers panel's grid as seen live: 4 heading cells, then a hidden template
# row (eye, lock, name, offset; wired to nothing), then an eye, lock, name and
# offset per layer; the eye's "toggled" is wired to on_toggle_visibility with
# the layer index.
class FakeLayersPanel extends VBoxContainer:
	var enable_check
	var layers_container
	var layers
	var vis_calls = []

	func _init():
		enable_check = CheckButton.new()
		enable_check.name = "Enable_CheckButton"
		add_child(enable_check)
		layers_container = VBoxContainer.new()
		layers_container.name = "Layers_Container"
		add_child(layers_container)
		layers = GridContainer.new()
		layers.columns = 4
		add_child(layers)
		for h in range(4):
			layers.add_child(Label.new())
		var template_eye = CheckButton.new()
		template_eye.visible = false
		layers.add_child(template_eye)
		for t in range(3):
			var cell = Button.new()
			cell.visible = false
			layers.add_child(cell)
		for i in range(11):
			var eye = CheckButton.new()
			eye.pressed = true
			eye.connect("toggled", self, "on_toggle_visibility", [i])
			layers.add_child(eye)
			for k in range(3):
				layers.add_child(Button.new())

	func on_toggle_visibility(enable, index):
		vis_calls.append([enable, index])
		var g = get_node("/root/global")
		g.symbol_layer_vis[index] = enable


class FakeContextPanel extends Node:
	var path_panel
	var layers_panel


class FakeEditor extends Node:
	var context_panel


# Wonderdraft's Export_Dialog: a FileDialog that renders; is_exporting is true
# while a render runs.
class FakeExportDialog extends Control:
	var is_exporting = false

	func _init():
		name = "Export_Dialog"
		visible = false


# Wonderdraft's Export_Options_Dialog with the rows the mod reads.
class FakeExportOptions extends ConfirmationDialog:
	func _init():
		name = "Export_Options_Dialog"
		var box = VBoxContainer.new()
		box.name = "VBoxContainer"
		add_child(box)
		for n in ["Type_OptionButton", "Format_OptionButton", "OpenFolder_CheckBox", "ExportTrace_CheckBox"]:
			var c = OptionButton.new() if n.ends_with("OptionButton") else CheckBox.new()
			c.name = n
			box.add_child(c)


class FakeHistory extends Reference:
	var records = []

	func record_modify_path_v2(old, new):
		records.append({"old": old, "new": new})


class FakePath extends Node2D:
	func save():
		return {"z_index": z_index}


# Adds a Layers panel to a set-up fake editor and returns it.
static func add_layers_panel(parts):
	var lp = FakeLayersPanel.new()
	parts.editor.context_panel.add_child(lp)
	parts.editor.context_panel.layers_panel = lp
	return lp


# Adds Wonderdraft's two export dialogs to a set-up fake editor; returns
# [options, export_dialog].
static func add_export_dialogs(parts):
	var options = FakeExportOptions.new()
	parts.editor.add_child(options)
	var export_dialog = FakeExportDialog.new()
	parts.editor.add_child(export_dialog)
	return [options, export_dialog]


# Builds /root/global, /root/Editor and a canvas with Paths. Returns a dict of
# the parts; call teardown(parts) when done.
static func setup(root, with_set_modified = false):
	var g = FakeGlobalSM.new() if with_set_modified else FakeGlobal.new()
	g.name = "global"
	var editor = FakeEditor.new()
	editor.name = "Editor"
	editor.context_panel = FakeContextPanel.new()
	editor.context_panel.path_panel = FakePathPanel.new()
	editor.context_panel.add_child(editor.context_panel.path_panel)
	editor.add_child(editor.context_panel)
	var canvas = FakeCanvas.new()
	var paths = Node2D.new()
	paths.name = "Paths"
	canvas.add_child(paths)
	canvas.paths = paths
	canvas.draw_path = FakeDrawPath.new()
	canvas.move_path = FakeMovePath.new()
	canvas.history = FakeHistory.new()
	editor.add_child(canvas)
	g.canvas = canvas
	root.add_child(g)
	root.add_child(editor)
	return {"global": g, "editor": editor, "canvas": canvas, "paths": paths, "panel": editor.context_panel.path_panel}


static func add_path(parts, z, id):
	var p = FakePath.new()
	p.z_index = z
	p.set_meta("id", id)
	parts.paths.add_child(p)
	return p


static func teardown(parts):
	parts.canvas.draw_path.free()
	parts.canvas.move_path.free()
	parts.global.get_parent().remove_child(parts.global)
	parts.global.free()
	parts.editor.get_parent().remove_child(parts.editor)
	parts.editor.free()
