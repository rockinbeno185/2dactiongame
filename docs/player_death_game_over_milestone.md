# Player Death And Game Over Milestone

Goal: add the first zero-health death sequence without adding continue, save, or respawn behavior yet.

Current death behavior:

- When damage reduces the player to `0` half-hearts, player control and collision are disabled.
- Room enemies disappear immediately and active sword beams are cleared.
- The player is forced to face downward and cycles through the existing damage palettes for about one second.
- The whole map play area, including overhead room tiles, shifts red while the player spins counter-clockwise through four rotations.
- The whole map play area fades to black while the HUD remains visible and unchanged.
- The player switches to a black-and-white palette, then poofs with enemy death frames `3` and `2` in that order.
- After a short black hold, `GAME OVER` appears centered in the playable area using the local placeholder sprite-font sheet.

Still out of scope:

- Respawn placement.
- Continue/save menu behavior.
- Healing pickups or extra heart containers.
