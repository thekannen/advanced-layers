extends Reference
# Maps the 11 Advanced Layers (index 0 = "+5" ... index 10 = "-5") to the
# path z_index values Wonderdraft uses. Pure functions, no scene access.

const LAYER_COUNT = 11
const NATIVE_BELOW = 0
const NATIVE_OVER = 999
const PATHS_BASE = 500
const LAYER_OFFSET = 5
const NONE = -1


static func z_for_layer(index):
	return PATHS_BASE + LAYER_OFFSET - index


static func layer_for_z(z):
	var index = PATHS_BASE + LAYER_OFFSET - z
	if index < 0 or index >= LAYER_COUNT:
		return NONE
	return index


static func is_layer_z(z):
	return layer_for_z(z) != NONE


# Wonderdraft's own label for a layer: "+5" ... "+1", "Default", "-1" ... "-5".
static func default_name(index):
	var n = LAYER_OFFSET - index
	if n == 0:
		return "Default"
	if n > 0:
		return "+" + str(n)
	return str(n)


# Top to bottom as things stack on the map, like Wonderdraft's Layers panel:
# over symbols, +5 ... -5, below symbols. Always 11 layers: a missing or blank
# name shows the layer's default label.
static func choices(layer_names):
	var result = []
	result.append({"label": "Over symbols", "z": NATIVE_OVER})
	for i in range(LAYER_COUNT):
		var label = ""
		if i < layer_names.size() and typeof(layer_names[i]) == TYPE_STRING:
			label = layer_names[i]
		if label.strip_edges() == "":
			label = default_name(i)
		result.append({"label": label, "z": z_for_layer(i)})
	result.append({"label": "Below symbols", "z": NATIVE_BELOW})
	return result
