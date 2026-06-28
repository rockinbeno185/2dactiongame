#!/usr/bin/env python3
"""Rebuild the temporary hero movement atlas from the transparent reference sheet."""

from pathlib import Path

from PIL import Image


PROJECT_ROOT = Path(__file__).resolve().parents[1]
SOURCE_SHEET = PROJECT_ROOT / "design/references/hero_basic_movement_reference.png"
MOVEMENT_ATLAS = PROJECT_ROOT / "game/assets/placeholders/hero_basic_movement.png"
FRAME_SIZE = 16
EXPECTED_FRAMES = 6


def _visible_column_groups(image: Image.Image) -> list[tuple[int, int]]:
	alpha = image.getchannel("A")
	visible_columns: list[int] = []

	for x in range(image.width):
		for y in range(image.height):
			if alpha.getpixel((x, y)) > 0:
				visible_columns.append(x)
				break

	groups: list[tuple[int, int]] = []
	for x in visible_columns:
		if not groups or x != groups[-1][1]:
			groups.append((x, x + 1))
		else:
			groups[-1] = (groups[-1][0], x + 1)

	return groups


def _visible_bbox(image: Image.Image, x_start: int, x_end: int) -> tuple[int, int, int, int]:
	region = image.crop((x_start, 0, x_end, image.height))
	bbox = region.getbbox()
	if bbox is None:
		raise ValueError("Sprite group has no visible pixels.")

	return (x_start + bbox[0], bbox[1], x_start + bbox[2], bbox[3])


def main() -> None:
	sheet = Image.open(SOURCE_SHEET).convert("RGBA")
	groups = _visible_column_groups(sheet)
	if len(groups) != EXPECTED_FRAMES:
		raise ValueError(f"Expected {EXPECTED_FRAMES} sprite groups, found {len(groups)}.")

	movement = Image.new("RGBA", (EXPECTED_FRAMES * FRAME_SIZE, FRAME_SIZE), (0, 0, 0, 0))

	for frame_index, (x_start, x_end) in enumerate(groups):
		frame = sheet.crop(_visible_bbox(sheet, x_start, x_end))
		if frame.width > FRAME_SIZE or frame.height > FRAME_SIZE:
			raise ValueError(f"Frame {frame_index} is {frame.size}, larger than {FRAME_SIZE}x{FRAME_SIZE}.")

		x = frame_index * FRAME_SIZE + (FRAME_SIZE - frame.width) // 2
		y = FRAME_SIZE - frame.height
		movement.alpha_composite(frame, (x, y))

	movement.save(MOVEMENT_ATLAS)
	print(f"Wrote {MOVEMENT_ATLAS}.")


if __name__ == "__main__":
	main()
