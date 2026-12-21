from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image

# Pillow >= 9.1 moved the resampling filters to Image.Resampling.
LANCZOS = getattr(Image, "Resampling", Image).LANCZOS

# Project / game configuration
GAME_RESOLUTION = (1920, 1080)
FRAME_SIZE = (256, 256)

# Source sprite sheet layout: 8 columns x 3 rows
COLS = 8
ROWS = 3

# 0-based cells: idle = row 1 (human 1-based); attack = rows 2 and 3.
IDLE_CELLS = [(0, col) for col in range(COLS)]
ATTACK_CELLS = [(1, col) for col in range(COLS)] + [(2, col) for col in range(COLS)]

# Leave a small transparent margin around the character.
SPRITE_PADDING = 12

# Default output: assets/sprites/player (Godot convention, snake_case).
DEFAULT_OUTPUT = Path("assets") / "sprites" / "player"


def get_project_root() -> Path:
    """The script is expected to live in the project's Python/ directory."""
    return Path(__file__).resolve().parent.parent


def extract_cell(sheet: Image.Image, row: int, col: int) -> Image.Image:
    cell_w = sheet.width // COLS
    cell_h = sheet.height // ROWS
    x0 = col * cell_w
    y0 = row * cell_h
    return sheet.crop((x0, y0, x0 + cell_w, y0 + cell_h))


def trim_transparent(image: Image.Image) -> Image.Image:
    """Crop transparent margins while retaining the complete visible sprite."""
    alpha = image.getchannel("A")
    # Discard only very faint segmentation residue.
    mask = alpha.point(lambda value: 255 if value >= 24 else 0)
    bbox = mask.getbbox()
    if bbox is None:
        raise ValueError("A frame contains no visible character after background removal.")

    x0, y0, x1, y1 = bbox
    pad = SPRITE_PADDING
    bbox = (
        max(0, x0 - pad),
        max(0, y0 - pad),
        min(image.width, x1 + pad),
        min(image.height, y1 + pad),
    )
    return image.crop(bbox)


def fit_frame(image: Image.Image) -> Image.Image:
    """Fit a sprite proportionally inside a transparent 256x256 canvas."""
    canvas_w, canvas_h = FRAME_SIZE
    available_w = canvas_w - 2 * SPRITE_PADDING
    available_h = canvas_h - 2 * SPRITE_PADDING

    scale = min(available_w / image.width, available_h / image.height)
    new_size = (
        max(1, round(image.width * scale)),
        max(1, round(image.height * scale)),
    )
    sprite = image.resize(new_size, LANCZOS)

    canvas = Image.new("RGBA", FRAME_SIZE, (0, 0, 0, 0))
    # Center horizontally and align the character to the bottom with padding.
    x = (canvas_w - sprite.width) // 2
    y = canvas_h - sprite.height - SPRITE_PADDING
    canvas.alpha_composite(sprite, (x, y))
    return canvas


def process_animation(
    sheet: Image.Image,
    cells: list[tuple[int, int]],
    name: str,
    output_dir: Path,
    fps: int,
) -> dict:
    frames: list[Image.Image] = []

    for row, col in cells:
        cell = extract_cell(sheet, row, col)
        trimmed = trim_transparent(cell)
        frames.append(fit_frame(trimmed))

    animation_dir = output_dir / name
    animation_dir.mkdir(parents=True, exist_ok=True)

    frame_names = []
    for index, frame in enumerate(frames):
        filename = f"{name}_{index:02d}.png"
        frame.save(animation_dir / filename)
        frame_names.append(f"{name}/{filename}")

    # Horizontal spritesheet. Each cell remains exactly 256x256.
    strip = Image.new(
        "RGBA",
        (FRAME_SIZE[0] * len(frames), FRAME_SIZE[1]),
        (0, 0, 0, 0),
    )
    for index, frame in enumerate(frames):
        strip.alpha_composite(frame, (index * FRAME_SIZE[0], 0))
    strip.save(output_dir / f"{name}.png")

    return {
        "spritesheet": f"{name}.png",
        "frame_directory": name,
        "frame_count": len(frames),
        "frame_width": FRAME_SIZE[0],
        "frame_height": FRAME_SIZE[1],
        "fps": fps,
        "loop": name == "idle",
        "frames": frame_names,
    }


def has_alpha(source: Image.Image) -> bool:
    """True when the input already carries transparency (skip rembg)."""
    if source.mode in ("RGBA", "LA"):
        return source.getchannel("A").getextrema()[0] < 255
    return source.mode == "P" and "transparency" in source.info


def remove_background(image: Image.Image) -> Image.Image:
    """Lazy rembg import: --help and --skip-background-removal work without it."""
    try:
        from rembg import remove
    except ImportError as exc:
        raise SystemExit(
            "rembg is not installed. Run: pip install -r Python/requirements.txt"
        ) from exc
    return remove(image).convert("RGBA")


def load_sheet(path: Path, skip_background_removal: bool) -> Image.Image:
    with Image.open(path) as opened:
        opened.load()
        source = opened.copy()

    if skip_background_removal or has_alpha(source):
        return source.convert("RGBA")

    print("Removing the background. The first run may download an AI model...")
    return remove_background(source.convert("RGB"))


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Extract Mr. Knight animations into the project's assets folder."
    )
    parser.add_argument(
        "image",
        type=Path,
        help="Input sprite sheet image (8 columns x 3 rows).",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=None,
        help="Output directory. Defaults to <project root>/assets/sprites/player.",
    )
    parser.add_argument(
        "--skip-background-removal",
        action="store_true",
        help="Keep the input as-is (use when the sheet already has transparency).",
    )
    args = parser.parse_args()

    source_path = args.image.expanduser().resolve()
    if not source_path.is_file():
        raise SystemExit(f"Input image not found: {source_path}")

    project_root = get_project_root()
    output_dir = (
        args.out.expanduser().resolve()
        if args.out is not None
        else project_root / DEFAULT_OUTPUT
    )

    transparent_sheet = load_sheet(source_path, args.skip_background_removal)
    if transparent_sheet.width % COLS != 0 or transparent_sheet.height % ROWS != 0:
        raise SystemExit(
            "Invalid sprite sheet dimensions: width must divide by 8 "
            "and height must divide by 3."
        )

    output_dir.mkdir(parents=True, exist_ok=True)

    idle = process_animation(transparent_sheet, IDLE_CELLS, "idle", output_dir, fps=8)
    attack = process_animation(transparent_sheet, ATTACK_CELLS, "attack", output_dir, fps=12)

    metadata = {
        "character": "Mr. Knight",
        "game_resolution": {
            "width": GAME_RESOLUTION[0],
            "height": GAME_RESOLUTION[1],
        },
        "frame_size": {
            "width": FRAME_SIZE[0],
            "height": FRAME_SIZE[1],
        },
        "source_sheet": {
            "columns": COLS,
            "rows": ROWS,
            "path": str(source_path),
        },
        "animations": {
            "idle": idle,
            "attack": attack,
        },
        "notes": [
            "All exported animation frames are exactly 256x256 pixels.",
            "Character proportions are preserved; frames are not stretched.",
            "The idle animation uses source row 1.",
            "The attack animation uses source rows 2 and 3.",
            "Background removal is automatic and may require manual cleanup.",
            "The generated source is a visual draft; inspect frame continuity before release.",
        ],
    }

    metadata_path = output_dir / "sprites.json"
    metadata_path.write_text(
        json.dumps(metadata, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )

    print(f"Export complete: {output_dir}")
    print(f"Frame size: {FRAME_SIZE[0]}x{FRAME_SIZE[1]}")
    print(f"Game resolution metadata: {GAME_RESOLUTION[0]}x{GAME_RESOLUTION[1]}")
    print(f"Metadata: {metadata_path}")


if __name__ == "__main__":
    main()
