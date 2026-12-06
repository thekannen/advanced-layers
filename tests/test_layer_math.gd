extends Reference

const LM = preload("res://advanced-layers/layer_math.gd")


func test_z_for_layer(t):
	t.eq(LM.z_for_layer(5), 500, "Default")
	t.eq(LM.z_for_layer(0), 505, "+5")
	t.eq(LM.z_for_layer(10), 495, "-5")


func test_layer_for_z(t):
	t.eq(LM.layer_for_z(501), 4, "+1")
	t.eq(LM.layer_for_z(0), LM.NONE, "native below")
	t.eq(LM.layer_for_z(999), LM.NONE, "native over")
	t.eq(LM.layer_for_z(506), LM.NONE, "out of range")


func test_choices(t):
	var c = LM.choices(["+5", "+4", "+3", "+2", "+1", "Default", "-1", "-2", "-3", "-4", "-5"])
	t.eq(c.size(), 13, "below + 11 + over")
	t.eq(c[0].z, 999, "first is over, as things stack")
	t.eq(c[6].label, "Default", "names in index order")
	t.eq(c[6].z, 500, "Default z")
	t.eq(c[12].z, 0, "last is below")


func test_layer_bounds_and_round_trip(t):
	t.eq(LM.layer_for_z(505), 0, "+5 is the top layer")
	t.eq(LM.layer_for_z(495), 10, "-5 is the bottom layer")
	t.eq(LM.layer_for_z(494), LM.NONE, "below -5")
	t.eq(LM.is_layer_z(495), true, "-5 is a layer z")
	t.eq(LM.is_layer_z(494), false, "494 is not")
	for i in range(LM.LAYER_COUNT):
		t.eq(LM.layer_for_z(LM.z_for_layer(i)), i, "round trip %d" % i)


func test_default_names(t):
	t.eq(LM.default_name(0), "+5", "top")
	t.eq(LM.default_name(4), "+1", "+1")
	t.eq(LM.default_name(5), "Default", "middle")
	t.eq(LM.default_name(10), "-5", "bottom")


func test_choices_fill_blank_and_missing_names(t):
	var c = LM.choices(["Secrets", "", "  ", "+2"])
	t.eq(c.size(), 13, "always 11 layers")
	t.eq(c[1].label, "Secrets", "a name is kept")
	t.eq(c[2].label, "+4", "blank name shows the default")
	t.eq(c[3].label, "+3", "spaces-only name shows the default")
	t.eq(c[6].label, "Default", "missing names show the default")
	t.eq(c[11].z, 495, "z unaffected")
	var long = []
	for i in range(14):
		long.append("L%d" % i)
	t.eq(LM.choices(long).size(), 13, "extra names ignored")
