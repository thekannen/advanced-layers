extends Reference
# Detects a finished save of the user's map from per-frame state.
# Pure state: the caller passes the facts in, nothing here touches files.

var _was_saving = false
var _seen_path = ""     # map path on the last frame with is_saving false
var _seen_mtime = 0     # its mtime then
var _start_path = ""    # map path on the frame is_saving went true


# Returns the map path when a save of the map just finished (once, on the
# frame is_saving falls), else "". An auto-backup also toggles is_saving but
# leaves the map's path and mtime alone, so it returns "".
func step(is_saving, map_path, map_mtime):
	if is_saving:
		if not _was_saving:
			_start_path = map_path
		_was_saving = true
		return ""
	var result = ""
	if _was_saving and map_path != "":
		if map_path != _seen_path or map_path != _start_path or map_mtime != _seen_mtime:
			result = map_path
	_was_saving = false
	_seen_path = map_path
	_seen_mtime = map_mtime
	return result
