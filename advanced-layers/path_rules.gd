extends Reference
# Visibility, lock and re-layering rules for paths on the 11 Advanced Layers.
# Pure rules over Node2D-like paths (z_index, visible); the live wiring calls
# these. Paths on native z values (0 and 999) are never touched.

const LayerMath = preload("layer_math.gd")


static func should_show(z, vis, enabled):
	if not enabled:
		return true
	var layer = LayerMath.layer_for_z(z)
	if layer == LayerMath.NONE:
		return true
	return vis[layer] != false


static func is_locked(z, lock, enabled):
	if not enabled:
		return false
	var layer = LayerMath.layer_for_z(z)
	if layer == LayerMath.NONE:
		return false
	return lock[layer] == true


static func apply_visibility(paths, vis, enabled):
	var changed = 0
	for p in paths:
		var want = should_show(p.z_index, vis, enabled)
		if p.visible != want:
			p.visible = want
			changed += 1
	return changed


static func filter_selection(selected, vis, lock, enabled):
	var doomed = []
	for p in selected.keys():
		if not should_show(p.z_index, vis, enabled) or is_locked(p.z_index, lock, enabled):
			doomed.append(p)
	for p in doomed:
		selected.erase(p)
	return doomed.size()


static func relayer(paths, z, save_fn, record_fn):
	var old = {}
	var new = {}
	var changed = 0
	for p in paths:
		if p.z_index == z:
			continue
		var id = p.get_meta("id")
		old[id] = save_fn.call_func(p)
		p.z_index = z
		new[id] = save_fn.call_func(p)
		changed += 1
	if changed > 0:
		record_fn.call_func(old, new)
	return changed
