"""Convert the supplied four-by-four white-matte player poses to a Godot atlas."""

import argparse
from collections import deque
from pathlib import Path

from PIL import Image, ImageOps

FRAME_SIZE = 64
ART_HEIGHT = 56
FOOT_BASELINE = 61
# Passing pose, open stride, opposite passing pose, opposite open stride.
# Offsets index the bottom eight source cells, row-major.
SIDE_CYCLE = (5, 4, 7, 0)


def largest_subject(rgb: Image.Image) -> Image.Image:
    """Remove the neutral matte and isolated specks without discarding the outline."""
    width, height = rgb.size
    colors = list(rgb.get_flattened_data() if hasattr(rgb, "get_flattened_data") else rgb.getdata())
    opaque = bytearray(
        not (min(pixel) >= 179 and max(pixel) - min(pixel) <= 67) for pixel in colors
    )
    largest: list[int] = []
    for start in range(len(opaque)):
        if not opaque[start]:
            continue
        component = [start]
        queue = deque([start])
        opaque[start] = 0
        while queue:
            index = queue.popleft()
            x = index % width
            neighbors = []
            if x > 0:
                neighbors.append(index - 1)
            if x < width - 1:
                neighbors.append(index + 1)
            if index >= width:
                neighbors.append(index - width)
            if index < len(opaque) - width:
                neighbors.append(index + width)
            for neighbor in neighbors:
                if opaque[neighbor]:
                    opaque[neighbor] = 0
                    component.append(neighbor)
                    queue.append(neighbor)
        if len(component) > len(largest):
            largest = component
    if not largest:
        raise ValueError("A grid cell has no detectable character")

    mask = bytearray(width * height)
    for index in largest:
        mask[index] = 255
    alpha = Image.frombytes("L", rgb.size, bytes(mask))
    result = Image.new("RGBA", rgb.size)
    result.paste(rgb, (0, 0), alpha)
    result.putalpha(alpha)
    return result.crop(alpha.getbbox())


def facing_right(frame: Image.Image) -> bool:
    """The exposed skin under the brim is left or right of the brim's center."""
    width, height = frame.size
    skin_columns: list[int] = []
    for y in range(round(height * 0.33), round(height * 0.46)):
        for x in range(width):
            r, g, b, a = frame.getpixel((x, y))
            if a and r > 132 and r - g >= 20 and r - b >= 38 and 7 <= g - b <= 63:
                skin_columns.append(x)
    if not skin_columns:
        raise ValueError("Could not find the profile face for a side pose")
    displacement = sum(skin_columns) / len(skin_columns) - (width - 1) / 2
    if abs(displacement) < width * 0.025:
        raise ValueError(f"Profile direction is ambiguous (face centroid {displacement:.1f}px from center)")
    return displacement > 0


def output_frame(frame: Image.Image, scale: float) -> Image.Image:
    width, height = frame.size
    scaled = frame.resize((round(width * scale), round(height * scale)), Image.Resampling.NEAREST)
    remove_edge_matte(scaled)
    scaled = scaled.crop(scaled.getbbox())
    cell = Image.new("RGBA", (FRAME_SIZE, FRAME_SIZE))
    cell.paste(scaled, ((FRAME_SIZE - scaled.width) // 2, FOOT_BASELINE - scaled.height))
    return cell


def remove_edge_matte(image: Image.Image) -> None:
    """Clean the neutral matte at silhouette pixels; warm skin and brim stay intact."""
    source = image.copy()
    width, height = source.size
    for y in range(height):
        for x in range(width):
            r, g, b, alpha = source.getpixel((x, y))
            if not alpha:
                continue
            neighbors = [
                source.getpixel((nx, ny)) if 0 <= nx < width and 0 <= ny < height else (0, 0, 0, 0)
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
            ]
            if all(pixel[3] for pixel in neighbors):
                continue
            chroma = max(r, g, b) - min(r, g, b)
            if min(r, g, b) >= 135 and chroma <= 52:
                image.putpixel((x, y), (0, 0, 0, 0))
            elif min(r, g, b) >= 95 and chroma <= 38:
                dark = [pixel for pixel in neighbors if pixel[3] and max(pixel[:3]) < 100]
                if dark:
                    image.putpixel((x, y), min(dark, key=lambda pixel: sum(pixel[:3])))


def process(source_path: Path, output_path: Path) -> None:
    source = Image.open(source_path).convert("RGB")
    step_x = source.width / 4
    step_y = source.height / 4
    poses: list[Image.Image] = []
    for row in range(4):
        for col in range(4):
            area = (round(col * step_x), round(row * step_y), round((col + 1) * step_x), round((row + 1) * step_y))
            poses.append(largest_subject(source.crop(area)))

    profiles: list[Image.Image] = []
    directions: list[str] = []
    for pose in poses[8:]:
        right = facing_right(pose)
        directions.append("R" if right else "L")
        profiles.append(pose if right else ImageOps.mirror(pose))

    right_cycle = [profiles[index] for index in SIDE_CYCLE]
    ordered = poses[:8] + right_cycle + [ImageOps.mirror(pose) for pose in right_cycle]
    scale = min(ART_HEIGHT / max(pose.height for pose in ordered), (FRAME_SIZE - 6) / max(pose.width for pose in ordered))
    atlas = Image.new("RGBA", (4 * FRAME_SIZE, 4 * FRAME_SIZE))
    right_cells: list[Image.Image] = []
    for index, pose in enumerate(ordered):
        if index >= 12:
            # Mirror the whole standardized cell, including odd-pixel padding.
            cell = ImageOps.mirror(right_cells[index - 12])
        else:
            cell = output_frame(pose, scale)
            if index >= 8:
                right_cells.append(cell)
        atlas.paste(cell, ((index % 4) * FRAME_SIZE, (index // 4) * FRAME_SIZE))

    output_path.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(output_path)
    print("Detected source profile directions:", " ".join(directions))
    print(f"Wrote a {atlas.width}×{atlas.height} RGBA atlas with a row-local foot baseline of {FOOT_BASELINE}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    process(args.source, args.output)
