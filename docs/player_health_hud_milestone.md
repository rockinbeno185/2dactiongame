# Player Health And HUD Milestone

Goal: add the first visible equipment and health HUD, plus simple enemy contact damage, without adding the hurt animation or death screen yet.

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
- A short temporary damage cooldown prevents one touch from draining every frame.
- At `0` hearts, the player stays in the scene for now; death behavior is a later milestone.

Not included yet:

- No hurt flash or hurt animation.
- No knockback.
- No death screen or respawn flow.
- No healing pickups or new heart containers.
- No rupee, bomb, or key pickups yet.

The HUD sword, heart, and number sprites are temporary local study placeholders in `game/assets/placeholders/` and should be replaced before any public/original release.
