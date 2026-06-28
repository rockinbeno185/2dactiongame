#!/usr/bin/env python3
"""Rebuild the temporary first-room tile atlas from the saved room reference."""

from pathlib import Path

from PIL import Image


PROJECT_ROOT = Path(__file__).resolve().parents[1]
ROOM_REFERENCE = PROJECT_ROOT / "design/references/zelda1_level1_first_room_reference.png"
TILE_ATLAS = PROJECT_ROOT / "game/assets/placeholders/first_room_tiles.png"
TILE_SIZE = 16
ATLAS_COLUMNS = 8


def main() -> None:
	room = Image.open(ROOM_REFERENCE).convert("RGBA")
	unique_tiles = []

	for y in range(0, room.height, TILE_SIZE):
		for x in range(0, room.width, TILE_SIZE):
			tile = room.crop((x, y, x + TILE_SIZE, y + TILE_SIZE))
			if not any(existing.tobytes() == tile.tobytes() for existing in unique_tiles):
				unique_tiles.append(tile)

	atlas_rows = (len(unique_tiles) + ATLAS_COLUMNS - 1) // ATLAS_COLUMNS
	atlas = Image.new("RGBA", (ATLAS_COLUMNS * TILE_SIZE, atlas_rows * TILE_SIZE), (0, 0, 0, 0))

	for index, tile in enumerate(unique_tiles):
		atlas.paste(tile, ((index % ATLAS_COLUMNS) * TILE_SIZE, (index // ATLAS_COLUMNS) * TILE_SIZE))

	atlas.save(TILE_ATLAS)
	print(f"Wrote {TILE_ATLAS} with {len(unique_tiles)} unique tiles.")


if __name__ == "__main__":
	main()
