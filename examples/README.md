# Example map

A small map that shows every part of the mod. Build it yourself in a few
minutes with Wonderdraft's own assets; no map file is kept in this
repository (map files are never committed here). If a release ever attaches
an example map, it will be one made this way.

## Make it

1. New map, any size. Fill some land.
2. In the **Layers** panel, turn layers on and name three of them:
   +1 "Towns", +2 "Political" and +5 "GM Secrets". Leave Default as it is.
3. Place symbols: two towns on Default, one town on +1 "Towns", a border
   marker on +2 "Political", and a hidden camp on +5 "GM Secrets". Add a
   label for the camp on +5 too.
4. Draw roads with the path tool, choosing a **Layer** in the path panel
   before each one:
   - "Below symbols": a road that runs under every town.
   - "Default": a road through a Default town (it passes under it) and the +1
     town (under that too).
   - "+1": a road over the Default towns and under the +1 town.
   - "+2": a border line past the border marker.
   - "+5": a secret road to the camp.
   - "Over symbols": a road over everything.
5. Lock +2 "Political" and try a box selection in **Move Path** over its
   paths: they are left out.
6. Presets: hide +5 and **Save as...** "Player"; show all and **Save as...**
   "GM".
7. Save the map. `<map>.layers.json` appears beside it.

## What to look for

- Pick "Player" and export, then "GM" and export: only the GM export has the
  secret road, the camp and its label. Or leave the layers as they are and
  choose "Player" or "GM" in the **Layers** list of the Export options.
- Select the "+1" road in **Move Path** and choose another layer: it moves in
  one step, and **Undo** puts it back.
- Tick "Draw Over Symbols" on a layered road: it goes over all symbols and
  the Layer list shows "Over symbols".
