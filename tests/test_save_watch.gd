extends Reference

const SW = preload("res://advanced-layers/save_watch.gd")


func test_plain_save(t):
	var w = SW.new()
	t.eq(w.step(false, "A", 10), "", "idle")
	t.eq(w.step(true, "A", 10), "", "saving")
	t.eq(w.step(false, "A", 20), "A", "finished")
	t.eq(w.step(false, "A", 20), "", "only once")


func test_save_as(t):
	var w = SW.new()
	w.step(false, "A", 10)
	t.eq(w.step(true, "B", 0), "", "saving")
	t.eq(w.step(false, "B", 30), "B", "new path")


func test_backup_ignored(t):
	var w = SW.new()
	w.step(false, "A", 10)
	w.step(true, "A", 10)
	t.eq(w.step(false, "A", 10), "", "backup")


func test_first_save_of_new_map(t):
	var w = SW.new()
	w.step(false, "", 0)
	w.step(true, "C", 0)
	t.eq(w.step(false, "C", 5), "C", "first save")


func test_no_save_no_event(t):
	var w = SW.new()
	var hits = 0
	for i in range(10):
		if w.step(false, "A", 10) != "":
			hits += 1
	t.eq(hits, 0, "no events")


func test_two_saves_in_a_row(t):
	var w = SW.new()
	w.step(false, "A", 10)
	w.step(true, "A", 10)
	t.eq(w.step(false, "A", 20), "A", "first")
	w.step(true, "A", 20)
	t.eq(w.step(false, "A", 30), "A", "second")


func test_empty_path_on_falling_edge(t):
	var w = SW.new()
	w.step(false, "A", 10)
	w.step(true, "A", 10)
	t.eq(w.step(false, "", 0), "", "empty path")
