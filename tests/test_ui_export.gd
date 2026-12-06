extends Reference

const Main = preload("res://advanced-layers/main.gd")
const UI = preload("res://advanced-layers/ui_export.gd")
const Fake = preload("res://tests/fixtures/fake_wd.gd")


func _root():
	return Engine.get_main_loop().root


func _info():
	return {"id": "advanced-layers", "version": "0.1.0", "mod_dir": "", "data_dir": "", "wonderdraft_version": "1.1.8.2"}


# A set-up fake with a Layers panel and both export dialogs; the mod attached
# on one frame. With `preset`, a preset of that name hides layer 4.
func _start(preset = ""):
	var parts = Fake.setup(_root())
	parts.lp = Fake.add_layers_panel(parts)
	var dialogs = Fake.add_export_dialogs(parts)
	parts.options = dialogs[0]
	parts.export = dialogs[1]
	parts.m = Main.new()
	parts.m._cartouche_init(_info())
	_root().add_child(parts.m)
	parts.m._process(0.016)
	if preset != "":
		parts.global.symbol_layer_vis[4] = false
		parts.m.save_current_as_preset(preset)
		parts.global.symbol_layer_vis[4] = true
	return parts


func _stop(parts):
	_root().remove_child(parts.m)
	parts.m.free()
	Fake.teardown(parts)


func _row(parts):
	var box = parts.options.get_node("VBoxContainer")
	return box.get_node(UI.NODE_NAME) if box.has_node(UI.NODE_NAME) else null


func _rows(parts):
	var n = 0
	for c in parts.options.get_node("VBoxContainer").get_children():
		if c.name == UI.NODE_NAME:
			n += 1
	return n


# Opens the dialog, as Wonderdraft does before each export.
func _open(parts):
	parts.options.emit_signal("about_to_show")
	parts.options.show()


func _choose(parts, text):
	var opt = _row(parts).option()
	for i in range(opt.get_item_count()):
		if opt.get_item_text(i) == text:
			opt.select(i)
			opt.emit_signal("item_selected", i)


# A press of OK that starts an export: the dialog hides and a render runs.
func _press_ok_and_export(parts):
	parts.options.get_ok().emit_signal("button_down")
	parts.options.hide()
	parts.export.is_exporting = true


func _frames(parts, n):
	for i in range(n):
		_row(parts)._process(0.016)


func test_row_sits_above_open_folder_and_shows_only_with_presets(t):
	var parts = _start()
	var box = parts.options.get_node("VBoxContainer")
	t.eq(_rows(parts), 1, "one row")
	t.eq(_row(parts).get_index(), box.get_node("OpenFolder_CheckBox").get_index() - 1, "just above Open Folder")
	_open(parts)
	t.eq(_row(parts).visible, false, "hidden with no presets")
	parts.m.save_current_as_preset("Player")
	_open(parts)
	t.eq(_row(parts).visible, true, "shown with a preset")
	var opt = _row(parts).option()
	t.eq(opt.get_item_count(), 2, "As shown and one preset")
	t.eq(opt.get_item_text(0), UI.AS_SHOWN, "As shown first")
	t.eq(opt.get_item_text(1), "Player", "the preset")
	t.eq(opt.selected, 0, "As shown chosen at first")
	parts.global.symbol_layers_enabled = false
	_open(parts)
	t.eq(_row(parts).visible, false, "hidden with Layer Management off")
	_stop(parts)


func test_one_row_after_two_attaches(t):
	var parts = _start()
	parts.m._attach(parts.canvas)
	t.eq(_rows(parts), 1, "still one row")
	_stop(parts)


func test_ok_applies_preset_and_export_end_restores(t):
	var parts = _start("Player")
	parts.global.symbol_layer_vis[7] = false   # a state of the user's own
	_open(parts)
	_choose(parts, "Player")
	t.eq(parts.global.symbol_layer_vis[4], true, "choosing alone changes nothing")
	_press_ok_and_export(parts)
	t.eq(parts.global.symbol_layer_vis[4], false, "preset applied on the press")
	t.eq(parts.global.symbol_layer_vis[7], true, "preset's own value for layer 7")
	_frames(parts, UI.QUIET_FRAMES + 5)
	t.eq(parts.global.symbol_layer_vis[4], false, "kept while the render runs")
	parts.export.is_exporting = false
	_frames(parts, UI.QUIET_FRAMES - 1)
	t.eq(parts.global.symbol_layer_vis[4], false, "kept for a few frames after")
	_frames(parts, 1)
	t.eq(parts.global.symbol_layer_vis[4], true, "restored")
	t.eq(parts.global.symbol_layer_vis[7], false, "the user's own state back")
	t.eq(_row(parts).is_armed(), false, "done")
	_stop(parts)


func test_as_shown_changes_nothing(t):
	var parts = _start("Player")
	_open(parts)
	_press_ok_and_export(parts)
	t.eq(_row(parts).is_armed(), false, "not armed")
	t.eq(parts.global.symbol_layer_vis[4], true, "layer 4 as it was")
	_stop(parts)


func test_cancelled_save_restores(t):
	var parts = _start("Player")
	_open(parts)
	_choose(parts, "Player")
	parts.options.get_ok().emit_signal("button_down")
	parts.options.hide()   # the save dialog was cancelled: no render
	t.eq(parts.global.symbol_layer_vis[4], false, "applied on the press")
	_frames(parts, UI.QUIET_FRAMES)
	t.eq(parts.global.symbol_layer_vis[4], true, "restored with no export")
	_stop(parts)


func test_kept_while_options_or_file_dialog_open(t):
	var parts = _start("Player")
	_open(parts)
	_choose(parts, "Player")
	parts.options.get_ok().emit_signal("button_down")
	_frames(parts, UI.QUIET_FRAMES + 2)
	t.eq(parts.global.symbol_layer_vis[4], false, "kept while the options dialog is up")
	parts.options.hide()
	parts.export.visible = true   # Wonderdraft's own file dialog (not Windows or macOS)
	_frames(parts, UI.QUIET_FRAMES + 2)
	t.eq(parts.global.symbol_layer_vis[4], false, "kept while the file dialog is up")
	parts.export.visible = false
	_frames(parts, UI.QUIET_FRAMES)
	t.eq(parts.global.symbol_layer_vis[4], true, "restored once both are gone")
	_stop(parts)


func test_multiplane_gap_does_not_restore(t):
	var parts = _start("Player")
	_open(parts)
	_choose(parts, "Player")
	_press_ok_and_export(parts)
	_frames(parts, 3)
	parts.export.is_exporting = false   # one part done
	_frames(parts, 1)
	parts.export.is_exporting = true    # the next part
	_frames(parts, 3)
	t.eq(parts.global.symbol_layer_vis[4], false, "kept between parts")
	parts.export.is_exporting = false
	_frames(parts, UI.QUIET_FRAMES)
	t.eq(parts.global.symbol_layer_vis[4], true, "restored after the last part")
	_stop(parts)


func test_another_mods_export_button_applies_too(t):
	var parts = _start("Player")
	# Another mod's button in the dialog's row, added after the mod attached
	# (as a type-adding export mod does).
	var other = parts.options.add_button("Export", true, "other_export")
	_open(parts)
	_choose(parts, "Player")
	other.emit_signal("button_down")
	t.eq(parts.global.symbol_layer_vis[4], false, "applied on the other button")
	parts.options.hide()
	parts.export.is_exporting = true
	_frames(parts, 2)
	parts.export.is_exporting = false
	_frames(parts, UI.QUIET_FRAMES)
	t.eq(parts.global.symbol_layer_vis[4], true, "restored")
	_stop(parts)


# Enter on the focused OK button presses it from the keyboard: Godot 3.0's
# button emits button_down for ui_accept too, so the preset is applied.
func test_enter_on_ok_applies(t):
	var parts = _start("Player")
	_open(parts)
	_choose(parts, "Player")
	var ev = InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	parts.options.get_ok()._gui_input(ev)
	t.eq(parts.global.symbol_layer_vis[4], false, "applied on Enter")
	_stop(parts)


func test_cancel_button_does_not_apply(t):
	var parts = _start("Player")
	_open(parts)
	_choose(parts, "Player")
	parts.options.get_cancel().emit_signal("button_down")
	t.eq(parts.global.symbol_layer_vis[4], true, "nothing applied")
	t.eq(_row(parts).is_armed(), false, "not armed")
	_stop(parts)


func test_choice_kept_and_falls_back_when_gone(t):
	var parts = _start("Player")
	parts.m.save_current_as_preset("GM")
	_open(parts)
	_choose(parts, "GM")
	parts.options.hide()
	_open(parts)
	t.eq(_row(parts).selected_name(), "GM", "kept on reopening")
	parts.m.delete_preset("GM")
	_open(parts)
	t.eq(_row(parts).option().selected, 0, "As shown once it is gone")
	t.eq(_row(parts).selected_name(), "", "no preset")
	_stop(parts)


func test_runs_without_export_dialogs(t):
	var parts = Fake.setup(_root())
	var m = Main.new()
	m._cartouche_init(_info())
	_root().add_child(m)
	m._process(0.016)
	t.eq(m.is_attached(), true, "attached without export dialogs")
	_root().remove_child(m)
	m.free()
	Fake.teardown(parts)
