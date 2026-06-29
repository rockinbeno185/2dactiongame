# TileMap Editing Workflow

Use `res://scenes/first dungeon/editable rooms/editable_first_room.tscn` when you want to paint the playable first room visually in Godot.

Use `res://scenes/first dungeon/builders/editable_default_room.tscn` as a copyable starting point for new dungeon rooms. It currently starts as a copy of the first room, so you can edit it down into the common default room shape.

Use `res://scenes/first dungeon/editable rooms/editable_second_room.tscn` to paint the current second room. It starts as a copy of the updated default room.

Use `res://scenes/first dungeon/editable rooms/editable_third_room.tscn` to paint the current third room. It connects to the right side of the first room.

Use `res://scenes/first dungeon/editable rooms/editable_fourth_room.tscn` to paint the current fourth room. It connects to the north side of the first room.

Use `res://scenes/first dungeon/editable rooms/editable_fifth_room.tscn` to paint the current fifth room. It connects to the north side of the fourth room.

Steps:

1. Open the editable room scene you want to paint.
2. Select `GroundTiles` to paint floor, walls, statues, and anything that should affect collision.
3. Open the `TileMap` panel at the bottom of Godot.
4. Choose tiles from the atlas palette and paint them into the room view.
5. Select `OverheadTiles` to paint door tops or other graphics that should draw above the player.
6. Use the eye icons in the Scene dock to hide/show `GroundTiles`, `OverheadTiles`, and the reference guide while editing.
7. Use the red outline as the `256 x 176` room boundary.
8. Use the thin cyan grid for `8 x 8` source tiles and the brighter cyan grid for `16 x 16` room metatile boundaries.

Notes:

- The TileSet uses `8 x 8` source tiles from `res://assets/placeholders/dungeon_tileset.png`.
- The reference guide is a `50%` opacity image under the painted tiles; hide it with the eye icon or change its `Modulate` alpha in the Inspector.
- Doorways should have walkable passage/floor tiles on `GroundTiles` and the door-top artwork on `OverheadTiles`.
- Collision is built from `GroundTiles`, but cells covered by `OverheadTiles` are ignored so the player can pass under door tops.
- Locked doors, enemy doors, puzzle doors, and bombable walls should use the open doorway or opening as the painted base map, then place a reusable blocker object on top.
- Key-locked doors can instance a directional blocker scene, such as `res://scenes/blockers/north_key_door.tscn`, `res://scenes/blockers/south_key_door.tscn`, `res://scenes/blockers/east_key_door.tscn`, or `res://scenes/blockers/west_key_door.tscn`; set a unique `blocker_id`, place it on the closed-door map cells, and it will spend one small key when opened.
- If two rooms share the same physical lock, place one blocker on each side and give both blockers the same `blocker_id`; unlocking either side opens both loaded blockers and keeps both open after reload.
- Current key-locked blockers are paired as `Room_1/Room/Blockers/LockedNorthDoor` with `Room_4/Room/Blockers/LockedSouthDoor`, `Room_7/Room/Blockers/LockedNorthDoor` with `Room_8/Room/Blockers/LockedSouthDoor`, `Room_10/Room/Blockers/LockedEastDoor` with `Room_11/Room/Blockers/LockedWestDoor`, `Room_12/Room/Blockers/LockedNorthDoor` with `Room_13_boss/Room/Blockers/LockedSouthDoor`, `Room_15/Room/Blockers/LockedNorthDoor` with `Room_16/Room/Blockers/LockedSouthDoor`, and `Room_16/Room/Blockers/LockedWestDoor` with `Room_17/Room/Blockers/LockedEastDoor`.
- Event-locked doors can use a directional event blocker scene, such as `res://scenes/blockers/east_event_door.tscn`, and a room script decides when to close or reopen it. Room 7 uses `res://scripts/room_enemy_door_lock.gd` to close its east door after entering from either the east or north, then reopen it after every child under `Room/Enemies` reports defeated. Room 13 uses the same script in `starts_locked` mode for its boss-room east door; it stays locked until a future boss child under `Room/Enemies` reports defeated.
- Bombable walls can instance `res://scenes/blockers/north_bombable_wall.tscn` or `res://scenes/blockers/south_bombable_wall.tscn`; give both sides of the same cracked wall the same `blocker_id`, and a future bomb explosion in the `bomb_explosion` group can open the wall from either side.
- Current bombable blockers are paired as `Room_10/Room/Blockers/BombableSouthWall` with `Room_5/Room/Blockers/BombableNorthWall`, and `Room_11/Room/Blockers/BombableSouthWall` with `Room_6/Room/Blockers/BombableNorthWall`.
- To stamp larger shapes, select multiple tiles in the TileMap palette before painting.
- Each editable scene is a work surface. Run that room's sync command from the project root to copy the painted TileMap into its playable scene.
- Walkable floor/passage atlas rules live in `res://scripts/first_room_tile_rules.gd`.
- In `dungeon_test.tscn`, the connected dungeon rooms live under `World`. The gameplay HUD lives separately under `HudLayer`, which is a `CanvasLayer`, so it is screen UI rather than part of the room map.
- Doorway transitions are discovered from the playable room instances under `World`. Put each playable room under `World` and snap it to the room grid: `256` pixels left/right, `176` pixels up/down.
- If a room is placed outside `World`, it can still be visible in the editor, but doorway transitions will not see it.

Current sync commands:

- First room: `godot --headless --path game --script ../tools/sync_editable_first_room.gd`
- Second room: `godot --headless --path game --script ../tools/sync_editable_second_room.gd`
- Third room: `godot --headless --path game --script ../tools/sync_editable_third_room.gd`
- Fourth room: `godot --headless --path game --script ../tools/sync_editable_fourth_room.gd`
- Fifth room: `godot --headless --path game --script ../tools/sync_editable_fifth_room.gd`

Playable transition test:

- The main scene is `res://scenes/dungeon_test.tscn`.
- It instances playable room scenes from `res://scenes/first dungeon/rooms/`.
- Current layout: `first_room.tscn` in the center, `second_room.tscn` one screen to the left, `third_room.tscn` one screen to the right, `fourth_room.tscn` one room-height above, and `fifth_room.tscn` one room-height above the fourth.
- After editing a room, save the editable scene, run that room's sync command, then run the game to test the connected rooms.
- Quick transition check: `godot --headless --path game --script ../tools/check_dungeon_transition.gd`

Manual room connection workflow:

1. Open `dungeon_test.tscn`.
2. Drag the playable room from `res://scenes/first dungeon/rooms/` into `World`.
3. Name the instance clearly, such as `FifthRoomScene`.
4. Position it on the grid: add/subtract `256` on X for left/right rooms, add/subtract `176` on Y for north/south rooms.
5. Save `dungeon_test.tscn`.
6. Run the transition check before playtesting.

Native Godot patterns:

- Use Godot's built-in `Patterns` tab for repeated room chunks.
- Create separate patterns for `GroundTiles` and `OverheadTiles`.
- To make a ground pattern, select `GroundTiles`, switch to Select mode, select the door ground tiles, press `Cmd+C`, click empty space in the `Patterns` tab, then press `Cmd+V`.
- To make the matching overhead pattern, repeat the same process on `OverheadTiles`.
- To place a saved pattern, click it in the `Patterns` tab, switch back to a paint mode, then click in the room view.
- Patterns are stored in the shared TileSet, so they can be reused by other editable rooms that use the dungeon TileSet.

Template room workflow:

1. Open `editable_default_room.tscn`.
2. Edit it until it represents the common room structure you want to reuse.
3. In Godot's FileSystem dock, duplicate `editable_default_room.tscn` when you want to create another room.
4. Rename the duplicate for the room you are making, then paint changes on `GroundTiles` and `OverheadTiles`.
