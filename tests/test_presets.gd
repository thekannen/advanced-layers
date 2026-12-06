extends Reference

const Presets = preload("res://advanced-layers/presets.gd")


func _vis(on):
	var v = []
	for i in range(11):
		v.append(on)
	return v


func test_add_and_find(t):
	var p = Presets.new()
	t.eq(p.add("Roads only", _vis(true)), true, "add ok")
	t.eq(p.names(), ["Roads only"], "names")
	var f = p.find("Roads only")
	t.eq(f.name, "Roads only", "found name")
	t.eq(f.visibility.size(), 11, "found visibility")
	t.eq(p.find("Nope"), null, "missing is null")


func test_add_rejects_duplicate_and_bad_visibility(t):
	var p = Presets.new()
	t.eq(p.add("A", _vis(true)), true, "first")
	t.eq(p.add("A", _vis(false)), false, "duplicate")
	t.eq(p.add("", _vis(true)), false, "empty name")
	t.eq(p.add("B", [true, false, true, true, true, true, true, true, true, true]), false, "10 bools")
	var bad = _vis(true)
	bad[3] = "yes"
	t.eq(p.add("C", bad), false, "string in array")
	t.eq(p.add("D", "nope"), false, "not an array")
	t.eq(p.items.size(), 1, "only the first kept")


func test_rename_and_remove(t):
	var p = Presets.new()
	p.add("A", _vis(true))
	p.add("B", _vis(false))
	t.eq(p.rename("A", "B"), false, "rename onto existing")
	t.eq(p.rename("A", ""), false, "rename to empty")
	t.eq(p.rename("Z", "Y"), false, "rename missing")
	t.eq(p.rename("A", "C"), true, "rename ok")
	t.eq(p.names(), ["C", "B"], "order kept")
	t.eq(p.remove("Z"), false, "remove missing")
	t.eq(p.remove("C"), true, "remove ok")
	t.eq(p.names(), ["B"], "after remove")


func test_round_trip(t):
	var p = Presets.new()
	var v = _vis(true)
	v[2] = false
	p.add("A", v)
	p.add("B", _vis(false))
	var d = p.to_dict()
	t.eq(d.schema, 1, "schema")
	var q = Presets.new()
	var r = q.load_dict(d)
	t.eq(r.ok, true, "load ok")
	t.eq(q.names(), ["A", "B"], "names")
	t.eq(q.find("A").visibility, v, "visibility kept")
	t.eq(q.find("B").visibility, _vis(false), "second visibility")
	# to_dict returns copies
	d.presets[0].visibility[0] = false
	d.presets.clear()
	t.eq(p.items.size(), 2, "items not shared")
	t.eq(p.find("A").visibility[0], true, "visibility not shared")


func test_round_trip_through_json(t):
	var p = Presets.new()
	p.add("A", _vis(true))
	var parsed = parse_json(to_json(p.to_dict()))
	var q = Presets.new()
	t.eq(q.load_dict(parsed).ok, true, "float schema accepted")
	t.eq(q.names(), ["A"], "names")


func test_load_dict_rejects(t):
	var cases = [
		"text",
		{"schema": 2, "presets": []},
		{"schema": 1, "presets": {}},
		{"schema": 1, "presets": [{"name": "A", "visibility": [true]}]},
		{"schema": 1, "presets": [{"name": 5, "visibility": [true, true, true, true, true, true, true, true, true, true, true]}]},
		{"presets": []},
	]
	for c in cases:
		var p = Presets.new()
		p.add("Keep", _vis(true))
		var r = p.load_dict(c)
		t.eq(r.ok, false, "rejects " + str(c))
		t.ok(r.error != "", "error set for " + str(c))
		t.eq(p.items.size(), 0, "items empty after failure " + str(c))


func test_load_dict_ignores_unknown_keys(t):
	var p = Presets.new()
	var r = p.load_dict({"schema": 1, "presets": [], "extra": 1})
	t.eq(r.ok, true, "ok")


func test_sidecar_path(t):
	t.eq(Presets.sidecar_path("C:/maps/World.wonderdraft_map"), "C:/maps/World.layers.json", "plain")
	t.eq(Presets.sidecar_path("C:/my.maps/World.wonderdraft_map"), "C:/my.maps/World.layers.json", "dots in folder")
	t.eq(Presets.sidecar_path("C:/my.maps/World"), "C:/my.maps/World.layers.json", "no extension")
	t.eq(Presets.sidecar_path("C:/my.maps/World.a.b"), "C:/my.maps/World.a.layers.json", "last extension only")
	var bs = char(92)
	t.eq(Presets.sidecar_path("C:" + bs + "my.maps" + bs + "World.x"), "C:" + bs + "my.maps" + bs + "World.layers.json", "backslashes")
	t.eq(Presets.sidecar_path(""), "", "empty")
	t.eq(Presets.sidecar_path(null), "", "null")


func test_load_dict_rejects_empty_and_duplicate_names(t):
	for c in [
		{"schema": 1, "presets": [{"name": "", "visibility": _vis(true)}]},
		{"schema": 1, "presets": [{"name": "A", "visibility": _vis(true)}, {"name": "A", "visibility": _vis(false)}]},
	]:
		var p = Presets.new()
		var r = p.load_dict(c)
		t.eq(r.ok, false, "rejects " + str(c))
		t.eq(p.items.size(), 0, "nothing loaded")


func test_rename_to_same_name(t):
	var p = Presets.new()
	p.add("A", _vis(true))
	p.add("B", _vis(false))
	t.eq(p.rename("A", "A"), true, "renaming to itself is allowed")
	t.eq(p.names(), ["A", "B"], "unchanged")
