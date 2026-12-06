extends HBoxContainer
# The "Layer" choice in Wonderdraft's path panel, shared by the path tool and
# Move Path. Draw mode: sets the layer for new paths. Move Path: re-layers the
# selection. Wonderdraft reads (path_panel.gd, tool scripts; verified live in
# check D, 2026-12-05):
# the panel keeps no mode flag, the mode is whether Move Path is the canvas's
# current tool.

const LayerMath = preload("layer_math.gd")
const WD = preload("wd.gd")

const NODE_NAME = "AdvancedLayers_PathLayer"
const NO_Z = -1   # id of the "Mixed" item, shown only when nothing fits
const MIXED = "Mixed"
const TIP = "Puts paths on a symbol layer: they draw with it and follow its eye and lock."

var _main
var _option
var _was_visible = false
var _names_hash = 0
var _last_key = ""


func _init():
	name = NODE_NAME


func setup(main):
	hint_tooltip = TIP
	_main = main
	var label = Label.new()
	label.text = "Layer"
	label.hint_tooltip = TIP
	add_child(label)
	_option = OptionButton.new()
	_option.size_flags_horizontal = SIZE_EXPAND_FILL
	_option.hint_tooltip = TIP
	_option.connect("item_selected", self, "_on_item_selected")
	add_child(_option)
	refresh_names()
	set_process(true)


func option():
	return _option


# Rebuilds the items from the current layer names.
func refresh_names():
	var names = WD.layer_names()
	if typeof(names) != TYPE_ARRAY:
		names = []
	_names_hash = names.hash()
	_option.clear()
	for c in LayerMath.choices(names):
		_option.add_item(c.label, c.z)
	_last_key = ""
	refresh()


static func in_move_mode():
	var canvas = WD.canvas()
	var mp = WD.move_path()
	return canvas != null and mp != null and canvas.get("current_tool") == mp  # gd30-ok: Object.get


# Shows the selection's common z (move mode), or the active z (draw mode).
func refresh():
	if in_move_mode():
		_show_z(_selection_z())
	else:
		_show_z(_main.active_z)


# OptionButton.select(-1) does nothing in Godot 3.0.6 (checked), so when no
# item fits (a mixed selection) a disabled "Mixed" item is added and shown;
# it is removed again as soon as an item fits, so the list never shows it
# otherwise.
func _show_z(z):
	var last = _option.get_item_count() - 1
	var has_mixed = last >= 0 and _option.get_item_id(last) == NO_Z
	for i in range(_option.get_item_count()):
		if _option.get_item_id(i) == z:
			_option.select(i)
			if has_mixed:
				_option.remove_item(last)
			return
	if not has_mixed:
		_option.add_item(MIXED, NO_Z)
		last = _option.get_item_count() - 1
		_option.set_item_disabled(last, true)
	_option.select(last)


# The common z of the Move Path selection, or null when mixed or empty.
static func _selection_z():
	var mp = WD.move_path()
	var selected = mp.get("selected") if mp != null else null  # gd30-ok: Object.get
	if typeof(selected) != TYPE_DICTIONARY or selected.empty():
		return null
	var z = null
	for p in selected.keys():
		if z == null:
			z = p.z_index
		elif p.z_index != z:
			return null
	return z


# size + a hash of the selected paths' instance ids; cheap, no scene walk.
static func selection_key():
	var mp = WD.move_path()
	var selected = mp.get("selected") if mp != null else null  # gd30-ok: Object.get
	if typeof(selected) != TYPE_DICTIONARY:
		return "0:0"
	var h = 0
	for p in selected.keys():
		h = (h * 31 + p.get_instance_id()) % 1000000007
	return str(selected.size()) + ":" + str(h)


func _process(delta):
	var shown = is_visible_in_tree()
	if shown and not _was_visible:
		refresh_names()
	_was_visible = shown
	if not shown:
		return
	# A layer renamed while the panel is open (11 short strings; cheap).
	var names = WD.layer_names()
	if typeof(names) == TYPE_ARRAY and names.hash() != _names_hash:
		refresh_names()
	var move = in_move_mode()
	# Move mode also keys on the selection's z, so an undo or redo that changes
	# z of the same selected paths refreshes the control.
	var key = "d|" + str(_main.active_z)
	if move:
		key = "m|" + selection_key() + "|" + str(_selection_z())
	var panel = WD.path_panel()
	if panel != null and panel.get("in_front") != null:  # gd30-ok: Object.get
		key += "|" + str(panel.in_front.pressed)
	if not move:
		_follow_native_switch(panel)
	if key != _last_key:
		_last_key = key
		refresh()


# In draw mode, Wonderdraft's own "Draw Over Symbols" switch changes where new
# paths go; keep the Layer value in step with it.
func _follow_native_switch(panel):
	var dp = WD.draw_path()
	if dp == null:
		return
	var over = dp.get("draw_in_front") == true  # gd30-ok: Object.get
	if over and _main.active_z != LayerMath.NATIVE_OVER:
		_main.set_active_z(LayerMath.NATIVE_OVER)
	elif not over and _main.active_z == LayerMath.NATIVE_OVER:
		_main.set_active_z(LayerMath.NATIVE_BELOW)


func _on_item_selected(index):
	var z = _option.get_item_id(index)
	if in_move_mode():
		_main.relayer_selection(z)
	else:
		_main.set_active_z(z)   # also sets the visible Draw Over Symbols box
	_last_key = ""
	refresh()
