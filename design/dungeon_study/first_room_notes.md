# First Room Study

Scope: the first room entered in Level 1, using the bottom-middle room from the provided map as a temporary visual reference.

Current prototype:

- Native room art is rebuilt as painted `32 x 22` TileMap layers at `8 px` per source tile.
- The editable work scene uses a semi-transparent room reference image under separate ground and overhead paint layers.
- The room is displayed inside a `256 x 240` viewport, with the playfield starting at `y = 64`.
- A static placeholder HUD occupies the top `256 x 64` area.
- The player can walk with arrow keys or WASD.
- Player movement is four-direction-only for now, matching the basic top-down room feel.
- The hero art is a temporary six-frame movement atlas rebuilt from the provided transparent placeholder sheet.
- The Godot player atlas uses `16 x 16` animation cells for readability; NES-style sprites can be composed from `8 x 8` or `8 x 16` hardware sprite pieces later.
- No enemies, items, combat, doors, or room transitions are implemented yet.

Collision notes:

- Collision is built from the painted `GroundTiles` layer used by the playable room.
- Cells covered by `OverheadTiles` are skipped by collision so doorway caps can sit above passable space.
- The outer room frame blocks movement.
- The visible door openings are left as passable placeholders, but invisible bounds stop the player from leaving the screen.
- The repeated statue/block tiles are currently solid.
- The floor texture and doorway passage atlas tiles are walkable; wall, statue, and border atlas tiles are solid.
- Door-top/top-edge graphics live on `OverheadTiles` so they draw above the player without blocking movement.
- The HUD is intentionally static for this milestone; counters, inventory state, and minimap data are future gameplay systems.
