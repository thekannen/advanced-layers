# Advanced Layers: design

**Status: agreed 2026-12-03 and built 2026-12-05; the
README describes what shipped and [live-checks.md](live-checks.md) what was
verified. Where this draft and the code differ, the code and README win.**
Decisions marked **decided** were settled up front; **default** marks a
choice made while building that could change.

## 1. Why

Wonderdraft has layers for symbols and labels: numbered, nameable, each with
an eye and a lock. Paths are left out. A road can't be put on a layer, hidden
with it, locked with it, or drawn between one layer's symbols and another's;
the only control is one "Draw Over Symbols" switch per path. Mapmakers who
want a physical and a political version, or a player and a GM version, of one
map end up keeping copies or erasing things from exports in an image editor.

Advanced Layers lets **paths join Wonderdraft's own layers**, and adds
**visibility presets** so each version of a map is one click and one export
away. It is one of the first mods for Cartouche, so it is also a small,
readable example of a mod.

Success: a mapmaker puts roads, towns and labels on layers, switches between
saved views, and exports each one from a single map file, trusting the mod not
to harm the map.

## 2. Goals, non-goals, anti-goals

**Goals:** the capabilities in section 3, done reliably; extend Wonderdraft's
layers rather than add a second system; a small reference mod.

**Non-goals (v1):** layers for terrain, land, water or regions; more layers
than Wonderdraft's 11; ordering paths within one layer; per-layer opacity,
blend modes or nesting; embedding data in the map file; undo for layer
visibility and presets (re-layering paths is undoable, section 6).

**Anti-goals:** a mod that can corrupt or lose map content; a second layer
system beside Wonderdraft's; files users must manage in normal use; a
dependency on any other mod; Wonderdraft's branding.

## 3. Scope

| Capability | Requirement |
|---|---|
| Path layer | Put new and existing paths on any of Wonderdraft's layers |
| Path order | A path draws in line with its layer: above lower layers' symbols, under its own layer's symbols and higher (**default**: a road on Default passes under Default towns) |
| Path visibility | A layer's eye hides and shows its paths too |
| Path lock | A layer's lock protects its paths from selection, moving and deleting |
| Presets | Save, rename, delete and apply named combinations of layer visibility |
| Export | Native export shows exactly what is visible |
| Persistence | Path layers, layer names, visibility and lock survive in the map itself; presets survive in a sidecar |

Wonderdraft's own behaviour for symbols and labels stays as it is. Paths not
put on a layer keep native behaviour: under all symbols, or over all with
"Draw Over Symbols".

## 4. Interface (default)

Native-first: controls go where Wonderdraft already shows layers.

- **Path tool panel:** a "Layer" choice for new paths, like the symbol tool's,
  with "Below symbols" (native default) and "Over symbols" alongside the 11
  layers.
- **Move Path panel:** the same choice, applied to the selected paths.
- **Layers panel:** a small preset row: a preset list, Apply, Save current,
  Rename, Delete. Sketch:

```
Layers                                  [x] Enable
 Preset: [ GM map      v ] [Apply] [Save] [...]
 [eye][lock] +5  GM Secrets
 [eye][lock] +4  Political Borders
 [eye][lock] +3  Trade Routes
   ...
 [eye][lock]  0  Default
   ...
```

Exact placement depends on where the panels can be extended (section 8).

## 5. How it works

**Path layer and order (verified 2026-12-03).** A path's draw depth is its
`z_index`, which Wonderdraft saves in the map and restores on load. Symbols on
layer L draw at depth 1000+L (their parent sits at 1000), paths at 500 plus
their own `z_index` (their parent sits at 500). A path at `z_index` 500+L
therefore draws in line with layer L: at 501 it drew above Default symbols,
at 500 below them (checked by export). Wonderdraft's own values are 0 (under
all symbols) and 999 ("Draw Over Symbols"); 495-505 are free. So **a path's
layer is stored in the map itself**, with no sidecar and no matching.

**Visibility and lock.** Layer names, visibility and lock are already saved in
the map by Wonderdraft. The mod applies a layer's visibility to its paths, and
keeps hidden or locked paths out of the path tools' selection.

**Presets.** A preset is a name plus the 11 layers' visibility. Presets live
in a sidecar beside the map (`<map>.layers.json`, name not final), versioned
and written atomically. Losing it loses presets only, never content or layer
assignments.

| Operation | v1 behaviour |
|---|---|
| Save | Update the sidecar automatically |
| Save As | Create the matching sidecar automatically |
| Reopen | Find the sidecar automatically |
| Move map and sidecar together | Found automatically |
| Move or rename the map alone | Map opens normally with its path layers; presets offered for relink |
| Share an editable map | Path layers travel in the map; send the sidecar for presets |
| Disable or uninstall the mod | Map fully usable; paths keep their draw order but show on hidden layers; sidecar kept |
| Export an image | No sidecar needed |

Hidden layers remain in the map file: players must get exports, not the
editable map (documented).

## 6. What the mod has to handle (from the live checks)

- **Re-hiding paths.** Path visibility is set by the mod, so it re-applies it
  after: a map opens (Wonderdraft rebuilds the whole editor then); a layer's
  eye is toggled; a path is created or rebuilt (undo, redo, edits).
- **Selection.** A drag box selects hidden paths (live), and Wonderdraft's
  layer lock doesn't know about paths. The mod removes paths on hidden or
  locked layers from the path tools' selection. Symbols are already protected
  natively.
- **"Draw Over Symbols".** Toggling it sets the selected paths to 0 or 999,
  taking them off their layer. v1 treats that as the user's choice (default);
  the Layer control shows it.
- **Saves.** Watch `global.is_saving` fall; if the map file's modified time
  changed, write the sidecar beside `global.map_file_path`. Covers Save,
  Save As and sequential saves; skips auto-backups.
- **UI.** Controls re-attach after each map open.
- **Undo.** Wonderdraft's path records keep `z_index`, so undoing a path edit
  restores its layer (verified live, check B). Re-layering paths in Move Path
  is one native undo step (`record_modify_path_v2`; verified live, check D).

## 7. Approaches considered

- **A. Paths join Wonderdraft's layers (decided).** Extends what users
  know; the assignment and order live in the map; the sidecar holds only
  presets. Limits: 11 layers; the mod enforces path visibility and lock.
- B. A separate group system for paths, symbols and labels, stored in a
  sidecar. Unlimited groups, but a second layer system, element matching
  across saves that can fail, and no path ordering.
- C. Real rendering layers (terrain, masks, opacity). Fights the renderer.
  Out.

**Loader (decided):** Cartouche. The mod is a Cartouche mod (`mod.json` plus an
entry script with `_cartouche_init(info)`) and needs nothing else installed.

## 8. Live check results (2026-12-03, Wonderdraft 1.1.8.2, Windows)

The checks made before building. The checks on the finished mod are in
[live-checks.md](live-checks.md).

On a scratch map, driven by a local test script loaded by Cartouche, then
confirmed against Wonderdraft's scripts read locally. "Live" means seen in the
running editor; "code" means read in the scripts, not yet seen live.

| Check | Result |
|---|---|
| Hide a single path, symbol, label | **Works** (live): set `visible` on its node |
| Export | **Respects it** (live); export leaves the flags alone |
| Path order between layers | **Works** (live): `z_index` 500+L draws in line with layer L; saved in the map (code) |
| Native eye toggles (Paths, Symbols, Labels) | Leave per-element flags alone (live) |
| Layers panel eye | Sets `visible` on that layer's symbols and labels only (code) |
| Select / erase hidden | Symbols safe (live, code). A drag box selects hidden paths and labels (live) |
| Ids across save and reload | No stable native id for any element (live); not needed in design A |
| Unknown key in the map file | Opens fine, dropped on save (live) |
| Save As | Observable through `global.map_file_path` and `global.is_saving` (live, via a scripted save; the Save dialog untested) |
| Native selection | Each move tool holds a `selected` dictionary keyed by node (live) |
| Opening a map | Rebuilds the whole editor scene (code) |

Still to check while building: where the path tool, Move Path and Layers
panels can take extra controls; that undo and redo keep a path's layer; what
"Enable layers" off should mean for paths (default: native behaviour);
duplicate paths; a real mouse click on labels.

## 9. Definition of done

A user can: open an existing map (unchanged); put existing and new paths on
layers; see a road pass under its layer's towns and over lower ones; hide a
layer and see its symbols, labels and paths go; lock a layer and be unable to
select its paths; save "Player" and "GM" presets and export both; close and
reopen Wonderdraft with everything intact; save a copy with its presets; and
disable the mod without damaging the map.

Ships with: README with known limitations (11 layers, the shared-map caveat,
"Draw Over Symbols" behaviour), an example map of our own, and the source as a
reference mod.

## 10. Left to the builder

Sidecar name and schema; exact control placement; how to notice layer toggles
and rebuilt paths cheaply (a signal, or a light check, not per-frame walking);
preset UI wording; what the Layer control shows for native 0 and 999.
