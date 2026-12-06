extends Reference

const Sidecar = preload("res://advanced-layers/sidecar.gd")
const Presets = preload("res://advanced-layers/presets.gd")


func _dir():
	return OS.get_user_data_dir() + "/al-tests/"


func _fresh():
	_clean()
	var d = Directory.new()
	d.make_dir_recursive(_dir())
	return _dir() + "map.layers.json"


func _clean():
	var d = Directory.new()
	if d.open(_dir()) != OK:
		return
	d.list_dir_begin(true, true)
	var f = d.get_next()
	while f != "":
		d.remove(_dir() + f)
		f = d.get_next()
	d.list_dir_end()
	d.remove(_dir())


func _vis(on):
	var v = []
	for i in range(11):
		v.append(on)
	return v


func _put(path, text):
	var f = File.new()
	f.open(path, File.WRITE)
	f.store_string(text)
	f.close()


func test_missing_is_ok_and_empty(t):
	var path = _fresh()
	var r = Sidecar.read(path)
	t.eq(r.ok, true, "ok")
	t.eq(r.missing, true, "missing")
	t.eq(r.presets.items.size(), 0, "empty")
	t.eq(r.error, "", "no error")
	_clean()


func test_write_then_read(t):
	var path = _fresh()
	var p = Presets.new()
	p.add("Roads only", _vis(false))
	t.eq(Sidecar.write(path, p), OK, "write ok")
	var r = Sidecar.read(path)
	t.eq(r.ok, true, "read ok")
	t.eq(r.missing, false, "not missing")
	t.eq(r.presets.names(), ["Roads only"], "names")
	t.eq(r.presets.find("Roads only").visibility, _vis(false), "visibility")
	_clean()


func test_overwrite_keeps_one_file(t):
	var path = _fresh()
	var p = Presets.new()
	p.add("First", _vis(true))
	t.eq(Sidecar.write(path, p), OK, "first write ok")
	var q = Presets.new()
	q.add("Second", _vis(true))
	t.eq(Sidecar.write(path, q), OK, "second write ok")
	var f = File.new()
	t.eq(f.file_exists(path + ".tmp"), false, "no tmp")
	t.eq(f.file_exists(path + ".bak"), false, "no bak")
	t.eq(Sidecar.read(path).presets.names(), ["Second"], "second content")
	_clean()


func test_leftovers_from_a_crashed_write_do_not_block(t):
	var path = _fresh()
	_put(path + ".tmp", "junk")
	var p = Presets.new()
	p.add("A", _vis(true))
	t.eq(Sidecar.write(path, p), OK, "first write ok")
	_put(path + ".tmp", "junk")
	_put(path + ".bak", "junk")
	t.eq(Sidecar.write(path, p), OK, "overwrite ok")
	var f = File.new()
	t.eq(f.file_exists(path + ".tmp"), false, "no tmp")
	t.eq(f.file_exists(path + ".bak"), false, "no bak")
	t.eq(Sidecar.read(path).presets.names(), ["A"], "content")
	_clean()


func test_bad_json_is_error(t):
	var path = _fresh()
	_put(path, "{not json")
	var r = Sidecar.read(path)
	t.eq(r.ok, false, "not ok")
	t.eq(r.missing, false, "not missing")
	t.ok(r.error != "", "has error")
	t.eq(r.presets.items.size(), 0, "empty presets")
	_clean()


func test_wrong_schema_is_error(t):
	var path = _fresh()
	_put(path, to_json({"schema": 99, "presets": []}))
	var r = Sidecar.read(path)
	t.eq(r.ok, false, "wrong schema not ok")
	t.ok(r.error != "", "has error")
	t.eq(r.presets.items.size(), 0, "empty presets")
	_put(path, "[1, 2]")
	t.eq(Sidecar.read(path).ok, false, "array root not ok")
	_clean()


func test_modified_time_changes(t):
	var path = _fresh()
	var p = Presets.new()
	p.add("A", _vis(true))
	Sidecar.write(path, p)
	var f = File.new()
	var first = f.get_modified_time(path)
	OS.delay_msec(1100)
	Sidecar.write(path, p)
	var second = f.get_modified_time(path)
	t.ok(second > first, "modified time increased")
	_clean()


func test_write_into_missing_folder_is_error(t):
	var path = _fresh()
	var bad = _dir() + "nope/map.layers.json"
	var p = Presets.new()
	p.add("A", _vis(true))
	t.ok(Sidecar.write(bad, p) != OK, "error code")
	var f = File.new()
	var d = Directory.new()
	t.eq(f.file_exists(bad), false, "no file")
	t.eq(f.file_exists(bad + ".tmp"), false, "no tmp")
	t.eq(d.dir_exists(_dir() + "nope"), false, "no folder created")
	_clean()


func test_only_bak_present_is_read_and_recovered(t):
	var path = _fresh()
	var p = Presets.new()
	p.add("Survivor", _vis(true))
	Sidecar.write(path, p)
	var d = Directory.new()
	d.rename(path, path + ".bak")
	var r = Sidecar.read(path)
	t.eq(r.ok, true, "read ok")
	t.eq(r.missing, false, "not missing")
	t.eq(r.presets.names(), ["Survivor"], "bak content")
	var f = File.new()
	t.eq(f.file_exists(path), false, "read changed nothing")
	var q = Presets.new()
	q.add("New", _vis(false))
	t.eq(Sidecar.write(path, q), OK, "write ok")
	t.eq(f.file_exists(path + ".bak"), false, "no bak")
	t.eq(f.file_exists(path + ".tmp"), false, "no tmp")
	t.eq(Sidecar.read(path).presets.names(), ["New"], "new content")
	_clean()
