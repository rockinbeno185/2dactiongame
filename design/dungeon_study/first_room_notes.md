# First Room Study

Scope: the first room entered in Level 1, using the bottom-middle room from the provided map as a temporary visual reference.

Current prototype:

- Native room art is cropped to `256 x 176`.
- The room is treated as `16 x 11` tiles at `16 px` each.
- The room is displayed inside a `256 x 240` viewport, with the playfield starting at `y = 64`.
- A static placeholder HUD occupies the top `256 x 64` area.
- The player can walk with arrow keys or WASD.
- Player movement is four-direction-only for now, matching the basic top-down room feel.
- The hero art is a temporary six-frame movement atlas rebuilt from the provided transparent placeholder sheet.
- No enemies, items, combat, doors, or room transitions are implemented yet.

Collision notes:

- The outer room frame blocks movement.
- The visible door openings are left as passable placeholders, but invisible bounds stop the player from leaving the screen.
- The repeated statue/block tiles are currently solid.
- Collision is intentionally separate from art so it can be tuned while you replace the placeholder graphics.
- The HUD is intentionally static for this milestone; counters, inventory state, and minimap data are future gameplay systems.
