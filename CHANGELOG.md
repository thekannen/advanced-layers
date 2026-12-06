# Changelog

Versions are `X.Y.Z`; release tags are the version with no `v`.

## 0.1.0 (2026-12-06)

The first release. For Wonderdraft 1.1.8.2, loaded by Cartouche.

- **Paths on layers.** A **Layer** list in the path panel puts new paths on
  any of Wonderdraft's 11 symbol layers, or over or below all symbols. A
  path on a layer draws above lower layers' symbols and under its own and
  higher ones. In **Move Path**, the same list moves the selected paths to
  another layer in one undoable step.
- **Hide and lock.** A layer's eye hides its paths in the editor and in
  exports. A layer's lock keeps its paths out of Move Path's selection.
- **Presets.** Save which layers are visible as named presets (a player map,
  a GM map), pick one to apply it, and update it with **Save**. Presets are
  kept in `<map>.layers.json` beside the map, and can be saved to or loaded
  from any presets file.
- **Export with a preset.** A **Layers** list in Wonderdraft's Export options
  exports with a preset and puts your layers back afterwards. It also works
  for export types other mods add to that dialog, such as Universal VTT.
- **Safe to turn off.** With the mod off, maps open normally and layered
  paths keep their draw order.

Checked by hand in Wonderdraft 1.1.8.2: see
[docs/live-checks.md](docs/live-checks.md). Known limitations are in the
[README](README.md#known-limitations).
