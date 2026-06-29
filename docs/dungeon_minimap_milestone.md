# Dungeon Minimap HUD Milestone

Goal: replace the black placeholder map area with a data-driven dungeon minimap.

Status: mostly complete. The green current-room marker has been play-tested and confirmed working. Map and compass reveal behavior is implemented, but still pending real item/pickup testing once map and compass items exist.

Current minimap behavior:

- The HUD map uses an `8 x 4` block of `8 x 8` sprites.
- Each `8 x 8` room sprite can show a blue room rectangle in its top half, bottom half, or both halves.
- The green current-room marker is visible even when the player has neither the map nor the compass.
- The map item reveals the blue room rectangles.
- The compass item reveals the blinking target marker for the triforce room.
- The compass marker blinks between red and dark blue-gray.
- The map and compass can be collected in either order.
- During a room scroll, the current-room marker stays on the old room until the scroll finishes.
- Side-scrolling rooms are not drawn on the dungeon map. When the player is in one of those rooms, the green current-room marker is hidden.

Implementation notes:

- `InventoryState` owns the temporary `has_dungeon_map` and `has_dungeon_compass` item flags.
- `HudLayer` composes the minimap sprites from local placeholder sheets in `game/assets/placeholders/`.
- `DungeonRoomTransition` owns current-room timing and tells the HUD when the player has fully arrived in the next room.

Not included yet:

- No pickup objects for the map or compass yet.
- No pause-screen dungeon map yet.
- No original/publishable minimap art yet.

Pending validation:

- Confirm that collecting the map reveals the blue room blocks in normal play.
- Confirm that collecting the compass reveals the blinking triforce-room marker in normal play.
- Confirm both item orders in normal play: map before compass, and compass before map.
