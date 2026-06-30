# Enemy Milestone

Goal: track the current reusable enemy behaviors, room-entry lifecycle, contact damage, and sword defeat rules.

Current enemies:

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
- `Stalfos` is a reusable enemy scene at `res://scenes/enemies/stalfos.tscn`.
- It starts hidden during room loading or scrolling, then plays the shared non-boss enemy appear poof before walking.
- It keeps the same downward-facing two-frame walk animation no matter which cardinal direction it moves.
- It moves in straight up, down, left, or right lines at about half of the player's base walking speed.
- It chooses a new random cardinal direction after traveling a few tiles or after bumping a wall, room boundary, door blocker, or push block.
- It is player-agnostic: it does not chase, flee, or aim at the player.
- It deals `1/2` heart of contact damage through its body rectangle.
- It has `2` health units, so a normal sword swing takes two hits to defeat it.
- A non-lethal sword hit briefly stops it and shoves it in the swing direction before it resumes wandering.
- A Stalfos instance can hold a visible key centered on top of its sprite during the appear poof and while it walks. When that Stalfos dies, the key becomes a normal small-key pickup at the death position.
- `Gel` is a reusable enemy scene at `res://scenes/enemies/gel.tscn`.
- It starts hidden during room loading or scrolling, then plays the shared non-boss enemy appear poof before entering a rest/hop loop.
- It rests in place for a random `1-3` seconds, then picks one random cardinal direction and makes one short `16px` hop.
- It does not track the player, never flips or rotates, uses its flat sprite frame while resting, and uses its tall sprite frame while hopping.
- Its attack/contact box and physics collision are exactly `8x8` pixels, it has `1` health unit, and it deals `1/2` heart on contact.
- `Goriya` is a reusable enemy scene at `res://scenes/enemies/goriya.tscn`.
- It starts hidden during room loading or scrolling, then plays the shared non-boss enemy appear poof before walking.
- It randomly chooses cardinal directions, walks at Link's base speed, and repicks when its timer expires or it collides with room geometry.
- It has directional facing frames, freezes on a throw pose when attacking, and stays frozen until its boomerang returns to its current position.
- Its boomerang travels straight outward, pauses briefly, then returns to the Goriya. Shield-facing Link reverses it early, while an unblocked hit deals `1` heart.
- It uses only primitive sprite-frame animation for the boomerang, with no rotation, skewing, or smooth-spin transform.
- Its attack/contact box and physics collision are exactly `16x16` pixels, it has `3` health units, and it deals `1/2` heart on contact.
- A non-lethal sword hit knocks it back. If the boomerang is already in flight, it must return to the Goriya's new position before the Goriya resumes walking.
- On death, it plays the shared death cloud and immediately despawns any active boomerang.
- `Wallmaster` is a reusable enemy scene at `res://scenes/enemies/wallmaster.tscn`, with Room 12 using `res://scripts/wallmaster_spawner.gd` instead of placed visible enemies.
- It does not use the shared appear poof. The Room 12 spawner keeps a hidden pool of `8` hands and allows at most `2` active Wallmasters at once.
- Link must be walking near the room perimeter before the hidden spawn timer counts down. When the timer expires, a hand emerges from the closest wall, travels straight out roughly `5` tiles, pauses, then returns into that wall.
- Its two-frame hand animation uses the bottom-wall sprite as the source orientation and rotates that sheet to face inward from the spawning wall.
- Its attack/contact box and physics collision are exactly `16x16` pixels, it has `2` health units, and its contact-damage stat is `1/2` heart.
- On actual overlap, Wallmaster capture overrides normal contact damage: Link is locked, the hand snaps to him, both rise off the top of the playfield, and the dungeon controller fades back to the entrance room without extra damage.
- Killing or letting a Wallmaster retreat releases that pool slot and resets the room's hidden spawn timer, so Room 12 cannot be permanently cleared by defeating one hand.

Room placement workflow:

1. Open a playable room scene under `res://scenes/first dungeon/rooms/`.
2. Instance an enemy scene such as `res://scenes/enemies/keese.tscn`, `res://scenes/enemies/stalfos.tscn`, `res://scenes/enemies/gel.tscn`, or `res://scenes/enemies/goriya.tscn` under that room's inner `Room` node, preferably inside an `Enemies` Node2D container.
3. Place the enemy at the fixed spawn point you want.
4. For pool-based enemies that should not appear normally, instance a spawner such as the Wallmaster spawner under `Room/Enemies` and let it create active enemies after room reveal.
5. Run `res://scenes/dungeon_test.tscn`; normal enemies should stay hidden during room scrolling and appear after scrolling completes, while spawner-driven enemies should arm their trigger rules after the room is active.

The placeholder Keese, Stalfos, Gel, Goriya, Wallmaster, poof, and enemy death sprites are local study placeholders in `game/assets/placeholders/` and should be replaced before any public/original release.
