extends Reference

const Main = preload("res://advanced-layers/main.gd")
const WD = preload("res://advanced-layers/wd.gd")
const Fake = preload("res://tests/fixtures/fake_wd.gd")
const Presets = preload("res://advanced-layers/presets.gd")

var attached_count = 0
var presets_signals = 0


func _on_attached():
	attached_count += 1


func _on_presets_changed():
	presets_signals += 1


func _root():
	return Engine.get_main_loop().root


func _info():
	return {"id": "advanced-layers", "version": "0.1.0", "mod_dir": "", "data_dir": "", "wonderdraft_version": "1.1.8.2"}


func _new_main():
	var m = Main.new()
	m._cartouche_init(_info())
	m.connect("attached", self, "_on_attached")
	m.connect("presets_changed", self, "_on_presets_changed")
	_root().add_child(m)
	return m


func _drop(m):
	_root().remove_child(m)
	m.free()


func _tick(m, n):
	for i in range(n):
		m._process(0.016)


func _bools(value):
	var v = []
	for i in range(11):
		v.append(value)
	return v


func _dir():
	var dir = OS.get_user_data_dir() + "/al-tests/main/"
	Directory.new().make_dir_recursive(dir)
	return dir


func _touch(path):
	var f = File.new()
	f.open(path, File.WRITE)
	f.store_string("map")
	f.close()


func _rm(path):
	var d = Directory.new()
	for p in [path, path + ".bak", path + ".tmp"]:
		if d.file_exists(p):
			d.remove(p)


func test_layer_state_detects_changes(t):
	var vis = _bools(true)
	var lock = _bools(false)
	var base = Main.layer_state(vis, lock, true)
	t.eq(Main.layer_state(_bools(true), _bools(false), true), base, "same values, new arrays")
	vis[3] = false
	t.ok(Main.layer_state(vis, lock, true) != base, "visibility change")
	vis[3] = true
	lock[10] = true
	t.ok(Main.layer_state(vis, lock, true) != base, "lock change")
	lock[10] = false
	t.ok(Main.layer_state(vis, lock, false) != base, "enabled change")
	t.eq(Main.layer_state(null, null, null), Main.layer_state(null, null, null), "absent is stable")


func test_should_write_sidecar(t):
	t.eq(Main.should_write_sidecar(1, false, false), true, "presets, no file")
	t.eq(Main.should_write_sidecar(0, false, false), false, "no presets, no file")
	t.eq(Main.should_write_sidecar(0, true, false), true, "presets all deleted")
	t.eq(Main.should_write_sidecar(0, true, true), false, "keep an unreadable file")
	t.eq(Main.should_write_sidecar(2, true, true), true, "user made presets")


func test_runs_without_wonderdraft(t):
	t.eq(WD.global(), null, "global")
	t.eq(WD.editor(), null, "editor")
	t.eq(WD.canvas(), null, "canvas")
	t.eq(WD.paths_node(), null, "paths")
	t.eq(WD.draw_path(), null, "draw_path")
	t.eq(WD.move_path(), null, "move_path")
	t.eq(WD.history(), null, "history")
	t.eq(WD.layers_panel(), null, "layers_panel")
	t.eq(WD.path_panel(), null, "path_panel")
	t.eq(WD.layer_vis(), null, "vis")
	t.eq(WD.layer_lock(), null, "lock")
	t.eq(WD.layers_enabled(), null, "enabled")
	t.eq(WD.layer_names(), null, "names")
	t.eq(WD.map_path(), "", "map path")
	t.eq(WD.is_saving(), null, "is_saving")
	attached_count = 0
	var m = _new_main()
	_tick(m, 3)
	var extra = Node2D.new()
	_root().add_child(extra)
	_tick(m, 2)
	t.eq(m.is_attached(), false, "stays unattached")
	t.eq(attached_count, 0, "no attached signal")
	t.eq(m.relayer_selection(501), 0, "relayer no-op")
	t.eq(m.apply_preset("x"), false, "apply no-op")
	t.eq(m.save_current_as_preset("x"), false, "save preset no-op")
	m.set_active_z(503)
	t.eq(m.active_z, 503, "active_z still set")
	_root().remove_child(extra)
	extra.free()
	_drop(m)


func test_attach_and_visibility(t):
	var parts = Fake.setup(_root())
	var hidden = Fake.add_path(parts, 501, 1)   # layer index 4
	var native = Fake.add_path(parts, 999, 2)
	parts.global.symbol_layer_vis[4] = false
	attached_count = 0
	var m = _new_main()
	_tick(m, 1)
	t.eq(m.is_attached(), true, "attached")
	t.eq(attached_count, 1, "one attached signal")
	t.eq(hidden.visible, false, "hidden layer applied at attach")
	t.eq(native.visible, true, "native path shown")
	t.eq(hidden.z_index, 501, "z unchanged")
	_tick(m, 2)
	t.eq(attached_count, 1, "no re-attach on same canvas")
	parts.global.symbol_layer_vis[4] = true
	_tick(m, 1)
	t.eq(hidden.visible, true, "eye toggled on")
	parts.global.symbol_layer_vis[4] = false
	parts.global.symbol_layers_enabled = false
	_tick(m, 1)
	t.eq(hidden.visible, true, "layers disabled shows all")
	# A rebuilt editor is a new canvas instance.
	var old_canvas = parts.canvas
	var canvas2 = Fake.FakeCanvas.new()
	canvas2.paths = parts.paths
	canvas2.draw_path = old_canvas.draw_path
	canvas2.move_path = old_canvas.move_path
	canvas2.history = old_canvas.history
	parts.global.canvas = canvas2
	_tick(m, 1)
	t.eq(attached_count, 2, "re-attach on new canvas")
	parts.global.canvas = old_canvas
	canvas2.free()
	_drop(m)
	Fake.teardown(parts)


func test_new_paths_get_layer_and_visibility(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	_tick(m, 1)
	parts.global.symbol_layer_vis[2] = false
	_tick(m, 1)
	m.set_active_z(503)   # layer index 2, hidden
	var drawn = Fake.add_path(parts, 0, 10)
	parts.canvas.draw_path.path = drawn
	var other = Fake.add_path(parts, 503, 11)   # e.g. an undo rebuild
	m._on_path_added(drawn.get_instance_id())
	m._on_path_added(other.get_instance_id())
	t.eq(drawn.z_index, 503, "drawn path takes active_z")
	t.eq(drawn.get_meta("draw_in_front"), false, "not in front")
	t.eq(drawn.visible, false, "drawn on hidden layer")
	t.eq(other.z_index, 503, "rebuilt path keeps z")
	t.eq(other.visible, false, "rebuilt path re-hidden")
	m.set_active_z(999)
	t.eq(parts.canvas.draw_path.draw_in_front, true, "native over synced")
	var native = Fake.add_path(parts, 0, 12)
	parts.canvas.draw_path.path = native
	m._on_path_added(native.get_instance_id())
	t.eq(native.z_index, 0, "native choice leaves Wonderdraft's z")
	m.set_active_z(0)
	t.eq(parts.canvas.draw_path.draw_in_front, false, "native below synced")
	var gone = Fake.add_path(parts, 503, 13)
	var gone_id = gone.get_instance_id()
	parts.paths.remove_child(gone)
	gone.free()
	m._on_path_added(gone_id)
	t.eq(parts.paths.get_child_count(), 3, "freed path ignored, others untouched")
	t.eq(drawn.z_index, 503, "earlier path keeps its z")
	_drop(m)
	Fake.teardown(parts)


func test_selection_filter_and_relayer(t):
	var parts = Fake.setup(_root())
	var a = Fake.add_path(parts, 500, 1)
	var b = Fake.add_path(parts, 504, 2)   # layer index 1
	var c = Fake.add_path(parts, 0, 3)
	var m = _new_main()
	_tick(m, 1)
	var mp = parts.canvas.move_path
	mp.selected[a] = true
	mp.selected[b] = true
	mp.selected[c] = true
	parts.global.symbol_layer_lock[1] = true
	_tick(m, 1)
	t.eq(mp.selected.size(), 2, "locked path dropped")
	t.ok(not mp.selected.has(b), "b dropped")
	t.eq(mp.ui_updates, 1, "panel refreshed")
	_tick(m, 1)
	t.eq(mp.ui_updates, 1, "no refresh without a change")
	parts.global.symbol_layer_vis[3] = false
	t.eq(m.relayer_selection(502), 2, "two re-layered")
	t.eq(a.z_index, 502, "a moved")
	t.eq(c.z_index, 502, "c moved")
	t.eq(a.visible, false, "a now on hidden layer")
	var recs = parts.canvas.history.records
	t.eq(recs.size(), 1, "one undo record")
	t.eq(recs[0].old[1].z_index, 500, "old z kept")
	t.eq(recs[0].new[1].z_index, 502, "new z recorded")
	_drop(m)
	Fake.teardown(parts)


# A press on a locked path selects it (it is highlighted) and motion in the
# same frame moves it before the filter runs: the drag is undone and stopped.
func test_grabbing_locked_path_puts_it_back(t):
	var parts = Fake.setup(_root())
	var a = Fake.add_path(parts, 504, 1)   # layer index 1, locked below
	var b = Fake.add_path(parts, 500, 2)   # Default, dragged along with a
	var m = _new_main()
	_tick(m, 1)
	parts.global.symbol_layer_lock[1] = true
	var mp = parts.canvas.move_path
	mp.selected[a] = true
	mp.selected[b] = true
	mp.highlighted = a
	mp.is_dragging = true
	mp.prev_position = Vector2(10, 20)
	a.position = Vector2(15, 23)   # moved by (5, 3) before the filter ran
	b.position = Vector2(105, 3)   # was (100, 0)
	_tick(m, 1)
	t.eq(a.position, Vector2(10, 20), "locked path back where it was")
	t.eq(b.position, Vector2(100, 0), "path dragged with it back too")
	t.eq(mp.selected.size(), 0, "selection cleared")
	t.eq(mp.highlighted, null, "release records no move")
	t.eq(mp.is_dragging, false, "drag stopped")
	t.eq(parts.canvas.history.records.size(), 0, "nothing recorded")
	_drop(m)
	Fake.teardown(parts)


func test_drag_of_unlocked_path_left_alone(t):
	var parts = Fake.setup(_root())
	var a = Fake.add_path(parts, 504, 1)
	var m = _new_main()
	_tick(m, 1)
	var mp = parts.canvas.move_path
	mp.selected[a] = true
	mp.highlighted = a
	mp.is_dragging = true
	mp.prev_position = Vector2(10, 20)
	a.position = Vector2(15, 23)
	_tick(m, 1)
	t.eq(a.position, Vector2(15, 23), "unlocked drag untouched")
	t.eq(mp.selected.size(), 1, "still selected")
	t.eq(mp.is_dragging, true, "still dragging")
	_drop(m)
	Fake.teardown(parts)


func test_presets_apply_and_save(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	_tick(m, 1)
	presets_signals = 0
	parts.global.symbol_layer_vis[0] = false
	t.eq(m.save_current_as_preset("GM"), true, "saved")
	t.eq(presets_signals, 1, "presets_changed")
	t.eq(m.presets.find("GM").visibility[0], false, "captured")
	t.eq(m.save_current_as_preset("GM"), false, "duplicate refused")
	parts.global.symbol_layer_vis[0] = true
	parts.global.symbol_layer_vis[5] = false
	t.eq(m.apply_preset("GM"), true, "applied")
	t.eq(parts.global.symbol_layer_vis[0], false, "layer 0 hidden")
	t.eq(parts.global.symbol_layer_vis[5], true, "layer 5 shown")
	t.eq(m.apply_preset("nope"), false, "unknown preset")
	_drop(m)
	Fake.teardown(parts)


func test_preset_apply_toggles_each_layers_own_eye(t):
	var parts = Fake.setup(_root())
	var panel = Fake.add_layers_panel(parts)
	var m = _new_main()
	_tick(m, 1)
	parts.global.symbol_layer_vis[4] = false
	t.eq(m.save_current_as_preset("No4"), true, "saved")
	parts.global.symbol_layer_vis[4] = true
	panel.vis_calls.clear()
	t.eq(m.apply_preset("No4"), true, "applied")
	t.eq(panel.vis_calls, [[false, 4]], "only layer 4's eye toggled")
	for i in range(11):
		t.eq(parts.global.symbol_layer_vis[i], i != 4, "layer %d" % i)
		t.eq(panel.layers.get_child(8 + 4 * i).pressed, i != 4, "eye %d" % i)
	_drop(m)
	Fake.teardown(parts)


func test_save_writes_sidecar_backup_does_not(t):
	var dir = _dir()
	var map_a = dir + "a.wonderdraft_map"
	var map_b = dir + "b.wonderdraft_map"
	_touch(map_a)
	_rm(Presets.sidecar_path(map_a))
	_rm(Presets.sidecar_path(map_b))
	var parts = Fake.setup(_root())
	parts.global.map_file_path = map_a
	var m = _new_main()
	_tick(m, 1)
	m.save_current_as_preset("P")
	# Auto-backup: is_saving toggles, the map file is untouched.
	parts.global.is_saving = true
	_tick(m, 2)
	parts.global.is_saving = false
	_tick(m, 1)
	t.eq(File.new().file_exists(Presets.sidecar_path(map_a)), false, "backup writes nothing")
	# Save As to b.
	parts.global.is_saving = true
	parts.global.map_file_path = map_b
	_tick(m, 1)
	_touch(map_b)
	_tick(m, 1)
	parts.global.is_saving = false
	_tick(m, 2)
	var sc = Presets.sidecar_path(map_b)
	t.eq(File.new().file_exists(sc), true, "sidecar beside the new map")
	var p = Presets.new()
	var f = File.new()
	f.open(sc, File.READ)
	p.load_dict(parse_json(f.get_as_text()))
	f.close()
	t.eq(p.names(), ["P"], "preset written")
	_drop(m)
	Fake.teardown(parts)
	_rm(sc)
	_rm(map_a)
	_rm(map_b)
