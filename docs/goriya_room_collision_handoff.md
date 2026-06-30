# Goriya, Room Transition, and Collision Handoff

Purpose: hand off the current gameplay-fix slice so the next agent can review it with the concurrent audio/music work and make the commit intentionally. Do not treat this as an audio handoff.

## User-Facing Fixes Covered

- Goriya visuals now use the user-supplied divided sprite strips without inventing a separate throw frame.
- The Goriya boomerang now uses the supplied seven-frame spin cycle.
- Room 8 west door into the old man's room no longer gets blocked by Room 9 event collision while Room 9 is inactive/offscreen.
- Water tile atlas source `Vector2i(10, 14)` is now actor-only solid: it blocks player/enemy movement but does not block beams/projectiles.
- Room 18 side-scroller movement is lane-clamped so Link stays aligned to the platform row and only moves vertically while on the ladder.
- Returning from the side-scroller now uses a clear Room 17 spawn position instead of placing Link on the blocking stair/block area.

## Gameplay Files Changed

Staged at handoff time:

- `game/scenes/first dungeon/rooms/Room_9.tscn`
- `game/scenes/first dungeon/rooms/room_8.tscn`
- `game/scripts/first_room_solids.gd`
- `game/scripts/first_room_tile_rules.gd`
- `game/scripts/goriya_boomerang.gd`
- `game/scripts/goriya_enemy.gd`
- `game/scripts/player_controller.gd` side-scroller lane hunk only
- `game/scripts/room9_secret_event.gd`
- `tools/check_goriya_enemy.gd`
- `tools/check_room17_room18_stair_transition.gd`
- `tools/check_room8_push_block_door.gd`
- `tools/check_room9_secret_event.gd`
- `tools/check_tile_collision_from_texture_rules.gd`

Not staged because it is mixed with concurrent audio/music edits:

- `game/scripts/dungeon_room_transition.gd`

For `dungeon_room_transition.gd`, stage only these gameplay pieces for this slice:

- `stair_room17_spawn_position := Vector2(120.0, 152.0)` for Room 17 tile block `(14,10)-(15,11)`
- `stair_sidescroller_ladder_end := Vector2(56.0, 152.0)`
- `_sync_player_side_scroller_mode()` call after initial player placement in `_ready()`
- `_sync_player_side_scroller_mode()` call after normal room scroll placement
- `_sync_player_side_scroller_mode()` call in `_move_to_room_coords()`
- `_sync_player_side_scroller_mode()` helper
- `_get_sidescroller_ladder_screen_rect()` helper

Do not stage these audio/music pieces as part of this gameplay slice unless the audio agent says they are ready:

- `game/project.godot` AudioManager autoload
- `game/scripts/audio_manager.gd`
- `game/scripts/audio_manager.gd.uid`
- `tools/check_music_handoff.gd`
- Audio calls/helpers in `bomb.gd`, `bow_pickup.gd`, `compass_pickup.gd`, `dungeon_blocker.gd`, `dungeon_room_transition.gd`, `enemy_loot_pickup.gd`, `heart_container_pickup.gd`, `key_pickup.gd`, `map_pickup.gd`, `player_controller.gd`, `push_block.gd`, `room_clear_key_drop.gd`, and `room_enemy_door_lock.gd`

## Local Ignored Asset

The corrected Goriya atlas is local and ignored by `.gitignore`:

- `game/assets/placeholders/goriya_boomerang_placeholder.png`

It is `128x17` and contains:

- forward walk frames at x `0`, `16`
- backward walk frames at x `32`, `48`
- sideways walk frames at x `64`, `80`
- boomerang spin frames at `8x8`: top row x `96`, `104`, `112`; bottom row x `96`, `104`, `112`, `120`

There is no throw frame. The code expects this updated local placeholder. Do not force-add it unless the project placeholder-asset policy changes.

## Implementation Notes

`goriya_enemy.gd`:

- Uses two walking frames per facing direction.
- Launch/attack pose calls the regular walk-frame setter and does not select any throw-only region.
- Left-facing Goriya mirrors the sideways frames instead of using a separate strip.

`goriya_boomerang.gd`:

- Reads seven `8x8` boomerang frames from the right side of the atlas.

`first_room_tile_rules.gd` and `first_room_solids.gd`:

- Added actor-only solid behavior for tile `(10, 14)`.
- Actor-only solids use player + enemy collision layers and do not become projectile blockers.
- Added `collision_clearance_cells` so doorways can be collision-cleared without changing the tile art.

Room 8 / Room 9:

- Added west/east doorway collision clearance cells.
- `room9_secret_event.gd` disables event collision while hidden/asleep and enables it only when the old-man room event appears.

Side-scroller:

- `player_controller.gd` adds side-scroller lane mode.
- Horizontal movement is allowed on the lane.
- Vertical movement is accepted only while Link is inside the ladder rect.
- Outside the ladder, Link snaps back to the lane y-position.
- `dungeon_room_transition.gd` should enable that lane in Room 18 and disable it elsewhere.

## Verification

Focused checks passed before the concurrent audio/music edits introduced parse/load errors:

```sh
godot --headless --path game --script ../tools/check_goriya_enemy.gd
godot --headless --path game --script ../tools/check_tile_collision_from_texture_rules.gd
godot --headless --path game --script ../tools/check_room17_room18_stair_transition.gd
godot --headless --path game --script ../tools/check_bow_pickup.gd
godot --headless --path game --script ../tools/check_room8_push_block_door.gd
godot --headless --path game --script ../tools/check_room9_secret_event.gd
```

The full `tools/check_*.gd` suite was started, but current verification is blocked by the in-progress audio/music lane. Recent failures came from audio-manager work, including missing helper references in `dungeon_room_transition.gd` and missing/unimported placeholder `.wav` resources.

After the audio/music agent finishes their parse/load fixes, rerun:

```sh
find tools -maxdepth 1 -name 'check_*.gd' -print | sort | while IFS= read -r script; do
  printf 'RUN %s\n' "$script"
  godot --headless --path game --script "../$script" || exit 1
done
git diff --check
```

## Commit Guidance

Recommended flow for the next agent:

```sh
git status --short
git diff --cached --stat
git diff --cached -- game/scripts/player_controller.gd
git add -p game/scripts/dungeon_room_transition.gd
```

In `git add -p game/scripts/dungeon_room_transition.gd`, accept only the side-scroller/Room 17 spawn hunks listed above. Leave audio/music hunks for the audio commit.

Suggested commit message after review and passing tests:

```text
Fix Goriya sprites and room collision regressions
```
