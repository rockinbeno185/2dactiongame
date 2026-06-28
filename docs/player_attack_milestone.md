# Player Attack Milestone

Goal: add the first player sword attack without adding player health, enemy contact damage, knockback, or sword beams yet.

Current player attack behavior:

- Press `Space` or `J` to attack.
- The player immediately stops moving and stays locked in place until the attack animation finishes.
- The attack uses the last direction the player faced.
- Up and down attacks use their own sprite rows.
- Right attacks use the side-attack row.
- Left attacks mirror the side-attack row.
- Each swing has a small directional hit rectangle in front of the player.
- Enemies opt into sword hits by exposing a hurt rectangle and `receive_player_attack()`.
- The current Keese dies from one sword hit.
- When the animation finishes, the player returns to the normal standing/walking sprite and movement is enabled again.
- Pressing attack while standing in a doorway does not start a room transition on that same frame.

Not included yet:

- No multi-hit enemy health.
- No enemy knockback.
- No enemy contact damage against the player.
- No full-hearts sword beam.
- No health or invulnerability rules.

The sword sheet and enemy death sheet are temporary local study placeholders in `game/assets/placeholders/` and should be replaced before any public/original release.
