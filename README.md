# Topdown Adventure Study

Learning project for studying the first-dungeon structure and feel of the original top-down action-adventure format. This is for personal game-design study only, not a public game release.

The code and project organization should stay generic enough to support a later original top-down action-adventure game with hand-drawn assets.

## Public Repository Note

This GitHub repository is public. Private reference images and temporary derived placeholder graphics are intentionally kept out of Git. They can stay in the local workspace for study, but replace them with original/publishable assets before treating the project as a public release.

## Tooling

- Godot 4.7 stable standard build
- GDScript
- Git

## Open Or Run

From this folder:

```sh
godot --editor --path game
```

Run the first-room prototype directly:

```sh
godot --path game
```

The Godot project file is at `game/project.godot`.

The current local first-room prototype expects placeholder images under `game/assets/placeholders/`. Those files are ignored by Git while they are private study placeholders.

## Folder Structure

- `game/` - Godot project, scenes, scripts, and future gameplay systems.
- `design/` - design notes and planning.
- `design/references/` - private reference material.
- `design/dungeon_study/` - notes for dungeon layout, rooms, pacing, and encounter study.
- `art/` - art workspace.
- `art/source/` - editable source artwork.
- `art/export/` - exported game-ready art.
- `docs/` - technical notes and milestone summaries.
- `tools/` - small helper scripts or project tools.

## Current State

The local workspace currently contains a first-room walking prototype:

- Native `256 x 176` temporary room art from the provided reference.
- A generated placeholder tile atlas.
- A static `256 x 64` placeholder HUD strip.
- A sprite-based placeholder hero using arrow keys or WASD.
- Four-direction movement for the current first-room feel test.
- Basic collision for the room frame and visible block/statue tiles.
- No enemies, combat, items, or room transitions yet.
