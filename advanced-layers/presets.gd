extends Reference
# Named sets of layer visibility, and the name of the sidecar file they live in.

const SCHEMA = 1
const LAYER_COUNT = 11
const SIDECAR_EXT = ".layers.json"

# Array of {name: String, visibility: Array of 11 bools}
var items = []


static func _valid_visibility(v):
	if typeof(v) != TYPE_ARRAY or v.size() != LAYER_COUNT:
		return false
	for b in v:
		if typeof(b) != TYPE_BOOL:
			return false
	return true


func _index_of(name):
	for i in range(items.size()):
		if items[i].name == name:
			return i
	return -1


func add(name, visibility):
	if typeof(name) != TYPE_STRING or name == "":
		return false
	if _index_of(name) != -1:
		return false
	if not _valid_visibility(visibility):
		return false
	items.append({"name": name, "visibility": visibility.duplicate()})
	return true


func rename(old_name, new_name):
	if typeof(new_name) != TYPE_STRING or new_name == "":
		return false
	var i = _index_of(old_name)
	if i == -1:
		return false
	if old_name != new_name and _index_of(new_name) != -1:
		return false
	items[i].name = new_name
	return true


func remove(name):
	var i = _index_of(name)
	if i == -1:
		return false
	items.remove(i)
	return true


func find(name):
	var i = _index_of(name)
	if i == -1:
		return null
	return items[i]


func names():
	var out = []
	for it in items:
		out.append(it.name)
	return out


func to_dict():
	var copy = []
	for it in items:
		copy.append({"name": it.name, "visibility": it.visibility.duplicate()})
	return {"schema": SCHEMA, "presets": copy}


func load_dict(d):
	items = []
	if typeof(d) != TYPE_DICTIONARY:
		return {"ok": false, "error": "not a dictionary"}
	if not d.has("schema") or (typeof(d["schema"]) != TYPE_INT and typeof(d["schema"]) != TYPE_REAL) or d["schema"] != SCHEMA:
		return {"ok": false, "error": "unsupported schema"}
	if not d.has("presets") or typeof(d["presets"]) != TYPE_ARRAY:
		return {"ok": false, "error": "presets is not an array"}
	var loaded = []
	var seen = {}
	for e in d["presets"]:
		if typeof(e) != TYPE_DICTIONARY or not e.has("name") or not e.has("visibility"):
			return {"ok": false, "error": "bad preset entry"}
		if typeof(e["name"]) != TYPE_STRING:
			return {"ok": false, "error": "preset name is not a string"}
		if not _valid_visibility(e["visibility"]):
			return {"ok": false, "error": "preset visibility must be 11 booleans"}
		if e["name"] == "" or seen.has(e["name"]):
			return {"ok": false, "error": "empty or duplicate preset name"}
		seen[e["name"]] = true
		loaded.append({"name": e["name"], "visibility": e["visibility"].duplicate()})
	items = loaded
	return {"ok": true, "error": ""}


# Map path with its last extension replaced by ".layers.json". Folders may contain dots.
static func sidecar_path(map_path):
	if typeof(map_path) != TYPE_STRING or map_path == "":
		return ""
	var slash = max(map_path.find_last("/"), map_path.find_last(char(92)))
	var dot = map_path.find_last(".")
	if dot > slash + 1:
		return map_path.substr(0, dot) + SIDECAR_EXT
	return map_path + SIDECAR_EXT
