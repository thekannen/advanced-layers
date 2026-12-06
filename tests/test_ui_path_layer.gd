extends Reference

const Main = preload("res://advanced-layers/main.gd")
const UI = preload("res://advanced-layers/ui_path_layer.gd")
const Fake = preload("res://tests/fixtures/fake_wd.gd")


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


func _control(parts):
	return parts.panel.get_node(UI.NODE_NAME)


func _pick(control, z):
	var option = control.option()
	for i in range(option.get_item_count()):
		if option.get_item_id(i) == z:
			option.select(i)
			control._on_item_selected(i)
			return true
	return false


func _shown_z(control):
	var option = control.option()
	if option.get_selected_id() == UI.NO_Z:
		return null
	return option.get_selected_id()


func test_inserted_after_in_front_row(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m._process(0.016)
	var panel = parts.panel
	var c = _control(parts)
	t.eq(c.get_parent(), panel, "in the path panel")
	t.eq(c.get_index(), panel.in_front.get_index() + 1, "directly after the in_front row")
	t.eq(panel.get_child(c.get_index() + 1), panel.delete, "the next row is unchanged")
	t.eq(c.option().get_item_count(), 13, "over, 11 layers, below; no placeholder")
	t.eq(c.option().get_item_text(0), "Over symbols", "first item, as things stack")
	t.eq(c.option().get_item_text(1), "L0", "layer names from Wonderdraft")
	t.eq(c.option().get_item_id(12), 0, "last item is below symbols")
	_drop(m)
	Fake.teardown(parts)


func test_reattach_leaves_one_control(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m._process(0.016)
	m._attach_path_layer()
	var n = 0
	for child in parts.panel.get_children():
		if child.name.begins_with(UI.NODE_NAME):
			n += 1
	t.eq(n, 1, "exactly one control after two attaches")
	t.eq(parts.panel.get_child_count(), 4, "color row, in_front, layer, delete")
	_drop(m)
	Fake.teardown(parts)


func test_draw_mode_sets_active_z(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m._process(0.016)
	var c = _control(parts)
	t.ok(_pick(c, 503), "item for +2 found")
	t.eq(m.active_z, 503, "active_z follows the choice")
	t.eq(parts.canvas.draw_path.draw_in_front, false, "native switch off for a layer")
	_pick(c, 999)
	t.eq(m.active_z, 999, "over symbols")
	t.eq(parts.canvas.draw_path.draw_in_front, true, "native switch on")
	t.eq(parts.panel.in_front.pressed, true, "native checkbox follows")
	_pick(c, 0)
	t.eq(parts.canvas.draw_path.draw_in_front, false, "native switch off for below")
	t.eq(parts.panel.in_front.pressed, false, "native checkbox follows below")
	t.eq(parts.canvas.history.records.size(), 0, "draw mode writes no history")
	_drop(m)
	Fake.teardown(parts)


func test_rename_while_shown_updates_names(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m._process(0.016)
	var c = _control(parts)
	c._was_visible = true
	_pick(c, 503)
	parts.global.symbol_layer_names[2] = "Trade"
	c._process(0.016)
	t.eq(c.option().get_item_text(3), "Trade", "new name shown without reopening the panel")
	t.eq(_shown_z(c), 503, "choice kept")
	parts.global.symbol_layer_names[2] = ""
	c._process(0.016)
	t.eq(c.option().get_item_text(3), "+3", "blank name shows the default label")
	_drop(m)
	Fake.teardown(parts)


func test_draw_mode_follows_native_switch(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m._process(0.016)
	var c = _control(parts)
	m.set_active_z(503)
	parts.canvas.draw_path.draw_in_front = true   # the native checkbox, toggled
	c._was_visible = true
	c._process(0.016)
	t.eq(m.active_z, 999, "active_z follows the native switch on")
	t.eq(_shown_z(c), 999, "control shows over symbols")
	parts.canvas.draw_path.draw_in_front = false
	c._process(0.016)
	t.eq(m.active_z, 0, "and off")
	_drop(m)
	Fake.teardown(parts)


func test_move_mode_relayers_selection(t):
	var parts = Fake.setup(_root())
	var a = Fake.add_path(parts, 0, 1)
	var b = Fake.add_path(parts, 999, 2)
	var m = _new_main()
	m._process(0.016)
	parts.canvas.current_tool = parts.canvas.move_path
	parts.canvas.move_path.selected = {a: true, b: true}
	var c = _control(parts)
	t.ok(_pick(c, 505 - 10), "item for -5 found")
	t.eq(a.z_index, 495, "to the -5 layer z")
	t.eq(b.z_index, 495, "second path too")
	t.eq(parts.canvas.history.records.size(), 1, "one history record")
	t.eq(m.active_z, 0, "move mode leaves the draw layer alone")
	t.eq(_shown_z(c), 495, "control shows the new common z")
	_drop(m)
	Fake.teardown(parts)


func test_shows_common_z_or_nothing_when_mixed(t):
	var parts = Fake.setup(_root())
	var a = Fake.add_path(parts, 503, 1)
	var b = Fake.add_path(parts, 503, 2)
	var d = Fake.add_path(parts, 999, 3)
	var m = _new_main()
	m._process(0.016)
	var c = _control(parts)
	c._was_visible = true
	parts.canvas.current_tool = parts.canvas.move_path
	parts.canvas.move_path.selected = {a: true, b: true}
	c._process(0.016)
	t.eq(_shown_z(c), 503, "common z")
	parts.canvas.move_path.selected = {a: true, d: true}
	c._process(0.016)
	t.eq(_shown_z(c), null, "mixed shows no layer")
	var o = c.option()
	t.eq(o.get_item_text(o.selected), "Mixed", "mixed selection says so")
	t.eq(o.is_item_disabled(o.selected), true, "Mixed cannot be chosen")
	parts.canvas.move_path.selected = {d: true}
	c._process(0.016)
	t.eq(_shown_z(c), 999, "one over-symbols path")
	t.eq(o.get_item_count(), 13, "Mixed gone once the selection agrees")
	parts.canvas.current_tool = null
	m.set_active_z(502)
	c._process(0.016)
	t.eq(_shown_z(c), 502, "back to draw mode shows active_z")
	_drop(m)
	Fake.teardown(parts)


func test_selection_key_is_cheap_and_changes(t):
	var parts = Fake.setup(_root())
	var a = Fake.add_path(parts, 503, 1)
	var b = Fake.add_path(parts, 503, 2)
	parts.canvas.move_path.selected = {}
	var k0 = UI.selection_key()
	parts.canvas.move_path.selected = {a: true}
	var k1 = UI.selection_key()
	parts.canvas.move_path.selected = {b: true}
	var k2 = UI.selection_key()
	parts.canvas.move_path.selected = {a: true, b: true}
	var k3 = UI.selection_key()
	t.ok(k0 != k1 and k1 != k2 and k2 != k3 and k1 != k3, "size and ids both matter")
	t.eq(UI.selection_key(), k3, "stable for the same selection")
	Fake.teardown(parts)


func test_attach_resyncs_native_switch(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m.active_z = 999   # chosen before the map was reopened
	m._process(0.016)
	t.eq(parts.canvas.draw_path.draw_in_front, true, "rebuilt Draw_Path brought back in step")
	_drop(m)
	Fake.teardown(parts)


func _click(button):
	var ev = InputEventMouseButton.new()
	ev.button_index = BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(5, 5)
	ev.global_position = Vector2(5, 5)
	button._gui_input(ev)
	var up = ev.duplicate()
	up.pressed = false
	button._gui_input(up)


# Wonderdraft's own wiring stays: the box's "toggled" goes to the native
# handler, so a user click and a tool that emits "toggled" both reach it, and
# the mod's code-driven box changes do not (no signal from a code set).
func test_in_front_native_wiring_kept(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m._process(0.016)
	m._attach_path_layer()
	var b = parts.panel.in_front
	b.rect_size = Vector2(100, 30)
	t.eq(b.is_connected("toggled", parts.panel, "_on_In_Front_CheckButton_toggled"), true, "native toggled link kept")
	t.eq(b.get_signal_connection_list("pressed").size(), 0, "nothing added on pressed")
	m.set_in_front_box(true)
	t.eq(parts.panel.native_calls.size(), 0, "code-driven change does not reach native")
	b.emit_signal("toggled", false)   # as a tool ticking the box does
	t.eq(parts.panel.native_calls, [false], "a toggled emission reaches native")
	_click(b)   # user click: pressed true -> false
	t.eq(parts.panel.native_calls, [false, false], "a user click reaches native once with the new state")
	_drop(m)
	Fake.teardown(parts)


func test_box_matches_every_choice(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m._process(0.016)
	var c = _control(parts)
	_pick(c, 999)
	t.eq(parts.panel.in_front.pressed, true, "over symbols checks the box")
	_pick(c, 503)
	t.eq(parts.panel.in_front.pressed, false, "a layer unchecks it")
	t.eq(parts.canvas.draw_path.draw_in_front, false, "native flag off")
	_drop(m)
	Fake.teardown(parts)


func test_attach_with_over_symbols_checks_box(t):
	var parts = Fake.setup(_root())
	var m = Main.new()
	m._cartouche_init(_info())
	m.active_z = 999
	_root().add_child(m)
	m._process(0.016)
	t.eq(parts.panel.in_front.pressed, true, "rebuilt panel's box checked")
	_drop(m)
	Fake.teardown(parts)


func test_undo_of_same_selection_refreshes(t):
	var parts = Fake.setup(_root())
	var a = Fake.add_path(parts, 503, 1)
	var m = _new_main()
	m._process(0.016)
	var c = _control(parts)
	c._was_visible = true
	parts.canvas.current_tool = parts.canvas.move_path
	parts.canvas.move_path.selected = {a: true}
	c._process(0.016)
	t.eq(_shown_z(c), 503, "before")
	a.z_index = 500   # an undo changes z, same node, same selection
	c._process(0.016)
	t.eq(_shown_z(c), 500, "control follows the undone z")
	_drop(m)
	Fake.teardown(parts)


func test_relayer_sets_in_front_meta(t):
	var parts = Fake.setup(_root())
	var a = Fake.add_path(parts, 999, 1)
	a.set_meta("draw_in_front", true)
	var b = Fake.add_path(parts, 0, 2)
	b.set_meta("draw_in_front", false)
	var m = _new_main()
	m._process(0.016)
	parts.canvas.move_path.selected = {a: true, b: true}
	m.relayer_selection(503)
	t.eq(a.get_meta("draw_in_front"), false, "road re-layered from 999 no longer reads as over")
	m.relayer_selection(999)
	t.eq(a.get_meta("draw_in_front"), true, "and 999 sets it")
	t.eq(b.get_meta("draw_in_front"), true, "for every selected path")
	_drop(m)
	Fake.teardown(parts)


func test_refresh_emits_no_item_selected(t):
	var parts = Fake.setup(_root())
	var m = _new_main()
	m._process(0.016)
	var c = _control(parts)
	var sink = Sink.new()
	c.option().connect("item_selected", sink, "got")
	c.refresh()
	c.refresh_names()
	parts.canvas.current_tool = parts.canvas.move_path
	c.refresh()
	t.eq(sink.count, 0, "refresh and refresh_names never emit item_selected")
	_drop(m)
	Fake.teardown(parts)


class Sink extends Reference:
	var count = 0

	func got(i):
		count += 1
