extends Reference


func test_runner_works(t):
	t.eq(1 + 1, 2, "arithmetic")


func _copy(from_path, to_path):
	var src = File.new()
	if src.open(from_path, File.READ) != OK:
		return false
	var text = src.get_as_text()
	src.close()
	var dst = File.new()
	if dst.open(to_path, File.WRITE) != OK:
		return false
	dst.store_string(text)
	dst.close()
	return true


func test_relative_preload_outside_res(t):
	var dir = OS.get_user_data_dir() + "/al-tests/rel/"
	var d = Directory.new()
	d.make_dir_recursive(dir)
	t.ok(_copy("res://tests/fixtures/rel/a.gd", dir + "a.gd"), "copy a.gd")
	t.ok(_copy("res://tests/fixtures/rel/b.gd", dir + "b.gd"), "copy b.gd")
	var script = load(dir + "a.gd")
	t.ok(script != null, "load a.gd by absolute path")
	if script == null:
		return
	t.eq(script.new().value(), 42, "sibling preload resolves")
