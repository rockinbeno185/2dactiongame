# Player Attack Milestone

Goal: add the first player sword attack and full-health sword beam without adding advanced enemy health, enemy knockback, or item-use systems yet.

Current player attack behavior:

- Press `Space` or `J` to attack.
- The player immediately stops moving and stays locked in place until the attack animation finishes.
- The attack uses the last direction the player faced.
- Up and down attacks use their own sprite rows.
- Right attacks use the side-attack row.
- Left attacks mirror the side-attack row.
- Each swing has frame-specific blade hit rectangles, so enemies must overlap the visible sword pixels closely instead of touching a broad invisible rectangle.
- Enemies opt into sword hits by exposing a hurt rectangle and `receive_player_attack()`.
- The current Keese dies from one sword hit.
- When the animation finishes, the player returns to the normal standing/walking sprite and movement is enabled again.
- Pressing attack while standing in a doorway does not start a room transition on that same frame.
- When the player is at full health, starting a sword attack also launches a sword beam in the facing direction.
- The beam starts slightly transparent from behind the held sword, then fades fully in as it travels forward.
- Dropping below full health, even by one half-heart, disables the sword beam until health is full again.
- The sword beam uses horizontal and vertical sprites from the local placeholder beam sheet.
- When the beam hits an enemy, wall, or static obstacle, it stops and splits into four small shard sprites for roughly one-third of a second.
- The upper-left shard uses the source burst sprite directly; the other three shards are mirrored from that sprite.
- The flying beam and burst shards cycle through the same gray, cyan/teal, orange/red, and blue palette phases used by the player damage flash.

Not included yet:

- No multi-hit enemy health.
- No enemy knockback.
- No sword beam damage scaling or upgraded beam variants.

The sword, sword beam, and enemy death sheets are temporary local study placeholders in `game/assets/placeholders/` and should be replaced before any public/original release.
