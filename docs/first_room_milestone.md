# First Room Milestone

Goal: create a small playable room that establishes the native Zelda-style room scale without adding full gameplay.

Implemented:

- Rebuilt the bottom-middle room as a painted `32 x 22` `TileMapLayer` using the provided `8 x 8` placeholder dungeon tileset.
- Added an editable first-room work scene with a semi-transparent room guide image and separate ground/overhead TileMap layers.
- Added a static HUD strip assembled from the provided placeholder HUD sheet.
- Added a sync tool that copies the editable ground and overhead layers into the playable first-room scene.
- Added four-direction player movement with arrow keys and WASD.
- Added a temporary sprite-based hero from the provided transparent placeholder movement sheet.
- Added a fixed camera for the `256 x 240` viewport.
- Added TileMap-driven collision from the ground layer so the floor/passage atlas tiles stay walkable while walls, statues, and borders block movement.
- Added an overhead TileMap layer for door-top/top-edge tiles that draw above the player without adding collision.

Next useful milestone:

Create the first reusable room-transition rule: when the player walks into the top doorway, fade or snap to a second placeholder room. Keep combat and enemies out until movement, collision, and room transitions feel correct.
