# Enemy Milestone

Goal: add the first simple enemy behavior and a one-hit sword death reaction without adding player health or enemy contact damage yet.

Current enemy:

- `Keese` is a reusable enemy scene at `res://scenes/enemies/keese.tscn`.
- It starts hidden when a room is loading or scrolling.
- After room scrolling finishes, it plays the three-frame enemy appear poof.
- After the poof, it rests in place using the right-hand sprite frame for about `0.5-1.5` seconds.
- It flies for at least about five seconds before resting again.
- Each flight starts slowly, accelerates to full speed, and ramps the wing-flap speed up with that movement.
- It periodically changes direction in longer, sharp zigzag arcs using the two Keese frames as a flap animation.
- It moves by directly changing its own position, so it ignores TileMap collision and can pass through dungeon blocks and obstacles.
- Its default flight area is the inset floor rectangle, roughly `x=32..224` and `y=32..152` in room-local coordinates, so it does not wander onto the surrounding wall art.
- It exposes a simple `16x16` hurt rectangle for player sword attacks.
- One sword hit makes it stop, play the four-frame non-boss enemy death animation, and disappear.
- It returns to its placed spawn point and plays the appear sequence again whenever the player leaves and later re-enters the room.
- It deals `1/2` heart of contact damage when it touches the player.
- It still has no targeting, knockback, or special attack behavior yet.

Room placement workflow:

1. Open a playable room scene under `res://scenes/first dungeon/rooms/`.
2. Instance `res://scenes/enemies/keese.tscn` under that room's inner `Room` node, preferably inside an `Enemies` Node2D container.
3. Place the Keese at the fixed spawn point you want.
4. Run `res://scenes/dungeon_test.tscn`; the Keese should stay hidden during room scrolling and appear after scrolling completes.

The placeholder Keese, poof, and enemy death sprites are local study placeholders in `game/assets/placeholders/` and should be replaced before any public/original release.
