# Player Health And HUD Milestone

Goal: add the first visible equipment and health HUD, simple enemy contact damage, and the first player damage reaction without adding the death screen yet.

Current HUD behavior:

- The sword is auto-equipped in the A button slot because there is no inventory/start menu yet.
- Dungeon Level 1 shows `1` after `LEVEL-`.
- Rupees, bombs, and keys use HUD counters in `Xn` or `Xnn` format.
- Single-digit counters do not show a leading zero, so `1` displays as `X1`, not `X01`.
- Rupees, bombs, and keys live in the persistent `InventoryState` autoload instead of the room scene.
- The player starts with `3` full heart containers.
- The first three LIFE slots show owned heart containers.
- Remaining LIFE slots stay black until future heart containers are added.
- Hearts can display empty, half, or full states.
- Dynamic HUD elements are hidden during the black dungeon-entry intro and appear when the player regains control.

Current damage behavior:

- Player health is stored in half-heart units.
- The starting health is `6` half-hearts.
- Keese contact deals `1` half-heart of damage.
- A `1.5` second invincibility timer prevents one touch from draining every frame.
- On a valid hit, the player is knocked back opposite the hit source.
- The default knockback distance is `40` pixels, which is about `2.5` of the project's `16 x 16` room blocks.
- The knockback portion briefly locks control, then movement control returns while invincibility continues.
- During the full invincibility timer, the player sprite cycles through gray, cyan/teal, orange/red, and blue palettes sampled from the damage-color reference.
- The palette swap is handled by `game/shaders/player_damage_palette.gdshader`, so the project does not need separate damage versions of every walk and attack frame.
- At `0` hearts, the player now hands control to the death/game-over sequence.

Not included yet:

- No respawn or continue/save flow.
- No healing pickups or new heart containers.
- No rupee, bomb, or healing pickups yet; Room_2 now has the first key pickup.

The HUD sword, heart, and number sprites are temporary local study placeholders in `game/assets/placeholders/` and should be replaced before any public/original release.
