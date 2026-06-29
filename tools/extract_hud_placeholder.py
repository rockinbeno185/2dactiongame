#!/usr/bin/env python3
"""Build the temporary gameplay HUD strip from the saved HUD placeholder sheet."""

from pathlib import Path

from PIL import Image, ImageDraw


PROJECT_ROOT = Path(__file__).resolve().parents[1]
SOURCE_SHEET = PROJECT_ROOT / "design/references/zelda1_hud_placeholder_sheet.png"
HUD_IMAGE = PROJECT_ROOT / "game/assets/placeholders/hud_gameplay_static.png"
START_MENU_MAP_ROOM_ATLAS = PROJECT_ROOT / "game/assets/placeholders/hud_start_menu_map_room.png"
SPRITE_SHEET_GREEN = (0, 128, 0)
START_MENU_MAP_ROOM_SOURCE_X = 519
START_MENU_MAP_ROOM_SOURCE_Y = 108
START_MENU_MAP_ROOM_FRAME_SIZE = 8
START_MENU_MAP_ROOM_FRAME_STEP = 9
START_MENU_MAP_ROOM_FRAME_COUNT = 16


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

	HUD_IMAGE.parent.mkdir(parents=True, exist_ok=True)
	hud.save(HUD_IMAGE)
	print(f"Wrote {HUD_IMAGE}.")

	start_menu_map_rooms = _extract_start_menu_map_room_atlas(sheet)
	start_menu_map_rooms.save(START_MENU_MAP_ROOM_ATLAS)
	print(f"Wrote {START_MENU_MAP_ROOM_ATLAS}.")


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


def _extract_start_menu_map_room_atlas(sheet: Image.Image) -> Image.Image:
	atlas = Image.new(
		"RGBA",
		(START_MENU_MAP_ROOM_FRAME_COUNT * START_MENU_MAP_ROOM_FRAME_SIZE, START_MENU_MAP_ROOM_FRAME_SIZE),
		(0, 0, 0, 0),
	)

	for frame_index in range(START_MENU_MAP_ROOM_FRAME_COUNT):
		source_x = START_MENU_MAP_ROOM_SOURCE_X + frame_index * START_MENU_MAP_ROOM_FRAME_STEP
		frame = sheet.crop(
			(
				source_x,
				START_MENU_MAP_ROOM_SOURCE_Y,
				source_x + START_MENU_MAP_ROOM_FRAME_SIZE,
				START_MENU_MAP_ROOM_SOURCE_Y + START_MENU_MAP_ROOM_FRAME_SIZE,
			)
		)
		_make_sheet_green_transparent(frame)
		atlas.alpha_composite(frame, (frame_index * START_MENU_MAP_ROOM_FRAME_SIZE, 0))

	return atlas


def _make_sheet_green_transparent(image: Image.Image) -> None:
	pixels = image.load()
	for y in range(image.height):
		for x in range(image.width):
			red, green, blue, alpha = pixels[x, y]
			if alpha > 0 and (red, green, blue) == SPRITE_SHEET_GREEN:
				pixels[x, y] = (red, green, blue, 0)


if __name__ == "__main__":
	main()
