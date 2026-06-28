#!/usr/bin/env python3
"""Build the temporary gameplay HUD strip from the saved HUD placeholder sheet."""

from pathlib import Path

from PIL import Image, ImageDraw


PROJECT_ROOT = Path(__file__).resolve().parents[1]
SOURCE_SHEET = PROJECT_ROOT / "design/references/zelda1_hud_placeholder_sheet.png"
HUD_IMAGE = PROJECT_ROOT / "game/assets/placeholders/hud_gameplay_static.png"


def main() -> None:
	sheet = Image.open(SOURCE_SHEET).convert("RGBA")
	hud = Image.new("RGBA", (256, 64), (0, 0, 0, 255))

	# Native sheet pieces used for the temporary HUD presentation.
	level_label = sheet.crop((582, 0, 630, 8))
	dungeon_map = sheet.crop((616, 8, 648, 40))
	items_and_life = sheet.crop((340, 24, 512, 64))

	hud.alpha_composite(level_label, (8, 8))
	_draw_digit_one(hud, 58, 8)
	hud.alpha_composite(dungeon_map, (24, 20))
	hud.alpha_composite(items_and_life, (84, 20))

	# Temporary room marker until the minimap becomes data-driven.
	draw = ImageDraw.Draw(hud)
	draw.rectangle((37, 35, 44, 42), fill=(255, 120, 120, 255))

	HUD_IMAGE.parent.mkdir(parents=True, exist_ok=True)
	hud.save(HUD_IMAGE)
	print(f"Wrote {HUD_IMAGE}.")


def _draw_digit_one(image: Image.Image, x: int, y: int) -> None:
	draw = ImageDraw.Draw(image)
	pixels = [
		"0110",
		"1110",
		"0110",
		"0110",
		"0110",
		"0110",
		"1111",
	]
	for row_index, row in enumerate(pixels):
		for column_index, value in enumerate(row):
			if value == "1":
				draw.point((x + column_index, y + row_index), fill=(255, 255, 255, 255))


if __name__ == "__main__":
	main()
