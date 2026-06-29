#!/usr/bin/env python3
"""Build temporary HUD placeholder art from the saved HUD reference sheets."""

from pathlib import Path

from PIL import Image


PROJECT_ROOT = Path(__file__).resolve().parents[1]
SOURCE_SHEET = PROJECT_ROOT / "design/references/zelda1_hud_placeholder_sheet.png"
TOP_HUD_REFERENCE = PROJECT_ROOT / "design/references/top_hud_reference.png"
TOP_HUD_IMAGE = PROJECT_ROOT / "game/assets/placeholders/top_hud_placeholder.png"
START_MENU_MAP_ROOM_ATLAS = PROJECT_ROOT / "game/assets/placeholders/hud_start_menu_map_room.png"
SPRITE_SHEET_GREEN = (0, 128, 0)
TOP_HUD_PLACEHOLDER_COLORS = {
	(0, 128, 0),
	(128, 255, 128),
	(255, 255, 128),
	(128, 128, 255),
	(255, 128, 128),
}
TOP_HUD_CANVAS_SIZE = (256, 64)
TOP_HUD_REFERENCE_OFFSET = (0, 8)
START_MENU_MAP_ROOM_SOURCE_X = 519
START_MENU_MAP_ROOM_SOURCE_Y = 108
START_MENU_MAP_ROOM_FRAME_SIZE = 8
START_MENU_MAP_ROOM_FRAME_STEP = 9
START_MENU_MAP_ROOM_FRAME_COUNT = 16


def main() -> None:
	sheet = Image.open(SOURCE_SHEET).convert("RGBA")
	top_hud = _build_top_hud_placeholder()
	TOP_HUD_IMAGE.parent.mkdir(parents=True, exist_ok=True)
	top_hud.save(TOP_HUD_IMAGE)
	print(f"Wrote {TOP_HUD_IMAGE}.")

	start_menu_map_rooms = _extract_start_menu_map_room_atlas(sheet)
	start_menu_map_rooms.save(START_MENU_MAP_ROOM_ATLAS)
	print(f"Wrote {START_MENU_MAP_ROOM_ATLAS}.")


def _build_top_hud_placeholder() -> Image.Image:
	reference = Image.open(TOP_HUD_REFERENCE).convert("RGBA")
	_replace_colors(reference, TOP_HUD_PLACEHOLDER_COLORS, (0, 0, 0))

	top_hud = Image.new("RGBA", TOP_HUD_CANVAS_SIZE, (0, 0, 0, 255))
	top_hud.alpha_composite(reference, TOP_HUD_REFERENCE_OFFSET)
	return top_hud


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
	_replace_colors(image, {SPRITE_SHEET_GREEN}, SPRITE_SHEET_GREEN, 0)


def _replace_colors(
	image: Image.Image,
	source_colors: set[tuple[int, int, int]],
	target_color: tuple[int, int, int],
	target_alpha: int = 255,
) -> None:
	pixels = image.load()
	for y in range(image.height):
		for x in range(image.width):
			red, green, blue, alpha = pixels[x, y]
			if alpha > 0 and (red, green, blue) in source_colors:
				pixels[x, y] = (*target_color, target_alpha)


if __name__ == "__main__":
	main()
