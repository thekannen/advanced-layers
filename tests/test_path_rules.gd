extends Reference

const PR = preload("res://advanced-layers/path_rules.gd")

var records = []
var saves = 0


func _flags(hidden_index):
	var v = []
	for i in range(11):
		v.append(i != hidden_index)
	return v


func _locks(locked_index):
	var v = []
	for i in range(11):
		v.append(i == locked_index)
	return v


func _all(value):
	var v = []
	for i in range(11):
		v.append(value)
	return v


func _path(z, id):
	var p = Node2D.new()
	p.z_index = z
	p.set_meta("id", id)
	return p


func _save(p):
	saves += 1
	return {"z_index": p.z_index}


func _record(old, new):
	records.append({"old": old, "new": new})


func test_should_show(t):
	var vis = _flags(4)
	t.eq(PR.should_show(501, vis, true), false, "hidden layer, enabled")
	t.eq(PR.should_show(501, vis, false), true, "hidden layer, disabled")
	t.eq(PR.should_show(500, vis, true), true, "shown layer")
	t.eq(PR.should_show(0, _all(false), true), true, "native below")
	t.eq(PR.should_show(999, _all(false), true), true, "native over")
	t.eq(PR.is_locked(502, _locks(3), true), true, "locked layer")
	t.eq(PR.is_locked(502, _locks(3), false), false, "lock disabled")
	t.eq(PR.is_locked(999, _all(true), true), false, "native never locked")


func test_apply_visibility_counts_changes(t):
	var a = _path(501, 1)
	var b = _path(500, 2)
	var c = _path(0, 3)
	var paths = [a, b, c]
	var vis = _flags(4)
	t.eq(PR.apply_visibility(paths, vis, true), 1, "one changed")
	t.eq(a.visible, false, "+1 hidden")
	t.eq(b.visible, true, "Default shown")
	t.eq(c.visible, true, "native shown")
	t.eq(PR.apply_visibility(paths, vis, true), 0, "second call no change")
	for p in paths:
		p.free()


func test_filter_selection_hidden_and_locked(t):
	var hidden = _path(501, 1)
	var locked = _path(502, 2)
	var normal = _path(500, 3)
	var sel = {hidden: true, locked: true, normal: true}
	t.eq(PR.filter_selection(sel, _flags(4), _locks(3), true), 2, "two removed")
	t.eq(sel.size(), 1, "one remains")
	t.ok(sel.has(normal), "normal remains")
	for p in [hidden, locked, normal]:
		p.free()


func test_filter_selection_disabled_layers(t):
	var hidden = _path(501, 1)
	var locked = _path(502, 2)
	var normal = _path(500, 3)
	var sel = {hidden: true, locked: true, normal: true}
	t.eq(PR.filter_selection(sel, _flags(4), _locks(3), false), 0, "none removed")
	t.eq(sel.size(), 3, "all remain")
	for p in [hidden, locked, normal]:
		p.free()


func test_relayer_records_once(t):
	records = []
	var a = _path(0, 10)
	var b = _path(0, 11)
	var c = _path(501, 12)
	var n = PR.relayer([a, b, c], 501, funcref(self, "_save"), funcref(self, "_record"))
	t.eq(n, 2, "two changed")
	t.eq(records.size(), 1, "one record")
	t.eq(records[0].old[10].z_index, 0, "old a")
	t.eq(records[0].old[11].z_index, 0, "old b")
	t.eq(records[0].new[10].z_index, 501, "new a")
	t.eq(records[0].new[11].z_index, 501, "new b")
	t.eq(records[0].old.has(12), false, "unchanged not recorded")
	t.eq(a.z_index, 501, "a moved")
	for p in [a, b, c]:
		p.free()


func test_relayer_no_change_no_record(t):
	records = []
	var a = _path(501, 1)
	var n = PR.relayer([a], 501, funcref(self, "_save"), funcref(self, "_record"))
	t.eq(n, 0, "none changed")
	t.eq(records.size(), 0, "no record")
	a.free()


func test_old_map_untouched(t):
	var a = _path(0, 1)
	var b = _path(999, 2)
	t.eq(PR.apply_visibility([a, b], _all(false), true), 0, "nothing changed")
	t.eq(a.visible, true, "below visible")
	t.eq(b.visible, true, "over visible")
	t.eq(a.z_index, 0, "below z kept")
	t.eq(b.z_index, 999, "over z kept")
	a.free()
	b.free()
