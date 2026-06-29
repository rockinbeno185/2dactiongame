# Dungeon Start Menu HUD Milestone

Goal: add the dungeon start-menu screen and slide animation.

Current start-menu behavior:

- Press `Enter` or `Tab` to open the start menu.
- Press `Enter` or `Tab` again to close it.
- Opening slides the HUD/menu stack downward until the normal HUD strip sits at the bottom of the screen.
- Closing plays the same slide animation in reverse.
- Normal HUD item-slot sprites disappear as soon as the open animation starts and do not reappear until the close animation finishes.
- Player movement, attacks, room transitions, enemies, and sword beams pause while the start menu is open.
- The only current secondary item slot is the bomb placeholder, and it appears when the bomb count is greater than `0`.
- The start-menu map and compass placeholders are gated by the same `InventoryState` map/compass flags as the live HUD minimap.
- The large dungeon map uses the same room data as the live minimap and excludes side-scrolling rooms.

Alignment note:

- The normal HUD strip is reused for the bottom of the open start menu, so its X position stays aligned with gameplay HUD by default.
- `HudLayer.start_menu_panel_x_offset` is exported for small panel-only X nudges if the full start-menu reference screenshot proves offset after live visual testing.

Not included yet:

- No real map, compass, or bomb pickup objects yet.
- No final secondary-item artwork or complete inventory grid yet.
- No pause/start-menu sound effects yet.
- No original/publishable start-menu art yet.
