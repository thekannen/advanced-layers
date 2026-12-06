extends Reference
# Reads and writes the presets sidecar file beside a map. A broken or foreign
# file is reported, never fatal: read always returns a usable Presets.

const Presets = preload("presets.gd")


static func _result(ok, presets, missing, error):
	return {"ok": ok, "presets": presets, "missing": missing, "error": error}


static func _read_file(path):
	var f = File.new()
	if f.open(path, File.READ) != OK:
		return _result(false, Presets.new(), false, "cannot open " + path)
	var text = f.get_as_text()
	f.close()
	var parsed = parse_json(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return _result(false, Presets.new(), false, "not a presets file (not a JSON object)")
	var presets = Presets.new()
	var loaded = presets.load_dict(parsed)
	if not loaded.ok:
		return _result(false, Presets.new(), false, str(loaded.error))
	return _result(true, presets, false, "")


# A missing file is fine. If only a .bak survives (a write crashed between its
# two renames), that is the sidecar; it is read but no file is changed.
static func read(path):
	var f = File.new()
	if f.file_exists(path):
		return _read_file(path)
	if f.file_exists(path + ".bak"):
		return _read_file(path + ".bak")
	return _result(true, Presets.new(), true, "")


# Returns OK, ERR_FILE_CANT_WRITE (new data not safely written; the old file is
# untouched) or ERR_CANT_CREATE (could not put the old file back after a failed
# replace) or the engine's own error code.
static func write(path, presets):
	var tmp = path + ".tmp"
	var bak = path + ".bak"
	var d = Directory.new()
	var f = File.new()
	# Only a .bak survives from a crashed write: it is the last good copy.
	if not f.file_exists(path) and f.file_exists(bak):
		var rec = d.rename(bak, path)
		if rec != OK:
			return rec
	if f.file_exists(tmp):
		d.remove(tmp)
	var text = to_json(presets.to_dict())
	var err = f.open(tmp, File.WRITE)
	if err != OK:
		return err
	f.store_string(text)
	f.close()
	# Check the new file landed whole before the old one is moved aside.
	var check = File.new()
	var good = check.open(tmp, File.READ) == OK
	if good:
		good = check.get_as_text() == text
		check.close()
	if not good:
		d.remove(tmp)
		return ERR_FILE_CANT_WRITE
	var had_old = f.file_exists(path)
	if had_old:
		# path exists, so any .bak is stale
		if f.file_exists(bak):
			d.remove(bak)
		err = d.rename(path, bak)
		if err != OK:
			d.remove(tmp)
			return err
	err = d.rename(tmp, path)
	if err != OK:
		if had_old and d.rename(bak, path) != OK:
			return ERR_CANT_CREATE
		d.remove(tmp)
		return err
	if had_old:
		d.remove(bak)
	return OK
