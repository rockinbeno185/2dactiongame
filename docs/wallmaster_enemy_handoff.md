# Wallmaster Enemy Handoff

Purpose: hand off the Room 12 Wallmaster work so it can be reviewed and committed together with the other in-progress enemy work.

## Summary

Added a reusable Wallmaster enemy and a Room 12 spawner.

Wallmasters are different from standard placed enemies:

- They do not play the shared enemy appear poof.
- Room 12 owns a hidden pool of `8` Wallmasters.
- At most `2` Wallmasters can be active at once.
- Link must be walking near the room perimeter before the hidden spawn timer counts down.
- The spawner picks the closest wall to Link, spawns a hand just inside/outside that wall line, and sends it straight outward into the room.
- The hand travels about `5` tiles, pauses for a clearer beat, then returns straight back into the wall and despawns.
- The supplied sprite sheet is the bottom-wall orientation; the script rotates those two frames to face inward from the spawning wall.
- Stats are `2` HP, `16x16` hurt/contact/collision, and a `1/2` heart contact-damage stat.
- On actual overlap, Wallmaster capture overrides normal contact damage. Link is locked, the hand snaps to him, both rise upward, then the dungeon fades back to the entrance room without extra damage.
- Killing or retreating releases that pool slot and resets the hidden spawn timer, so the room cannot be permanently cleared.

## Wallmaster-Owned Files

New files:

- `game/scenes/enemies/wallmaster.tscn`
- `game/scripts/wallmaster_enemy.gd`
- `game/scripts/wallmaster_enemy.gd.uid`
- `game/scripts/wallmaster_spawner.gd`
- `game/scripts/wallmaster_spawner.gd.uid`
- `tools/check_wallmaster_enemy.gd`
- `docs/wallmaster_enemy_handoff.md`

Modified files:

- `game/scenes/first dungeon/rooms/Room_12.tscn`
- `game/scripts/player_controller.gd`
- `game/scripts/dungeon_room_transition.gd`
- `docs/enemy_milestone.md`
- `README.md`
- `game/assets/placeholders/README.md`

Local ignored placeholder files:

- `game/assets/placeholders/wallmaster.png`
- `game/assets/placeholders/wallmaster.png.import`

Those placeholder image files are intentionally ignored by `.gitignore`, matching the existing private placeholder asset policy. They are needed locally for `preload("res://assets/placeholders/wallmaster.png")` to resolve, but should not be committed unless the project policy changes.

## Implementation Notes

`wallmaster_enemy.gd` owns the individual hand behavior:

- States: hidden, emerging, pausing, returning, knockback, dying, dead, capturing.
- Uses the supplied `33x16` sheet as two `16x16` frames with a `17px` frame step.
- Uses the supplied bottom-wall orientation as the base sprite and rotates it per wall direction, with no direction-specific sprite sheets.
- Adds itself to `room_enemy` only while active so the player sword/contact loops see it.
- On sleep/death/retreat, removes itself from `room_enemy` so inactive pool members do not interfere.

`wallmaster_spawner.gd` owns Room 12 spawning:

- The spawner itself is in `room_enemy` so the existing dungeon transition controller calls its `sleep()` and `appear()` hooks.
- `sleep()` shuts the pool down when leaving/scrolling rooms.
- `appear()` arms the hidden timer when Room 12 becomes active.
- Trigger zone is currently the outer `24px` of the room.
- Default spawn timer range is `1.2..2.0` seconds.
- Active cap is enforced before spawning.

`player_controller.gd` adds a capture state:

- `begin_wallmaster_capture()` cancels attacks/items, disables controls, faces Link downward, clears recoil/invincibility visuals, and prevents further damage.
- `set_wallmaster_capture_position()` lets the Wallmaster pull Link upward by setting his global position.
- `end_wallmaster_capture()` clears the state after the dungeon reset.
- The normal enemy contact loop now checks `handle_player_contact()` before applying standard contact damage, so future special-contact enemies can use the same pattern.

`dungeon_room_transition.gd` adds `begin_wallmaster_reset()`:

- Hides/sleeps enemies and gameplay projectiles.
- Fades gameplay to black.
- Moves back to `START_ROOM`.
- Places Link at the dungeon entrance position `Vector2(128, 212)`.
- Ends capture, fades back in, restores collision/controls, and reveals entrance-room enemies.

## Room 12 Scene Change

`Room_12.tscn` now has:

```text
Room
  Pickups
    KeyPickup
  Enemies
    WallmasterSpawner
```

The existing Room 12 key remains visible and active. The focused Wallmaster test checks this explicitly.

## Verification Run

Passing checks:

```sh
godot --headless --path game --script ../tools/check_wallmaster_enemy.gd
godot --headless --path game --script ../tools/check_player_damage_response.gd
godot --headless --path game --script ../tools/check_player_attack.gd
godot --headless --path game --script ../tools/check_keese_sword_hit.gd
godot --headless --path game --script ../tools/check_dungeon_transition.gd
git diff --check
```

Known unrelated check issue:

```sh
godot --headless --path game --script ../tools/check_room16_room12_keys.gd
```

This currently fails before reaching the Room 12 assertions because dirty Room 16 content has a Goriya placement mismatch against that older check. I did not change Room 16 for Wallmaster.

## Commit/Stage Guidance

The worktree currently includes other in-progress enemy work, including Blade Trap files and dirty non-Wallmaster room scenes. For a combined commit, stage the Wallmaster files listed above plus the other agent's intended files.

Do not treat these as Wallmaster-owned unless the other agent confirms them:

- `game/scenes/first dungeon/rooms/Room_10.tscn`
- `game/scenes/first dungeon/rooms/Room_11.tscn`
- `game/scenes/first dungeon/rooms/Room_16.tscn`
- `game/scenes/first dungeon/rooms/Room_17.tscn`
- `game/scenes/first dungeon/rooms/room_8.tscn`
- `game/scenes/enemies/blade_trap.tscn`
- `game/scripts/blade_trap_enemy.gd`
- `game/scripts/blade_trap_enemy.gd.uid`
- `tools/check_blade_trap_enemy.gd`

If the other enemy work also changes `player_controller.gd` or `dungeon_room_transition.gd`, review those files carefully before committing because Wallmaster intentionally modified both.
