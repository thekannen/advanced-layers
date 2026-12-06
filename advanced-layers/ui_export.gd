extends VBoxContainer
# A "Layers" row in Wonderdraft's Export Options dialog: "As shown" or one of
# the map's presets. Shown only while the map has presets and Layer Management
# is on. The chosen preset is applied when an export button in the dialog is
# pressed down (Wonderdraft's OK, or a button another mod adds there, such as
# a Universal VTT export), before any save dialog opens and before the render.
# Wonderdraft's own OK handler runs before any a mod connects, so the press is
# the one moment a mod can change the layers ahead of the render. The layers
# the user had come back once no export has run, and neither dialog has been
# open, for QUIET_FRAMES frames: a multiplane export renders its parts one
# after another with a frame between them, and a cancelled save starts none.
# Another mod's own file dialog is not seen here (a bounded check cannot find
# it), so its export keeps the preset only where it uses the system save
# dialog, which blocks until a file is chosen (Windows and macOS).
# Read in Wonderdraft's scripts (export_options_dialog.gd, export_dialog.gd)
# and the Universal VTT mod's; unit tested. Live check G (2026-12-06): PNG,
# a cancelled save, multiplane parts and a Universal VTT export all pass.

const WD = preload("wd.gd")

const NODE_NAME = "AdvancedLayers_ExportLayers"
const LABEL = "Layers"
const AS_SHOWN = "As shown"
const TIP = "Export with a layer preset; the layers go back as they were afterwards."
const QUIET_FRAMES = 10

var _main
var _dialog   # the Export Options dialog; this row is inside it
var _option
var _restore = null   # the visibility to put back, while a preset is applied
var _quiet = 0


func _init():
	name = NODE_NAME


func setup(main, dialog):
	_main = main
	_dialog = dialog
	hint_tooltip = TIP
	var label = Label.new()
	label.text = LABEL
	add_child(label)
	_option = OptionButton.new()
	_option.size_flags_horizontal = SIZE_EXPAND_FILL
	_option.clip_text = true
	_option.hint_tooltip = TIP
	add_child(_option)
	dialog.connect("about_to_show", self, "refresh")
	_main.connect("presets_changed", self, "refresh")
	refresh()


func option():
	return _option


func is_armed():
	return _restore != null


# The chosen preset's name, or "" for As shown.
func selected_name():
	if _option == null or _option.selected <= 0:
		return ""
	return _option.get_item_text(_option.selected)


# Rebuilds the list (on each opening of the dialog and when presets change);
# keeps the choice by name, or goes back to As shown when it is gone. The
# row, and so the choice, is rebuilt with the editor on each map open.
func refresh():
	var keep = selected_name()
	var names = _main.presets.names()
	_option.clear()
	_option.add_item(AS_SHOWN, 0)
	for i in range(names.size()):
		_option.add_item(names[i], i + 1)
	_option.select(names.find(keep) + 1)
	visible = not names.empty() and WD.layers_enabled() == true
	_hook_buttons()


# Every button in the dialog's button row but Cancel. Done again on each
# opening, so a button another mod adds later is hooked too. A button there
# that does not export would also apply the preset until the dialog closes;
# accepted, as the row is meant for export buttons. Enter on the focused OK
# button arrives as button_down too (unit tested).
func _hook_buttons():
	var ok = _dialog.get_ok()
	var cancel = _dialog.get_cancel() if _dialog.has_method("get_cancel") else null
	var row = ok.get_parent()
	if row == null:
		return
	for b in row.get_children():
		if b is BaseButton and b != cancel and not b.is_connected("button_down", self, "_on_press"):
			b.connect("button_down", self, "_on_press")


func _on_press():
	if _restore != null or not visible:
		return
	var n = selected_name()
	var vis = _main.current_visibility()
	if n == "" or vis == null:
		return
	var before = vis.duplicate()
	if _main.apply_preset(n):
		_restore = before
		_quiet = 0


func _process(delta):
	if _restore == null:
		return
	var ex = WD.export_dialog()
	if WD.is_exporting() or _dialog.visible or (ex != null and ex.visible):
		_quiet = 0
		return
	_quiet += 1
	if _quiet >= QUIET_FRAMES:
		var back = _restore
		_restore = null
		_main.apply_visibility(back)
