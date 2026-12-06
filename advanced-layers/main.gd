extends Node
# Advanced Layers entry. Cartouche keeps this node alive across map opens;
# Wonderdraft's editor and canvas are rebuilt on each open, so everything is
# read fresh through wd.gd and re-attached when the canvas changes.

const LayerMath = preload("layer_math.gd")
const Presets = preload("presets.gd")
const Sidecar = preload("sidecar.gd")
const SaveWatch = preload("save_watch.gd")
const PathRules = preload("path_rules.gd")
const WD = preload("wd.gd")
const PathLayerUI = preload("ui_path_layer.gd")
const PresetsUI = preload("ui_presets.gd")
const ExportUI = preload("ui_export.gd")

const SIDECAR_EXT = Presets.SIDECAR_EXT
const SIDECAR_WARNING = "Presets file could not be read; presets are off for this map"

# Wonderdraft's Draw_Path marks a new path with this meta (read in its script).
const DRAW_IN_FRONT_META = "draw_in_front"

signal attached
signal presets_changed

var active_z = 0             # the Layer control's value for new paths
var presets = Presets.new()  # the current map's presets
var sidecar_warning = ""     # set when this map's sidecar could not be read

var _info = {}
var _canvas_id = 0
var _paths_id = 0
var _layer_state = ""
var _watch = SaveWatch.new()
var _was_saving = false
var _watched_path = ""
var _cached_mtime = 0
var _unreadable_sidecar = ""   # a sidecar we could not read: never blanked


func _cartouche_init(info):
	_info = info


func _ready():
	print("[advanced-layers] 0.1.0 loaded")


func _enter_tree():
	get_tree().connect("node_added", self, "_on_node_added")


func _exit_tree():
	if get_tree().is_connected("node_added", self, "_on_node_added"):
		get_tree().disconnect("node_added", self, "_on_node_added")


func is_attached():
	return _canvas_id != 0


# --- pure helpers ---------------------------------------------------------

# A compact key for the layer flags; differs whenever any of the 23 change.
static func layer_state(vis, lock, enabled):
	return ("1" if enabled == true else "0") + "|" + _flags(vis) + "|" + _flags(lock)


static func _flags(values):
	if typeof(values) != TYPE_ARRAY:
		return "-"
	var s = ""
	for v in values:
		s += "1" if v == true else "0"
	return s


# Write on save when there are presets, or to keep an existing sidecar in step
# (all presets deleted), but never blank a sidecar we failed to read.
static func should_write_sidecar(item_count, sidecar_exists, sidecar_unreadable):
	if item_count > 0:
		return true
	return sidecar_exists and not sidecar_unreadable


# --- per frame (cheap) ----------------------------------------------------

func _process(delta):
	var canvas = WD.canvas()
	if canvas == null or WD.editor() == null:
		return
	if canvas.get_instance_id() != _canvas_id:
		_attach(canvas)
	var state = _current_layer_state()
	if state != _layer_state:
		_layer_state = state
		_apply_all()
	_filter_selection()
	_watch_saves()


func _current_layer_state():
	return layer_state(WD.layer_vis(), WD.layer_lock(), WD.layers_enabled())


func _vis():
	var vis = WD.layer_vis()
	if typeof(vis) != TYPE_ARRAY or vis.size() < LayerMath.LAYER_COUNT:
		return null
	return vis


# The layers' current visibility (11 values), or null with no editor.
func current_visibility():
	return _vis()


func _lock():
	var lock = WD.layer_lock()
	if typeof(lock) != TYPE_ARRAY or lock.size() < LayerMath.LAYER_COUNT:
		return null
	return lock


func _apply_all():
	var paths = WD.paths_node()
	var vis = _vis()
	if paths == null or vis == null:
		return 0
	return PathRules.apply_visibility(paths.get_children(), vis, WD.layers_enabled() == true)


# The lock/Delete guarantee relies on this node's _process running before
# Canvas._process (the Cartouche autoload subtree precedes /root/Editor).
func _filter_selection():
	var mp = WD.move_path()
	if mp == null:
		return
	var selected = mp.get("selected")  # gd30-ok: Object.get
	if typeof(selected) != TYPE_DICTIONARY or selected.empty():
		return
	var vis = _vis()
	var lock = _lock()
	if vis == null or lock == null:
		return
	var grabbed = mp.get("highlighted")  # gd30-ok: Object.get
	var was_grabbed = grabbed != null and selected.has(grabbed)
	var removed = PathRules.filter_selection(selected, vis, lock, WD.layers_enabled() == true)
	if was_grabbed and not selected.has(grabbed) and mp.get("is_dragging") == true:  # gd30-ok: Object.get
		_cancel_drag(mp, grabbed, selected)
	# Refresh the path panel for what is left (Move_Path.update_ui).
	if removed > 0 and mp.has_method("update_ui"):
		mp.update_ui()


# Move Path selects the path under the mouse on press and moves the selection
# on motion, both before this node's _process; a fast drag can move a locked or
# hidden path before the filter drops it, and the release would then record no
# undo step for it (read in Wonderdraft 1.1.8.2's move_path.gd). So when the
# grabbed path is dropped mid-drag, move it and the rest of the selection back
# by the same amount, clear the selection and end the drag: the release then
# records nothing. Covered by unit tests; untested live (a same-frame press and
# motion cannot be driven reliably).
func _cancel_drag(mp, grabbed, selected):
	var prev = mp.get("prev_position")  # gd30-ok: Object.get
	if typeof(prev) == TYPE_VECTOR2:
		var delta = grabbed.position - prev
		if delta != Vector2():
			grabbed.position = prev
			for p in selected.keys():
				p.position -= delta
	selected.clear()
	mp.set("highlighted", null)
	mp.set("is_dragging", false)


static func _mtime(path):
	if path == "":
		return 0
	var f = File.new()
	if not f.file_exists(path):
		return 0
	return f.get_modified_time(path)


# Real mtimes are read only while saving and on the frame saving ends; other
# frames pass the cached value so save_watch can spot a changed map file.
func _watch_saves():
	var saving = WD.is_saving() == true
	var path = WD.map_path()
	if not saving and not _was_saving and path != _watched_path:
		_watched_path = path
		_cached_mtime = _mtime(path)
	var mtime = _cached_mtime
	if saving or _was_saving:
		mtime = _mtime(path)
	_was_saving = saving
	var done = _watch.step(saving, path, mtime)
	if done != "":
		_watched_path = done
		_cached_mtime = _mtime(done)
		_write_sidecar(done)


func _write_sidecar(map_path):
	var sc = Presets.sidecar_path(map_path)
	if sc == "":
		return
	var f = File.new()
	var exists = f.file_exists(sc) or f.file_exists(sc + ".bak")
	# A file we never read (Save As over another map's) is checked now, so an
	# unreadable one is kept aside rather than replaced.
	var unreadable = sc == _unreadable_sidecar
	if exists and not unreadable:
		var r = Sidecar.read(sc)
		unreadable = not r["ok"] and not r["missing"]
	if not should_write_sidecar(presets.items.size(), exists, unreadable):
		return
	if unreadable and not _keep_unreadable(sc):
		return
	var err = Sidecar.write(sc, presets)
	if err != OK:
		print("[advanced-layers] could not write presets beside the map (error %d)" % err)
	elif sc == _unreadable_sidecar:
		_unreadable_sidecar = ""


# Moves a sidecar we could not read aside, to <sidecar>.unreadable (or
# .unreadable-2, -3, ...), so writing presets never destroys it. Returns false
# (and nothing is written) if it could not be moved.
func _keep_unreadable(sc):
	var d = Directory.new()
	var f = File.new()
	var source = sc
	if not f.file_exists(sc):
		source = sc + ".bak"   # the unreadable copy was the .bak that survived
		if not f.file_exists(source):
			return true
	var kept = sc + ".unreadable"
	var n = 2
	while f.file_exists(kept):
		kept = sc + ".unreadable-" + str(n)
		n += 1
	var err = d.rename(source, kept)
	if err != OK:
		print("[advanced-layers] could not keep the unreadable presets file (error %d): presets not written" % err)
		return false
	print("[advanced-layers] kept the unreadable presets file as %s" % kept)
	return true


# --- attach (once per editor build) ----------------------------------------

func _attach(canvas):
	_canvas_id = canvas.get_instance_id()
	var paths = WD.paths_node()
	_paths_id = paths.get_instance_id() if paths != null else 0
	# A rebuilt Draw_Path starts with draw_in_front false: bring it back in step.
	set_active_z(active_z)
	_attach_path_layer()
	var map_path = WD.map_path()
	var status = _load_presets(map_path)
	_attach_presets_ui()
	_attach_export_ui()
	_layer_state = _current_layer_state()
	_apply_all()
	_watch = SaveWatch.new()
	_was_saving = false
	_watched_path = map_path
	_cached_mtime = _mtime(map_path)
	var count = paths.get_child_count() if paths != null else 0
	var shown = map_path if map_path != "" else "(unsaved)"
	print("[advanced-layers] attached: map %s, %d paths, sidecar %s" % [shown, count, status])
	emit_signal("presets_changed")
	emit_signal("attached")


# Frees an older control of ours (from the last attach) before a new one goes in.
static func _remove_named(parent, name):
	if parent.has_node(name):
		var old = parent.get_node(name)
		parent.remove_child(old)
		old.free()


# One Layer control in the path panel; an older one of the same name goes first.
func _attach_path_layer():
	var panel = WD.path_panel()
	if panel == null:
		print("[advanced-layers] no path panel yet: no Layer control")
		return
	var in_front = panel.get("in_front")  # gd30-ok: Object.get
	if in_front == null or in_front.get_parent() != panel:
		print("[advanced-layers] path panel has no in_front row here: no Layer control")
		return
	_remove_named(panel, PathLayerUI.NODE_NAME)
	var control = PathLayerUI.new()
	panel.add_child(control)
	panel.move_child(control, in_front.get_index() + 1)
	control.setup(self)


# One presets row at the top of the Layers panel; an older one goes first.
# Its dialogs are its children, so none is left on a replaced editor.
func _attach_presets_ui():
	var panel = WD.layers_panel()
	if panel == null:
		print("[advanced-layers] no Layers panel yet: no presets row")
		return
	for old_name in [PresetsUI.NODE_NAME, PresetsUI.WARNING_NAME]:
		_remove_named(panel, old_name)
	# Right after Wonderdraft's Layer Management switch, or first if it is not
	# found.
	var at = 0
	var sw = panel.get("enable_check")  # gd30-ok: Object.get
	if sw != null and sw.get_parent() == panel:
		at = sw.get_index() + 1
	var row = PresetsUI.new()
	panel.add_child(row)
	panel.move_child(row, at)
	row.setup(self)


# One Layers row in Wonderdraft's Export Options dialog, just above its Open
# Folder box; an older one goes first.
func _attach_export_ui():
	var dialog = WD.export_options()
	if dialog == null or not dialog.has_node("VBoxContainer"):
		print("[advanced-layers] no export options dialog yet: no export Layers row")
		return
	var box = dialog.get_node("VBoxContainer")
	_remove_named(box, ExportUI.NODE_NAME)
	var row = ExportUI.new()
	box.add_child(row)
	if box.has_node("OpenFolder_CheckBox"):
		box.move_child(row, box.get_node("OpenFolder_CheckBox").get_index())
	row.setup(self, dialog)


func _load_presets(map_path):
	_unreadable_sidecar = ""
	sidecar_warning = ""
	if map_path == "":
		presets = Presets.new()
		return "none"
	var sc = Presets.sidecar_path(map_path)
	var r = Sidecar.read(sc)
	presets = r.presets
	if r.missing:
		return "missing"
	if r.ok:
		return "ok"
	_unreadable_sidecar = sc
	sidecar_warning = SIDECAR_WARNING
	print("[advanced-layers] %s (%s)" % [SIDECAR_WARNING, r.error])
	return "error: " + str(r.error)


# --- new and rebuilt paths ---------------------------------------------------

func _on_node_added(node):
	if _paths_id == 0:
		return
	var parent = node.get_parent()
	if parent == null or parent.get_instance_id() != _paths_id:
		return
	# Deferred: map load and undo add a path first, then load its data (z).
	# By id, so a path freed before the call is skipped.
	call_deferred("_on_path_added", node.get_instance_id())


func _on_path_added(id):
	var node = instance_from_id(id)
	if node == null:
		return
	var paths = WD.paths_node()
	if paths == null or node.get_parent() != paths:
		return
	# The path being drawn takes its layer from the Layer control. For the
	# native choices (0, 999) Wonderdraft's own z stands: set_active_z keeps
	# its draw_in_front in step, and its own checkbox keeps working.
	var dp = WD.draw_path()
	if dp != null and dp.get("path") == node and LayerMath.is_layer_z(active_z):  # gd30-ok: Object.get
		node.z_index = active_z
		node.set_meta(DRAW_IN_FRONT_META, false)
	var vis = _vis()
	if vis != null:
		PathRules.apply_visibility([node], vis, WD.layers_enabled() == true)


# --- API for the UI (Tasks 8-9) -------------------------------------------

func set_active_z(z):
	active_z = z
	# Wonderdraft's own switch (draw_in_front) is on only for "over symbols";
	# for a layer z it is off. The visible checkbox is set to match here and
	# by the Layer control (set_in_front_box), so they do not disagree.
	var dp = WD.draw_path()
	if dp != null:
		dp.set("draw_in_front", z == LayerMath.NATIVE_OVER)
	set_in_front_box(z == LayerMath.NATIVE_OVER)


# Sets the visible "Draw Over Symbols" box from code. Setting `pressed` emits
# no "toggled" (stock 3.0.6, and Wonderdraft 1.1.8.2's engine, verified live
# 2026-12-05), so Wonderdraft's handler does not run and no z is rewritten.
func set_in_front_box(value):
	var panel = WD.path_panel()
	var box = panel.get("in_front") if panel != null else null  # gd30-ok: Object.get
	if box != null:
		box.pressed = value


# Moves the Move Path selection to z as one native undo step
# (history.record_modify_path_v2, the record "Draw Over Symbols" uses).
func relayer_selection(z):
	var mp = WD.move_path()
	var history = WD.history()
	if mp == null or history == null:
		return 0
	var selected = mp.get("selected")  # gd30-ok: Object.get
	if typeof(selected) != TYPE_DICTIONARY or selected.empty():
		return 0
	var changed = PathRules.relayer(selected.keys(), z, funcref(self, "_save_path"), funcref(history, "record_modify_path_v2"))
	# Wonderdraft reads the in-front box from this meta (session only, not
	# saved): keep it true to the new z.
	for p in selected.keys():
		p.set_meta(DRAW_IN_FRONT_META, z == LayerMath.NATIVE_OVER)
	_apply_all()
	return changed


func _save_path(p):
	return p.save()


# Sets the 11 layers' visibility from a preset, through the Layers panel's own
# eye buttons when present so symbols, labels and the panel follow.
func apply_preset(name):
	var preset = presets.find(name)
	if preset == null:
		return false
	return apply_visibility(preset.visibility)


# Shows and hides the layers as `values` (11 booleans) says, through each
# layer's own eye in the Layers panel. Not an undo step, and the map is not
# marked changed (Wonderdraft's own eyes do neither).
func apply_visibility(values):
	var vis = _vis()
	if vis == null or typeof(values) != TYPE_ARRAY or values.size() < LayerMath.LAYER_COUNT:
		return false
	var panel = WD.layers_panel()
	for i in range(LayerMath.LAYER_COUNT):
		var want = values[i] == true
		var button = _eye_button(panel, i)
		if button != null and button.pressed != want:
			button.pressed = want   # in step with the panel; handler runs below
		if vis[i] == want:
			continue
		if vis[i] != want and panel != null and panel.has_method("on_toggle_visibility"):
			panel.on_toggle_visibility(want, i)
		if vis[i] != want:
			vis[i] = want
	_layer_state = _current_layer_state()
	_apply_all()
	return true


# The Layers panel's grid holds 4 heading cells and a hidden template row (eye,
# lock, name, offset), then an eye, a lock, a name and an offset per layer, so
# layer index's eye is cell 8 + 4 * index (verified live: applying a preset
# toggles that layer's own eye). The button is used only if it is wired to
# that panel's visibility handler.
static func _eye_button(panel, index):
	if panel == null:
		return null
	var grid = panel.get("layers")  # gd30-ok: Object.get
	if grid == null:
		return null
	var at = 8 + 4 * index
	if at >= grid.get_child_count():
		return null
	var b = grid.get_child(at)
	if not (b is BaseButton) or not b.is_connected("toggled", panel, "on_toggle_visibility"):
		return null
	return b


# Marks the map as changed so the next save also writes the presets sidecar.
# set_modified() is Wonderdraft's own call. Read in its script (not run live):
# it sets is_modified (which allows the next auto-backup) and adds the star to
# the window title. is_modified itself is verified live; the fallback sets only
# that flag, so it misses the title star.
static func mark_modified():
	var g = WD.global()
	if g == null:
		return
	if g.has_method("set_modified"):
		g.set_modified()
	else:
		g.set("is_modified", true)


func save_current_as_preset(name, overwrite = false):
	var vis = _vis()
	if vis == null:
		return false
	var flags = []
	for i in range(LayerMath.LAYER_COUNT):
		flags.append(vis[i] == true)
	var existing = presets.find(name)
	if existing != null and overwrite:
		existing.visibility = flags
	elif not presets.add(name, flags):
		return false
	mark_modified()
	emit_signal("presets_changed")
	return true


func rename_preset(old_name, new_name):
	if not presets.rename(old_name, new_name):
		return false
	mark_modified()
	emit_signal("presets_changed")
	return true


func delete_preset(name):
	if not presets.remove(name):
		return false
	mark_modified()
	emit_signal("presets_changed")
	return true


# Adopts the presets in another sidecar for this map (written beside the map
# at its next save). Returns "" on success, else why not; nothing changes then.
func relink(path):
	var r = Sidecar.read(path)
	if r.missing:
		print("[advanced-layers] no presets file at %s" % path)
		return "file not found"
	if not r.ok:
		print("[advanced-layers] could not load presets from %s: %s" % [path, r.error])
		return str(r.error)
	presets = r.presets
	mark_modified()
	emit_signal("presets_changed")
	return ""
