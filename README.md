# Advanced Layers

[![Listed on Cartouche](https://raw.githubusercontent.com/thekannen/cartouche-mods/main/badge.svg)](https://github.com/thekannen/cartouche-mods)

Advanced layers for Wonderdraft: a free, unofficial mod, loaded by
[Cartouche](https://github.com/thekannen/cartouche), a mod manager for
Wonderdraft.

Wonderdraft already has 11 layers for symbols and labels, each with a name, an
eye and a lock. Advanced Layers lets paths (roads, borders, anything drawn
with the path tool) join those same layers: a path draws in line with its
layer's symbols, hides with its layer's eye and is protected by its layer's
lock. Save combinations of visible layers as presets (a player map, a GM map,
a political map) and export each version from one map file.

**Status: 0.1.0, the first release.** Checked by hand in Wonderdraft 1.1.8.2:
see [docs/live-checks.md](docs/live-checks.md). The design is in
[docs/design.md](docs/design.md).

Advanced Layers is not made or endorsed by the makers of Wonderdraft. It needs
a copy of Wonderdraft you own. Supported: Wonderdraft 1.1.8.2.

## Install

Install [Cartouche](https://github.com/thekannen/cartouche) first. In
Cartouche choose **Install Mod...** and give it the address of the `mod.json`
attached to the release you want, then start Wonderdraft from Cartouche. To
turn the mod off, disable it in Cartouche and restart Wonderdraft (see
[Turning it off](#turning-it-off)).

## Using it

Turn on Wonderdraft's layers in its **Layers** panel: in **Symbols** or
**Labels** mode, click **Layers** at the top of the side panel and switch
**Layer Management** on. The mod uses the same 11 layers (+5 at the top down to -5;
Default is 0) and their names.

**Put a path on a layer.** With the path tool, the path panel has a **Layer**
list under "Draw Over Symbols". It reads top to bottom the way things stack
on the map:

- **Over symbols** (top) and **Below symbols** (bottom) are Wonderdraft's own
  two choices: over all symbols, or under all of them.
- Each layer between them puts the path in line with that layer: over the
  symbols of lower layers, under the symbols of its own layer and higher. A
  road on Default passes under Default's towns and over the towns on -1.

New paths go on the layer chosen there. To change existing paths, select them
with **Move Path** and choose a layer in the same list; all selected paths
move in one step that **Undo** reverses. When the selected paths are on
different layers the list shows **Mixed**.

![The path panel with the Layer list under Draw Over Symbols](docs/images/path-layer.png)

**Hide and lock.** A layer's eye hides its paths too, in the editor and in
exports. A layer's lock keeps its paths out of Move Path's selection, so they
can't be moved or deleted by mistake. With layers switched off in the Layers
panel, all paths show and select as they do without the mod.

**Presets.** In the Layers panel, under the Layer Management switch (shown
while Layer Management is on):

- **Save as...** stores which layers are visible as a new preset, under a
  name.
- Pick a preset in the list to show and hide the layers it names, then
  export as usual. Picking the chosen preset again puts its layers back after
  you changed some eyes.
- To change a preset, pick it, change the layers' eyes, and click **Save**.
  Save is only available while the eyes differ from the chosen preset;
  picking another preset first drops those changes.
- The **...** menu renames or deletes the chosen preset, saves all presets to
  a `.layers.json` file of your choice, or loads presets from one (for
  another map, or a map moved without its presets file).

![The Layers panel with the Presets list, Save, Save as... and the ... menu above the symbol layers](docs/images/presets.png)

**Export with a preset.** When the map has presets (and Layer Management is
on), Wonderdraft's **Export** options have a **Layers** list above "Open
folder": **As shown** exports the layers as they are now; a preset exports
with that preset's layers, and when the export is done (or you cancel the
save dialog) your layers go back as they were. This works for every export
type in that dialog, including types other mods add there, such as a
Universal VTT export. The choice is kept while the map is open. (Verified
live 2026-12-06, check G.)

![Wonderdraft's Export options with the Layers list set to a preset](docs/images/export-layers.png)

Presets are kept in `<map>.layers.json` beside the map file, written when you
save the map. Copy or move that file with the map to keep them.

## Known limitations

- **11 layers**, Wonderdraft's own. Paths on the same layer have no order
  among themselves that the mod controls.
- **Hidden layers stay in the map file.** Hiding a layer hides it in the
  editor and in exports only. Give players an export, not the
  `.wonderdraft_map`.
- **"Draw Over Symbols" takes a path off its layer.** Ticking it puts the path
  over all symbols, as in Wonderdraft, and the Layer list shows "Over
  symbols". Choose a layer again to put it back.
- **With layers switched off**, paths behave as they do without the mod.
- **Presets need the `.layers.json` file** beside the map. Without it the map
  opens with no presets. Nothing else is lost: path layers, layer names,
  visibility and locks are kept in the map itself.
- **Drawing onto a locked layer is allowed.** The lock protects paths already
  on the layer; it doesn't stop you adding new ones (our choice).
- **Presets store visibility only**, not locks.
- **Exporting with a preset from another mod's export type** keeps the preset
  only where that mod uses the system save dialog (Windows and macOS). Where
  it shows its own file picker (as Universal VTT does on Linux), choose the
  preset in the Layers panel before exporting instead.
- **An auto-backup made during an export with a preset** stores the preset's
  visibility; your own comes back in the editor when the export ends.

## Turning it off

A path's layer is its draw depth, which Wonderdraft saves in the map, so with
the mod off Wonderdraft still draws layered paths in their order. What
the mod adds goes away while it is off: hidden layers' paths show, locks don't
cover paths, and there is no Layer list or preset row. The `.layers.json` file
is left as it is and works again when the mod is back on. (Verified live
2026-12-05; see checks A and F in [docs/live-checks.md](docs/live-checks.md).)

## What it touches

Verified means read in the code and covered by the unit tests; untested means
not yet checked in a running Wonderdraft (see [docs/live-checks.md](docs/live-checks.md)).

- **Network:** none. The mod sends and receives nothing, and needs no
  account.
- **Your files:** `<map>.layers.json` beside each map that has presets, which
  is written when you save, and only if the map has presets (or already has
  such a file). While it writes, a `<map>.layers.json.tmp` or `.bak` file
  exists briefly. If that file exists but cannot be read (also another map's,
  when you Save As over it), the mod leaves it
  alone until you make or load a preset; then, at the next save, it first
  renames it to `<map>.layers.json.unreadable` (`-2`, `-3` if taken) so
  nothing is lost. **Save presets to file...** writes a `.layers.json` where
  you choose (Wonderdraft's file dialog asks before replacing a file; untested
  live). It never writes inside the mod folder. Nothing else is
  written (verified in the code; Save and Save As verified live 2026-12-05,
  and that an unreadable file is left alone verified live 2026-12-05; the
  rename to `.unreadable` untested live; auto-backups checked by reading
  Wonderdraft's save code, not seen live).
- **The map itself:** a layered path's draw depth (`z_index`, which
  Wonderdraft saves with the map), and only when you draw a path with a layer
  chosen or re-layer paths in Move Path. Opening a map changes nothing.
  Hiding a layer hides its paths in the editor view and in exports; the
  path's hidden state is not saved in the map, only Wonderdraft's own layer
  visibility is (verified in the code; exports verified live 2026-12-05).
- **Wonderdraft's interface:** a Layer list in the path panel; a presets
  section under the Layers panel's Layer Management switch (a list that
  applies the preset you pick, Save, Save as..., and a "..." menu for Rename,
  Delete, Save presets to file and Load presets from file); a Layers list in
  the Export options dialog, which applies the chosen preset when an export
  button there is pressed and puts the layers back after the export (verified
  live 2026-12-06). Applying a preset
  clicks the layers' own eyes, so Wonderdraft does the hiding. When you choose
  a layer, the mod sets the "Draw Over Symbols" box to match; that setting
  from code does not run Wonderdraft's handler, and your own clicks on the box
  reach it as usual (verified live 2026-12-05). It reads the map file's
  modified time to notice saves. The mod's data folder is unused.

## Develop

Tests run in stock Godot 3.0.6 and Python 3.

```powershell
$env:GODOT = "C:\path\to\Godot_v3.0.6-stable_win64.exe"
python tools\test.py
python tools\check_gdscript.py
```

`advanced-layers\` is the mod folder; check it with
`cartouche validate advanced-layers`. To try it in Wonderdraft, open
Cartouche's **Developer** page, choose **Use Local Project...** and pick the
`advanced-layers` folder, then pick a test map (Cartouche works on a copy).
Turn **Include enabled mods** off, and use **Mod diagnostics** and **Open test
logs** to see the results.

`python tools\make_icon.py` redraws `advanced-layers\icon.png`.

## Release

1. Set `version` in `advanced-layers\mod.json` (`X.Y.Z`) and test the mod on
   every Wonderdraft version in `supported_wonderdraft`.
2. Run `cartouche validate advanced-layers`, then `python tools\release.py`,
   which writes `dist\advanced-layers-<version>.zip` and `dist\mod.json`, the
   release manifest (the ZIP's address and SHA-256).
3. Make a GitHub release tagged `<version>` (no `v`), marked Latest, and
   attach both files.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).
