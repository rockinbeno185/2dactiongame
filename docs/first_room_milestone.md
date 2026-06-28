# First Room Milestone

Goal: create a small playable room that establishes the native Zelda-style room scale without adding full gameplay.

Implemented:

- Cropped the bottom-middle room reference to native `256 x 176`.
- Extracted an exact temporary tile atlas from the crop.
- Added a static HUD strip assembled from the provided placeholder HUD sheet.
- Added a data-driven room renderer.
- Added four-direction player movement with arrow keys and WASD.
- Added a temporary sprite-based hero from the provided transparent placeholder movement sheet.
- Added a fixed camera for the `256 x 240` viewport.
- Added collision for the room frame and obvious block/statue tiles.

Next useful milestone:

Create the first reusable room-transition rule: when the player walks into the top doorway, fade or snap to a second placeholder room. Keep combat and enemies out until movement, collision, and room transitions feel correct.
