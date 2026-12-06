extends VBoxContainer
# The Presets section of Wonderdraft's Layers panel, right after its Layer
# Management switch and shown only while the layer list is (Layer Management
# on): a "Presets" heading, the map's presets in a full-width list (picking
# one applies it) or a note when there are none, then Save (the current eyes
# into the chosen preset), Save as... (a new preset) and a "..." menu
# (Rename..., Delete, Save presets to file..., Load presets from file...).
# Its controls take Wonderdraft's own theme from the panel. All dialogs are
# children of this section, so they go when the panel is rebuilt and never
# outlive the editor they were made for.
# The row, its menu and dialogs were driven live in check E (2026-12-05). In
# the guided lesson the same day, by hand: the name dialog draws in front of
# the panel, and picking to apply, Save and Save presets to file work. The
# replace prompt for a typed name without the extension is unit tested only.

const Presets = preload("presets.gd")
const Sidecar = preload("sidecar.gd")

const NODE_NAME = "AdvancedLayers_Presets"
const WARNING_NAME = "AdvancedLayers_PresetsWarning"
const TIP = "Named combinations of layer visibility, saved beside the map."
const HEADING = "Presets"
const NO_PRESETS = "No presets yet. Use Save as... to make one."
const MENU_RENAME = 0
const MENU_DELETE = 1
const MENU_LOAD = 2
const MENU_EXPORT = 3
const MODE_SAVE = "save"
const MODE_RENAME = "rename"

var _main
var _warning
var _option
var _empty
var _buttons
var _save
var _menu
var _name_dialog
var _name_edit
var _name_note
var _confirm_dialog   # one yes/no prompt for every replace question
var _error_dialog
var _file_dialog
var _export_dialog
var _mode = MODE_SAVE
var _confirm_method = ""   # what a yes to the prompt runs, with _confirm_arg
var _confirm_arg = null


func _init():
	name = NODE_NAME


func setup(main):
	_main = main
	hint_tooltip = TIP
	# The sidecar warning is its own line above the row (a sibling, removed
	# with the row on re-attach) and is shown once per map open.
	_warning = Label.new()
	_warning.name = WARNING_NAME
	_warning.autowrap = true
	_warning.visible = main.sidecar_warning != ""
	_warning.text = main.sidecar_warning
	get_parent().add_child(_warning)
	get_parent().move_child(_warning, get_index())

	add_constant_override("separation", 4)
	var heading = Label.new()
	heading.text = HEADING
	add_child(heading)
	_empty = Label.new()
	_empty.text = NO_PRESETS
	_empty.autowrap = true
	add_child(_empty)
	_option = OptionButton.new()
	_option.size_flags_horizontal = SIZE_EXPAND_FILL
	_option.clip_text = true
	_option.hint_tooltip = "Pick a preset to show and hide the layers it names."
	# The popup's own signal, not item_selected: it also fires when the preset
	# already chosen is picked again, so that re-applies it.
	_option.get_popup().connect("id_pressed", self, "_on_pick")
	add_child(_option)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGN_END
	_buttons.add_constant_override("separation", 6)
	add_child(_buttons)
	_save = Button.new()
	_save.text = "Save"
	_save.hint_tooltip = "Save the layers' current visibility into the chosen preset."
	_save.connect("pressed", self, "_on_save_pressed")
	_buttons.add_child(_save)
	var save_as = Button.new()
	save_as.text = "Save as..."
	save_as.hint_tooltip = "Save the layers' current visibility as a new preset."
	save_as.connect("pressed", self, "_on_save_as_pressed")
	_buttons.add_child(save_as)
	_menu = MenuButton.new()
	_menu.text = "..."
	var popup = _menu.get_popup()
	popup.add_item("Rename...", MENU_RENAME)
	popup.add_item("Delete", MENU_DELETE)
	popup.add_item("Save presets to file...", MENU_EXPORT)
	popup.add_item("Load presets from file...", MENU_LOAD)
	popup.connect("id_pressed", self, "_on_menu")
	_buttons.add_child(_menu)
	var gap = Control.new()   # a little air before the layer list
	gap.rect_min_size = Vector2(0, 6)
	add_child(gap)

	_name_dialog = ConfirmationDialog.new()
	var box = VBoxContainer.new()
	_name_edit = LineEdit.new()
	box.add_child(_name_edit)
	_name_note = Label.new()
	box.add_child(_name_note)
	_name_dialog.add_child(box)
	_name_dialog.connect("confirmed", self, "_on_name_confirmed")
	add_child(_name_dialog)
	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.connect("confirmed", self, "_on_confirmed")
	add_child(_confirm_dialog)
	_error_dialog = AcceptDialog.new()
	_error_dialog.window_title = "Presets"
	add_child(_error_dialog)
	_file_dialog = _make_file_dialog(FileDialog.MODE_OPEN_FILE, "Load presets from file", "load_file")
	_export_dialog = _make_file_dialog(FileDialog.MODE_SAVE_FILE, "Save presets to file", "save_file")

	_main.connect("presets_changed", self, "refresh")
	refresh()


# A file dialog for presets files, a child of this section.
func _make_file_dialog(mode, title, method):
	var d = FileDialog.new()
	d.mode = mode
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.add_filter("*" + Presets.SIDECAR_EXT + " ; Presets files")
	d.window_title = title
	d.connect("file_selected", self, method)
	add_child(d)
	return d


# Asks a yes/no question; a yes calls `method` with `arg`.
func _ask(title, text, method, arg):
	_confirm_method = method
	_confirm_arg = arg
	_confirm_dialog.window_title = title
	_confirm_dialog.dialog_text = text
	_confirm_dialog.popup_centered()


func _on_confirmed():
	var method = _confirm_method
	var arg = _confirm_arg
	_confirm_method = ""
	_confirm_arg = null
	if method != "":
		call(method, arg)


func option():
	return _option


func warning_label():
	return _warning


func selected_name():
	if _option == null or _option.get_item_count() == 0 or _option.get_selected() < 0:
		return ""
	return _option.get_item_text(_option.get_selected())


# Rebuilds the list from the map's presets; keeps the choice by name, or
# selects `choose` when given.
func refresh(choose = ""):
	var keep = choose if choose != "" else selected_name()
	_option.clear()
	var names = _main.presets.names()
	for i in range(names.size()):
		_option.add_item(names[i], i)
	var at = names.find(keep)
	if at != -1:
		_option.select(at)
	var none = names.empty()
	# No presets: a plain note in the panel's text colour, not a disabled
	# (dark on grey) list.
	_option.visible = not none
	_empty.visible = none
	var popup = _menu.get_popup()
	popup.set_item_disabled(popup.get_item_index(MENU_RENAME), none)
	popup.set_item_disabled(popup.get_item_index(MENU_DELETE), none)
	popup.set_item_disabled(popup.get_item_index(MENU_EXPORT), none)
	_save.disabled = not _has_changes()


# Save is on only when the eyes differ from the chosen preset, so a stray
# click cannot overwrite it with the same or an unintended state. Eleven
# booleans a frame.
func _process(delta):
	_follow_layer_list()
	if _save != null and is_visible_in_tree():
		_save.disabled = not _has_changes()


# Shown only while Wonderdraft shows its layer list (Layer Management on). The
# sidecar warning follows too.
func _follow_layer_list():
	var panel = get_parent()
	var list = panel.get("layers_container") if panel != null else null  # gd30-ok: Object.get
	var on = list == null or list.visible
	if visible != on:
		visible = on
	if _warning != null:
		_warning.visible = on and _main.sidecar_warning != ""


func _has_changes():
	var n = selected_name()
	var preset = _main.presets.find(n) if n != "" else null
	var vis = _main.current_visibility()
	if preset == null or vis == null:
		return false
	for i in range(vis.size()):
		if (vis[i] == true) != (preset.visibility[i] == true):
			return true
	return false


# --- actions (the dialog handlers call these; tests call them directly) -------

# A pick in the list applies that preset (ids are the presets' indexes).
func _on_pick(id):
	var names = _main.presets.names()
	if id >= 0 and id < names.size():
		_main.apply_preset(names[id])


func _on_save_pressed():
	var n = selected_name()
	if _has_changes() and _main.save_current_as_preset(n, true):
		refresh(n)


func _on_save_as_pressed():
	_mode = MODE_SAVE
	_name_dialog.window_title = "Save preset as"
	_name_edit.text = ""
	_name_note.text = ""
	_name_dialog.popup_centered(Vector2(300, 90))
	_name_edit.grab_focus()


func _on_menu(id):
	if id == MENU_RENAME:
		var n = selected_name()
		if n == "":
			return
		_mode = MODE_RENAME
		_name_dialog.window_title = "Rename preset"
		_name_edit.text = n
		_name_note.text = ""
		_name_dialog.popup_centered(Vector2(300, 90))
		_name_edit.grab_focus()
	elif id == MENU_DELETE:
		delete_selected()
	elif id == MENU_LOAD:
		_file_dialog.popup_centered_ratio(0.6)
	elif id == MENU_EXPORT:
		_export_dialog.popup_centered_ratio(0.6)


func _on_name_confirmed():
	if not submit_name(_name_edit.text):
		_name_dialog.popup_centered(Vector2(300, 90))


# Returns false when the name was refused (the dialog is then shown again).
func submit_name(text):
	var n = text.strip_edges()
	if n == "":
		_name_note.text = "A preset needs a name."
		return false
	if _mode == MODE_RENAME:
		var old = selected_name()
		if old == "" or n == old:
			return true
		if _main.presets.find(n) != null:
			_name_note.text = "A preset named \"%s\" already exists." % n
			return false
		if _main.rename_preset(old, n):
			refresh(n)
		return true
	if _main.presets.find(n) != null:
		_ask("Replace preset?", "A preset named \"%s\" exists. Replace it with the current visibility?" % n, "_overwrite_preset", n)
		return true
	if _main.save_current_as_preset(n):
		refresh(n)
	return true


func _overwrite_preset(n):
	if _main.save_current_as_preset(n, true):
		refresh(n)


func delete_selected():
	var n = selected_name()
	if n != "":
		_main.delete_preset(n)


# Relink: adopt the presets in another sidecar for this map. Asks first when
# the map already has presets.
func load_file(path):
	var count = _main.presets.items.size()
	if count > 0:
		_ask("Replace presets?", "Replace %d presets with the ones in %s?" % [count, path.get_file()], "_relink", path)
		return
	_relink(path)


func _relink(path):
	var err = _main.relink(path)
	if err != "":
		_error_dialog.dialog_text = "Could not load presets: " + err
		_error_dialog.popup_centered()


# Writes the map's presets to a file the user chose. FileDialog asks before
# replacing the file it was given; when the extension is added here, the file
# with it was never asked about, so this asks. The map's own presets file is
# not touched.
# A name ending in ".json" alone (which the file dialog may add from the
# filter's last extension; untested live) becomes ".layers.json".
func save_file(path):
	if not path.ends_with(Presets.SIDECAR_EXT):
		if path.ends_with(".json"):
			path = path.substr(0, path.length() - 5)
		path += Presets.SIDECAR_EXT
		if File.new().file_exists(path):
			_ask("Replace file?", "%s exists. Replace it?" % path.get_file(), "_write_presets_file", path)
			return
	_write_presets_file(path)


func _write_presets_file(path):
	var err = Sidecar.write(path, _main.presets)
	if err != OK:
		_error_dialog.dialog_text = "Could not save presets to %s (error %d)." % [path.get_file(), err]
		_error_dialog.popup_centered()
