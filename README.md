# Topdown Adventure Study

Learning project for studying the first-dungeon structure and feel of the original top-down action-adventure format. This is for personal game-design study only, not a public game release.

The code and project organization should stay generic enough to support a later original top-down action-adventure game with hand-drawn assets.

## Public Repository Note

This GitHub repository is public. Private reference images and temporary derived placeholder graphics are intentionally kept out of Git. They can stay in the local workspace for study, but replace them with original/publishable assets before treating the project as a public release.

## Tooling

- Godot 4.7 stable standard build
- GDScript
- Git

## Open Or Run

From this folder:

```sh
godot --editor --path game
```

Run the first-room prototype directly:

```sh
godot --path game
```

Start directly at the Room 17 / sidescroller loop for debugging:

```sh
godot --path game -- --debug-start=room17-stair
```

Other debug start presets:

- `room17-return`
- `room18-top`
- `room18-bottom`

The Godot project file is at `game/project.godot`.

The current local first-room prototype expects placeholder images under `game/assets/placeholders/`. Those files are ignored by Git while they are private study placeholders.

## Folder Structure

- `game/` - Godot project, scenes, scripts, and future gameplay systems.
- `design/` - design notes and planning.
- `design/references/` - private reference material.
- `design/dungeon_study/` - notes for dungeon layout, rooms, pacing, and encounter study.
- `art/` - art workspace.
- `art/source/` - editable source artwork.
- `art/export/` - exported game-ready art.
- `docs/` - technical notes and milestone summaries.
- `tools/` - small helper scripts or project tools.

## Current State

The local workspace currently contains a first-room walking prototype:

- Painted `32 x 22` first-room TileMap layers built from the local `8 x 8` placeholder dungeon tileset.
- A separate editable TileMap work scene with a semi-transparent room reference guide and ground/overhead paint layers.
- A copyable default-room editing scene that starts from the current first-room layout.
- Second-room, third-room, and fourth-room editable/playable scene pairs copied from the updated default room.
- A connected transition test scene that places the second room to the left of the first room, the third room to the right, the fourth room to the north, and the fifth room north of the fourth.
- Native Godot TileMap patterns can be used for reusable room chunks such as doors, with separate ground and overhead patterns.
- A static `256 x 64` placeholder HUD strip.
- The live HUD is kept in a `CanvasLayer` named `HudLayer`, separate from the `World` room layout.
- The dungeon minimap HUD is data-driven: current room is always marked in top-down rooms, the map item reveals room blocks, and the compass item reveals the blinking triforce-room marker.
- The dungeon start menu slides down from behind the normal HUD, pauses gameplay while open, and currently supports a dynamic bomb secondary-item placeholder plus map/compass-gated dungeon map placeholders.
- A sprite-based placeholder hero using arrow keys or WASD.
- Four-direction movement for the current first-room feel test.
- TileMap-driven collision from the ground layer: floor/passage atlas tiles are walkable, while walls, statues, and borders block movement.
- Overhead door-top tiles draw above the player without adding collision.
- Doorway transitions are discovered from playable room instances placed under `World`, so grid-snapped room placement controls which exits connect.
- A first Keese enemy prototype appears after room scrolling, rests, and flies in sharp zigzags while ignoring TileMap collision.
- A first Gel enemy prototype in Room 8 appears after room scrolling, rests for a random timer, and makes short random cardinal hops that stop immediately on collision.
- A first Goriya enemy prototype in Room 16 wanders in cardinal directions, throws a primitive-frame boomerang, freezes until catching it, and takes three sword hits.
- A first Wallmaster enemy prototype in Room 12 spawns from a hidden pool near the room perimeter, captures Link on overlap, and returns him to the dungeon entrance.
- The player can swing a placeholder sword, defeat Keese, fire a full-health sword beam, take contact damage, recoil away from the hit source, flash through damage palettes, and play a held GAME OVER sequence after reaching zero hearts.
- Room_2 drops one key the first time its Keese are cleared; the player picks it up by walking over it.
- No respawn, continue/save flow, map/compass/bomb pickup objects, or item-use systems yet.
- No pickup objects for the map or compass yet; their HUD flags are currently script-controlled through `InventoryState`.
- No pickup object for the bomb secondary item yet; the start menu currently treats a positive bomb count as bomb availability.

## Debugging Shortcuts

When running a debug build from the editor or `godot` locally, the dungeon test scene now supports quick warps for the Room 17 / Room 18 sidescroller loop:

- `F6` warps to the Room 17 stair entry.
- `F7` warps to the Room 18 ladder top.
- `F8` warps to the Room 18 ladder bottom.
- `F9` warps to the Room 17 return spawn.

There is also a fast non-playthrough regression check for the stair loop:

```sh
godot --headless --path game --script ../tools/check_room17_room18_stair_transition.gd
```
