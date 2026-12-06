extends Reference

const Main = preload("res://advanced-layers/main.gd")
const UI = preload("res://advanced-layers/ui_presets.gd")
const Fake = preload("res://tests/fixtures/fake_wd.gd")
const Presets = preload("res://advanced-layers/presets.gd")
const Sidecar = preload("res://advanced-layers/sidecar.gd")


func _root():
	return Engine.get_main_loop().root


func _info():
	return {"id": "advanced-layers", "version": "0.1.0", "mod_dir": "", "data_dir": "", "wonderdraft_version": "1.1.8.2"}


func _new_main():
	var m = Main.new()
	m._cartouche_init(_info())
	_root().add_child(m)
	return m


func _drop(m):
	_root().remove_child(m)
	m.free()


func _dir():
	var dir = OS.get_user_data_dir() + "/al-tests/ui_presets/"
	Directory.new().make_dir_recursive(dir)
	return dir


func _rm(path):
	var d = Directory.new()
	for p in [path, path + ".bak", path + ".tmp"]:
		if d.file_exists(p):
			d.remove(p)


func _row(lp):
	return lp.get_node(UI.NODE_NAME)


func _warning(lp):
	return lp.get_node(UI.WARNING_NAME)


func _read(path):
	var f = File.new()
	f.open(path, File.READ)
	var text = f.get_as_text()
	f.close()
	return text


func _write(path, text):
	var f = File.new()
	f.open(path, File.WRITE)
	f.store_string(text)
	f.close()


# The save path: what the save watch runs when a save of the map finishes.
func _save(parts, map):
	parts.m._write_sidecar(map)


func _rows(lp):
	var n = 0
	for c in lp.get_children():
		if c.name == UI.NODE_NAME:
			n += 1
	return n


# A set-up fake with a Layers panel; the mod attached on one frame.
func _start(map_path = "", with_set_modified = false):
	var parts = Fake.setup(_root(), with_set_modified)
	parts.global.map_file_path = map_path if map_path != "" else null
	parts.lp = Fake.add_layers_panel(parts)
	parts.m = _new_main()
	parts.m._process(0.016)
	return parts


func _stop(parts):
	_drop(parts.m)
	Fake.teardown(parts)


# A pick in the list, as a click on its popup does (also for the item already
# chosen).
func _pick(row, i):
	row.option().get_popup().emit_signal("id_pressed", row.option().get_item_id(i))


func _eye(parts, i):
	return parts.lp.layers.get_child(8 + 4 * i)   # after 4 headings and the hidden template row


func test_one_row_first_child_after_two_attaches(t):
	var parts = _start()
	t.eq(_rows(parts.lp), 1, "one row")
	t.eq(_warning(parts.lp).get_index(), 1, "warning right after the Layer Management switch")
	t.eq(_row(parts.lp).get_index(), 2, "section below the warning line")
	# A rebuilt canvas triggers a second attach on the same panel.
	var old = parts.canvas
	var canvas2 = Fake.FakeCanvas.new()
	var paths2 = Node2D.new()
	paths2.name = "Paths"
	canvas2.add_child(paths2)
	canvas2.paths = paths2
	canvas2.draw_path = Fake.FakeDrawPath.new()
	canvas2.move_path = Fake.FakeMovePath.new()
	canvas2.history = Fake.FakeHistory.new()
	parts.editor.add_child(canvas2)
	parts.global.canvas = canvas2
	parts.m._process(0.016)
	t.eq(_rows(parts.lp), 1, "still one row")
	t.eq(parts.lp.get_child_count(), 5, "switch, warning, section, layer list, grid")
	t.eq(_row(parts.lp).get_index(), 2, "still below it")
	parts.global.canvas = old
	canvas2.draw_path.free()
	canvas2.move_path.free()
	parts.editor.remove_child(canvas2)
	canvas2.free()
	_stop(parts)


func test_apply_sets_all_layers_through_the_panel(t):
	var parts = _start()
	var m = parts.m
	var all_off = []
	for i in range(11):
		all_off.append(false)
	m.presets.add("Dark", all_off)
	m.emit_signal("presets_changed")
	var row = _row(parts.lp)
	t.eq(row.selected_name(), "Dark", "first preset is chosen")
	_pick(row, 0)
	for i in range(11):
		t.eq(parts.global.symbol_layer_vis[i], false, "layer %d hidden" % i)
		t.eq(_eye(parts, i).pressed, false, "eye %d follows" % i)
	t.eq(parts.lp.vis_calls.size(), 11, "through the panel's handler, once per layer")
	_stop(parts)


func test_apply_updates_an_eye_that_is_out_of_step(t):
	var parts = _start()
	var m = parts.m
	m.presets.add("All", [true, true, true, true, true, true, true, true, true, true, true])
	_eye(parts, 3).pressed = false   # button off while the global says shown
	t.eq(m.apply_preset("All"), true, "applied")
	t.eq(_eye(parts, 3).pressed, true, "eye brought back")
	_stop(parts)


func test_save_stores_a_copy_and_marks_modified(t):
	var parts = _start("", false)
	var m = parts.m
	var row = _row(parts.lp)
	parts.global.symbol_layer_vis[2] = false
	t.eq(row.submit_name("  GM  "), true, "accepted, trimmed")
	t.eq(m.presets.names(), ["GM"], "stored")
	parts.global.symbol_layer_vis[2] = true
	t.eq(m.presets.find("GM").visibility[2], false, "a copy, not the live array")
	t.eq(parts.global.is_modified, true, "is_modified set when there is no set_modified")
	t.eq(row.selected_name(), "GM", "new preset chosen")
	_stop(parts)


func test_set_modified_is_called_when_the_global_has_it(t):
	var parts = _start("", true)
	_row(parts.lp).submit_name("A")
	t.eq(parts.global.set_modified_calls, 1, "set_modified called")
	t.eq(parts.global.is_modified, false, "flag left to Wonderdraft")
	_stop(parts)


func test_empty_name_refused(t):
	var parts = _start()
	var row = _row(parts.lp)
	t.eq(row.submit_name("   "), false, "refused")
	t.eq(row._name_note.text, "A preset needs a name.", "said in the dialog")
	t.eq(parts.m.presets.items.size(), 0, "nothing saved")
	t.eq(parts.global.is_modified, false, "not modified")
	_stop(parts)


func test_existing_name_asks_before_overwriting(t):
	var parts = _start()
	var m = parts.m
	var row = _row(parts.lp)
	row.submit_name("P")
	parts.global.symbol_layer_vis[0] = false
	row.submit_name("P")
	t.eq(m.presets.find("P").visibility[0], true, "not replaced before the answer")
	t.eq(row._confirm_dialog.visible, true, "asked")
	row._on_confirmed()
	t.eq(m.presets.find("P").visibility[0], false, "replaced after yes")
	t.eq(m.presets.items.size(), 1, "still one preset")
	_stop(parts)


func test_rename_and_delete_act_on_the_selection(t):
	var parts = _start()
	var m = parts.m
	var row = _row(parts.lp)
	row.submit_name("A")
	row.submit_name("B")
	row.option().select(0)
	row._on_menu(UI.MENU_RENAME)
	t.eq(row._name_edit.text, "A", "dialog starts with the name")
	t.eq(row.submit_name("C"), true, "renamed")
	t.eq(m.presets.names(), ["C", "B"], "order kept")
	row._on_menu(UI.MENU_RENAME)
	t.eq(row.submit_name("B"), false, "taken name refused")
	t.eq(m.presets.names(), ["C", "B"], "unchanged")
	row.option().select(1)
	row._on_menu(UI.MENU_DELETE)
	t.eq(m.presets.names(), ["C"], "deleted B")
	t.eq(row.option().get_item_count(), 1, "list follows")
	row._on_menu(UI.MENU_DELETE)
	t.eq(m.presets.names(), [], "deleted C")
	t.eq(row._save.disabled, true, "Save off with no presets")
	t.eq(row._empty.visible, true, "a plain note says there are none")
	t.eq(row.option().visible, false, "no empty list")
	t.eq(row.selected_name(), "", "the note is not a preset")
	row._on_save_as_pressed()
	row.submit_name("D")
	t.eq(row.option().get_item_count(), 1, "note replaced by the first preset")
	t.eq(row.selected_name(), "D", "new preset chosen")
	t.eq(row.option().visible, true, "list back")
	t.eq(row._empty.visible, false, "note gone")
	_stop(parts)


func test_relink_success_and_failure(t):
	var dir = _dir()
	var good = dir + "old.layers.json"
	var bad = dir + "bad.layers.json"
	_rm(good)
	_rm(bad)
	var src = Presets.new()
	src.add("Player", [true, true, true, true, true, true, true, true, true, true, false])
	t.eq(Sidecar.write(good, src), OK, "wrote the old sidecar")
	var f = File.new()
	f.open(bad, File.WRITE)
	f.store_string("{not json")
	f.close()
	var parts = _start()
	var m = parts.m
	var row = _row(parts.lp)
	m.presets.add("Keep", [true, true, true, true, true, true, true, true, true, true, true])
	row.load_file(bad)
	row._on_confirmed()
	t.eq(m.presets.names(), ["Keep"], "failure changes nothing")
	t.ok(row._error_dialog.dialog_text.begins_with("Could not load presets"), "failure told in a dialog")
	t.eq(_warning(parts.lp).visible, false, "the sidecar warning line is untouched")
	t.eq(parts.global.is_modified, false, "not modified by a failed load")
	row.load_file(dir + "missing.layers.json")
	row._on_confirmed()
	t.eq(m.presets.names(), ["Keep"], "missing file changes nothing")
	row.load_file(good)
	t.eq(row._confirm_dialog.visible, true, "asks before replacing the existing preset")
	t.eq(m.presets.names(), ["Keep"], "not yet")
	row._on_confirmed()
	t.eq(m.presets.names(), ["Player"], "adopted after yes")
	t.eq(row.option().get_item_count(), 1, "list follows")
	t.eq(parts.global.is_modified, true, "marked modified so the save writes it")
	_stop(parts)
	_rm(good)
	_rm(bad)


func test_bad_sidecar_warns_once_and_an_empty_save_leaves_it(t):
	var dir = _dir()
	var map = dir + "map.wonderdraft_map"
	var sc = dir + "map.layers.json"
	_rm(sc)
	var f = File.new()
	f.open(sc, File.WRITE)
	f.store_string("{not json")
	f.close()
	var parts = _start(map)
	var row = _row(parts.lp)
	t.eq(_warning(parts.lp).visible, true, "warning shown")
	t.eq(_warning(parts.lp).text, Main.SIDECAR_WARNING, "says presets are off for this map")
	t.eq(_warning(parts.lp).get_index(), 1, "on its own line above the section")
	t.eq(row.get_index(), 2, "section below it")
	t.eq(parts.m.presets.items.size(), 0, "no presets")
	# Another frame on the same editor attaches nothing and adds no second row.
	parts.m._process(0.016)
	t.eq(_rows(parts.lp), 1, "one row")
	t.eq(parts.m.should_write_sidecar(0, true, true), false, "an empty save leaves the bad file")
	f.open(sc, File.READ)
	t.eq(f.get_as_text(), "{not json", "file untouched")
	f.close()
	_stop(parts)
	_rm(sc)


func test_no_warning_for_a_good_or_missing_sidecar(t):
	var parts = _start(_dir() + "none.wonderdraft_map")
	t.eq(_warning(parts.lp).visible, false, "no warning")
	_stop(parts)


func test_dialogs_are_children_of_the_row(t):
	var parts = _start()
	var row = _row(parts.lp)
	t.eq(row._name_dialog.get_parent(), row, "name dialog")
	t.eq(row._confirm_dialog.get_parent(), row, "confirm dialog")
	t.eq(row._file_dialog.get_parent(), row, "file dialog")
	t.eq(row._file_dialog.filters.size(), 1, "one filter")
	t.ok(row._file_dialog.filters[0].begins_with("*.layers.json"), "filtered to sidecars")
	_stop(parts)


func test_rename_and_delete_mark_modified(t):
	var parts = _start()
	var row = _row(parts.lp)
	row.submit_name("A")
	row.submit_name("B")
	parts.global.is_modified = false
	row.option().select(0)
	row._on_menu(UI.MENU_RENAME)
	row.submit_name("C")
	t.eq(parts.global.is_modified, true, "rename marks modified")
	parts.global.is_modified = false
	row._on_menu(UI.MENU_DELETE)
	t.eq(parts.global.is_modified, true, "delete marks modified")
	_stop(parts)


func test_unreadable_sidecar_is_kept_aside_once(t):
	var dir = _dir()
	var map = dir + "keep.wonderdraft_map"
	var sc = dir + "keep.layers.json"
	for p in [sc, sc + ".unreadable", sc + ".unreadable-2", map]:
		_rm(p)
	_write(sc, "{not json")
	_write(map, "m")
	var parts = _start(map)
	var row = _row(parts.lp)
	parts.m._process(0.016)
	row.submit_name("P")
	_save(parts, map)
	t.eq(_read(sc + ".unreadable"), "{not json", "original bytes kept")
	var p = Presets.new()
	p.load_dict(parse_json(_read(sc)))
	t.eq(p.names(), ["P"], "new sidecar holds the preset")
	row.submit_name("Q")
	_save(parts, map)
	t.eq(File.new().file_exists(sc + ".unreadable-2"), false, "second save moves nothing")
	t.eq(_read(sc + ".unreadable"), "{not json", "kept file unchanged")
	t.eq(Sidecar.read(sc).presets.names(), ["P", "Q"], "later save just writes")
	_stop(parts)
	for q in [sc, sc + ".unreadable", sc + ".bak", map]:
		_rm(q)


# Save As over another map whose presets file the mod never read: an
# unreadable one is left alone without presets, and kept aside with them.
func test_save_as_over_an_unread_unreadable_sidecar_keeps_it(t):
	var dir = _dir()
	var map = dir + "mine.wonderdraft_map"
	var other = dir + "theirs.wonderdraft_map"
	var sc = dir + "theirs.layers.json"
	for p in [sc, sc + ".unreadable", dir + "mine.layers.json", map, other]:
		_rm(p)
	_write(map, "m")
	_write(other, "o")
	_write(sc, "{\"schema\": 99}")
	var parts = _start(map)
	parts.m._process(0.016)
	_save(parts, other)   # no presets
	t.eq(_read(sc), "{\"schema\": 99}", "left alone without presets")
	t.eq(File.new().file_exists(sc + ".unreadable"), false, "nothing moved")
	_row(parts.lp).submit_name("P")
	_save(parts, other)
	t.eq(_read(sc + ".unreadable"), "{\"schema\": 99}", "kept aside before writing")
	t.eq(Sidecar.read(sc).presets.names(), ["P"], "new presets written")
	_stop(parts)
	for q in [sc, sc + ".unreadable", dir + "mine.layers.json", map, other]:
		_rm(q)


func test_relink_over_an_unreadable_sidecar_keeps_it_aside(t):
	var dir = _dir()
	var map = dir + "rl.wonderdraft_map"
	var sc = dir + "rl.layers.json"
	var other = dir + "other.layers.json"
	for p in [sc, sc + ".unreadable", sc + ".unreadable-2", map, other]:
		_rm(p)
	_write(sc, "{not json")
	_write(sc + ".unreadable", "older kept file")
	_write(map, "m")
	var src = Presets.new()
	src.add("Player", [true, true, true, true, true, true, true, true, true, true, false])
	Sidecar.write(other, src)
	var parts = _start(map)
	_row(parts.lp).load_file(other)
	t.eq(parts.m.presets.names(), ["Player"], "adopted")
	_save(parts, map)
	t.eq(_read(sc + ".unreadable"), "older kept file", "an earlier kept file is not replaced")
	t.eq(_read(sc + ".unreadable-2"), "{not json", "moved aside under the next name")
	t.eq(Sidecar.read(sc).presets.names(), ["Player"], "relinked presets written")
	_stop(parts)
	for q in [sc, sc + ".unreadable", sc + ".unreadable-2", sc + ".bak", map, other]:
		_rm(q)


func test_update_saves_changes_into_the_chosen_preset(t):
	var parts = _start()
	var row = _row(parts.lp)
	row._process(0.016)
	t.eq(row._save.disabled, true, "nothing to update without presets")
	row._on_save_as_pressed()
	row.submit_name("Player")
	row._process(0.016)
	t.eq(row._save.disabled, true, "layers match the preset: nothing to update")
	parts.global.symbol_layer_vis[4] = false
	row._process(0.016)
	t.eq(row._save.disabled, false, "a changed eye enables Save")
	row._on_save_pressed()
	t.eq(parts.m.presets.find("Player").visibility[4], false, "change saved into the preset")
	t.eq(parts.m.presets.names(), ["Player"], "no new preset made")
	row._process(0.016)
	t.eq(row._save.disabled, true, "in step again")
	_stop(parts)


func test_row_buttons(t):
	var parts = _start()
	var row = _row(parts.lp)
	var texts = []
	for c in row._buttons.get_children():
		if c is Button and not (c is MenuButton):
			texts.append(c.text)
	t.eq(texts, ["Save", "Save as..."], "buttons")
	t.eq(row._buttons.get_child(2) is MenuButton, true, "then the ... menu")
	t.eq(row._buttons.alignment, BoxContainer.ALIGN_END, "right-aligned")
	t.eq(row.get_child(0).text, "Presets", "a heading first")
	t.eq(row.get_child(2), row.option(), "the list on its own line")
	_stop(parts)


func test_save_presets_to_file(t):
	var dir = _dir()
	var map = dir + "exp.wonderdraft_map"
	var out = dir + "shared.layers.json"
	for p in [out, dir + "exp.layers.json", map]:
		_rm(p)
	_write(map, "m")
	var parts = _start(map)
	var row = _row(parts.lp)
	var popup = row._menu.get_popup()
	t.eq(popup.is_item_disabled(popup.get_item_index(UI.MENU_EXPORT)), true, "nothing to export without presets")
	row._on_save_as_pressed()
	row.submit_name("Player")
	t.eq(popup.is_item_disabled(popup.get_item_index(UI.MENU_EXPORT)), false, "export on with a preset")
	row.save_file(out)
	t.eq(Sidecar.read(out).presets.names(), ["Player"], "presets written to the chosen file")
	t.eq(File.new().file_exists(dir + "exp.layers.json"), false, "the map's own file is not written")
	row.save_file(dir + "no-such-folder/x.layers.json")
	t.eq(row._error_dialog.dialog_text.begins_with("Could not save presets"), true, "a failed write says so")
	_stop(parts)
	for q in [out, map]:
		_rm(q)


# A name typed without the extension gets it added; if that file exists the
# file dialog never asked about it, so the row asks before replacing it.
func test_save_to_file_asks_before_replacing_when_extension_added(t):
	var dir = _dir()
	var other = dir + "town.layers.json"
	_rm(other)
	_write(other, "theirs")
	var parts = _start()
	var row = _row(parts.lp)
	row._on_save_as_pressed()
	row.submit_name("Player")
	row.save_file(dir + "town")
	t.eq(_read(other), "theirs", "not replaced yet")
	t.eq(row._confirm_dialog.visible, true, "asked")
	row._on_confirmed()
	t.eq(Sidecar.read(other).presets.names(), ["Player"], "replaced once confirmed")
	var bare = dir + "camp.layers.json"
	_rm(bare)
	row.save_file(dir + "camp.json")
	t.eq(File.new().file_exists(bare), true, "a bare .json name becomes .layers.json")
	_stop(parts)
	_rm(other)
	_rm(bare)


func test_picking_a_preset_applies_it_even_when_already_chosen(t):
	var parts = _start()
	var row = _row(parts.lp)
	parts.global.symbol_layer_vis[4] = false
	row._on_save_as_pressed()
	row.submit_name("Player")
	parts.global.symbol_layer_vis[4] = true
	_eye(parts, 4).pressed = true
	row._on_save_as_pressed()
	row.submit_name("GM")
	_pick(row, 0)
	t.eq(row.selected_name(), "Player", "chosen")
	t.eq(parts.global.symbol_layer_vis[4], false, "picking applies it")
	_eye(parts, 4).emit_signal("toggled", true)   # the user shows the layer again
	t.eq(parts.global.symbol_layer_vis[4], true, "eye changed by hand")
	_pick(row, 0)
	t.eq(parts.global.symbol_layer_vis[4], false, "picking the same preset again re-applies it")
	_stop(parts)


func test_section_hides_with_layer_management_off(t):
	var parts = _start()
	var row = _row(parts.lp)
	row._process(0.016)
	t.eq(row.visible, true, "shown with the layer list")
	parts.lp.layers_container.visible = false   # Layer Management switched off
	row._process(0.016)
	t.eq(row.visible, false, "hidden with it")
	parts.lp.layers_container.visible = true
	row._process(0.016)
	t.eq(row.visible, true, "back with it")
	_stop(parts)


func test_empty_map_shows_a_note_not_an_empty_list(t):
	var parts = _start()
	var row = _row(parts.lp)
	t.eq(row._empty.visible, true, "note shown")
	t.eq(row._empty.text, UI.NO_PRESETS, "says how to make one")
	t.eq(row.option().visible, false, "no blank list")
	t.eq(row._save.disabled, true, "nothing to save into")
	_stop(parts)
