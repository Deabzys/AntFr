"""Rebuilds every copy of the logo from assets/logo.png.

Usage: python tools/build_logo.py
Expects a single dark color on a white background (8-bit PNG). The program gets that color
on white and the plugin gets white on that color. Writes:
  assets/logo.svg, assets/icon-program.svg, assets/icon-program.ico
  assets/icon-plugin.svg, assets/icon-plugin.png (upload it to Roblox after a change and
  put the new id in plugin/src/UiLibrary/Logo.luau)
  internal/app/dashboard/index.html            the drawing inside <svg id="logo">
  cmd/assetreuploader/rsrc_windows_amd64.syso  the icon Go links into the .exe
  plugin/src/UiLibrary/LogoPixels.luau         the pixels the plugin draws
Run tools/build_plugin.py and the Go build afterwards.
"""
import base64
import math
import re
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ICON_SIZES = (16, 20, 24, 32, 40, 48, 64, 256)
# Roblox shrinks images without smoothing, so this is exactly twice the size on screen.
PLUGIN_SIZE = 72
STORE_SIZE = 512  # what Roblox asks for in a plugin icon
CORNER = 0.2  # corner radius, as a share of the side
WHITE = (255, 255, 255)


def read_png(path):
    """Returns the rows of raw bytes, width, height and bytes per pixel."""
    data = path.read_bytes()
    position, compressed = 8, b""
    while position < len(data):
        length, kind = struct.unpack(">I4s", data[position : position + 8])
        body = data[position + 8 : position + 8 + length]
        position += 12 + length
        if kind == b"IHDR":
            width, height, depth, color_type, _, _, interlace = struct.unpack(">IIBBBBB", body)
        elif kind == b"IDAT":
            compressed += body
    if depth != 8 or interlace or color_type not in (2, 6):
        raise SystemExit("assets/logo.png must be a plain 8-bit RGB or RGBA PNG")

    step = 3 if color_type == 2 else 4
    stride = width * step
    raw = zlib.decompress(compressed)
    previous, rows = bytearray(stride), []
    for y in range(height):
        method = raw[y * (stride + 1)]
        row = bytearray(raw[y * (stride + 1) + 1 : (y + 1) * (stride + 1)])
        for x in range(stride):
            left = row[x - step] if x >= step else 0
            up = previous[x]
            corner = previous[x - step] if x >= step else 0
            if method == 1:
                row[x] = (row[x] + left) & 255
            elif method == 2:
                row[x] = (row[x] + up) & 255
            elif method == 3:
                row[x] = (row[x] + (left + up) // 2) & 255
            elif method == 4:
                guess = left + up - corner
                nearest = min((abs(guess - left), 0, left), (abs(guess - up), 1, up), (abs(guess - corner), 2, corner))
                row[x] = (row[x] + nearest[2]) & 255
        rows.append(row)
        previous = row
    return rows, width, height, step


def load_logo():
    """Returns the ink color and how much ink (0 to 1) each pixel has."""
    rows, width, height, step = read_png(ROOT / "assets" / "logo.png")
    counts = {}
    for row in rows[::4]:
        for x in range(0, width * step, step * 4):
            color = tuple(row[x : x + 3])
            if sum(color) < 600:
                counts[color] = counts.get(color, 0) + 1
    color = max(counts, key=counts.get)
    channel = color.index(min(color))
    span = 255 - color[channel]
    # the 0.12 margins drop compression noise from the background and the ink
    ink = [
        [min(1, max(0, ((255 - value) / span - 0.12) / 0.76)) for value in row[channel::step]]
        for row in rows
    ]
    return color, ink, width, height


def trace(ink, width, height):
    """Marching squares: closed outlines around the ink, in pixel coordinates."""

    def level(x, y):
        return ink[y][x] - 0.5 if 0 <= x < width and 0 <= y < height else -0.5

    links = {}
    for y in range(-1, height):
        for x in range(-1, width):
            a, b, c, d = level(x, y), level(x + 1, y), level(x + 1, y + 1), level(x, y + 1)
            case = (a > 0) | (b > 0) << 1 | (c > 0) << 2 | (d > 0) << 3
            if case in (0, 15):
                continue
            top = (("h", x, y), (x + a / (a - b), y)) if (a > 0) != (b > 0) else None
            right = (("v", x + 1, y), (x + 1, y + b / (b - c))) if (b > 0) != (c > 0) else None
            bottom = (("h", x, y + 1), (x + d / (d - c), y + 1)) if (d > 0) != (c > 0) else None
            left = (("v", x, y), (x, y + a / (a - d))) if (a > 0) != (d > 0) else None
            edges = {
                1: [(left, top)], 2: [(top, right)], 3: [(left, right)], 4: [(right, bottom)],
                5: [(left, top), (right, bottom)], 6: [(top, bottom)], 7: [(left, bottom)], 8: [(bottom, left)],
                9: [(bottom, top)], 10: [(top, right), (bottom, left)], 11: [(bottom, right)], 12: [(right, left)],
                13: [(right, top)], 14: [(top, left)],
            }[case]
            for start, end in edges:
                links[start[0]] = (start[1], end[0])

    outlines = []
    while links:
        key, points = next(iter(links)), []
        while key in links:
            (x, y), key = links.pop(key)
            points.append((x + 0.5, y + 0.5))
        area = sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1])) / 2
        if abs(area) > 60:
            outlines.append(points)
    return outlines


def simplify(points, tolerance):
    """Ramer-Douglas-Peucker on a closed outline, starting at its farthest corner."""
    cx, cy = (sum(axis) / len(points) for axis in zip(*points))
    start = max(range(len(points)), key=lambda i: math.hypot(points[i][0] - cx, points[i][1] - cy))
    points = points[start:] + points[: start + 1]
    keep, stack = {0, len(points) - 1}, [(0, len(points) - 1)]
    while stack:
        first, last = stack.pop()
        (ax, ay), (bx, by) = points[first], points[last]
        length = math.hypot(bx - ax, by - ay)
        farthest, index = tolerance, None
        for i in range(first + 1, last):
            px, py = points[i]
            if length > 1e-6:
                distance = abs((bx - ax) * (ay - py) - (ax - px) * (by - ay)) / length
            else:
                distance = math.hypot(px - ax, py - ay)
            if distance > farthest:
                farthest, index = distance, i
        if index is not None:
            keep.add(index)
            stack += [(first, index), (index, last)]
    return [points[i] for i in sorted(keep)][:-1]


def shrink(ink, box, size, margin):
    """Averages the logo down to size x size alpha values (0 to 255)."""
    left, top, side = box
    height, width = len(ink), len(ink[0])
    scale = side / (size - 2 * margin)
    alpha = bytearray()
    for y in range(size):
        y0, y1 = top + (y - margin) * scale, top + (y + 1 - margin) * scale
        for x in range(size):
            x0, x1 = left + (x - margin) * scale, left + (x + 1 - margin) * scale
            total = 0
            for sy in range(max(0, math.floor(y0)), min(height, math.ceil(y1))):
                share = min(y1, sy + 1) - max(y0, sy)
                for sx in range(max(0, math.floor(x0)), min(width, math.ceil(x1))):
                    total += ink[sy][sx] * share * (min(x1, sx + 1) - max(x0, sx))
            alpha.append(min(255, round(255 * total / (scale * scale))))
    return bytes(alpha)


def tile(ink, box, size, colors):
    """The logo on a rounded square, as RGBA bytes. Small sizes get a thinner margin to stay readable."""
    front, back = colors
    coverage = shrink(ink, box, size, size * (0.06 if size <= 24 else 0.1))
    radius = size * CORNER
    pixels = bytearray()
    for y in range(size):
        for x in range(size):
            dx = max(radius - x - 0.5, x + 0.5 - (size - radius), 0)
            dy = max(radius - y - 0.5, y + 0.5 - (size - radius), 0)
            alpha = min(1, max(0, radius - math.hypot(dx, dy) + 0.5))
            share = coverage[y * size + x] / 255
            pixels += bytes(round(b + (f - b) * share) for f, b in zip(front, back))
            pixels.append(round(255 * alpha))
    return bytes(pixels)


def tile_svg(path, colors):
    """The same rounded square as a drawing: the inside of an <svg viewBox="0 0 256 256">."""
    front, back = map(hexadecimal, colors)
    return (
        f'<rect width="256" height="256" rx="{256 * CORNER:g}" fill="{back}"/>'
        f'<path fill="{front}" transform="translate(25.6 25.6) scale(.8)" d="{path}"/>'
    )


def hexadecimal(color):
    return "#%02x%02x%02x" % color


def png(size, pixels):
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    stride = size * 4
    rows = b"".join(b"\0" + pixels[y * stride : (y + 1) * stride] for y in range(size))
    header = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b"")


def bitmap(size, pixels):
    """The 32-bit bitmap format icons use, which older Windows dialogs still expect."""
    rows = b""
    for y in range(size - 1, -1, -1):
        for x in range(size):
            r, g, b, a = pixels[(y * size + x) * 4 : (y * size + x + 1) * 4]
            rows += bytes((b, g, r, a))
    mask = bytes((size + 31) // 32 * 4 * size)
    return struct.pack("<IiiHHIIiiII", 40, size, size * 2, 1, 32, 0, len(rows), 0, 0, 0, 0) + rows + mask


def icon_entry(size, image, reference, reference_format):
    return struct.pack("<BBBBHHI", size % 256, size % 256, 0, 0, 1, 32, len(image)) + struct.pack(
        reference_format, reference
    )


def ico(images):
    offset, entries = 6 + 16 * len(images), b""
    for size, image in images:
        entries += icon_entry(size, image, offset, "<I")
        offset += len(image)
    return struct.pack("<HHH", 0, 1, len(images)) + entries + b"".join(image for _, image in images)


def syso(images):
    """A COFF object with only a .rsrc section: the icons and the group that lists them."""
    group = struct.pack("<HHH", 0, 1, len(images))
    for index, (size, image) in enumerate(images, 1):
        group += icon_entry(size, image, index, "<H")
    icons = {index: image for index, (_, image) in enumerate(images, 1)}
    tree = {3: icons, 14: {1: group}}  # RT_ICON, RT_GROUP_ICON
    leaves = [image for resources in tree.values() for image in resources.values()]

    def directory(ids, targets):
        body = struct.pack("<IIHHHH", 0, 0, 0, 0, 0, len(ids))
        return body + b"".join(struct.pack("<II", i, target) for i, target in zip(ids, targets))

    folder = 0x80000000
    names_at = 16 + 8 * len(tree)
    languages_at = names_at + sum(16 + 8 * len(resources) for resources in tree.values())
    entries_at = languages_at + 24 * len(leaves)
    data_at = (entries_at + 16 * len(leaves) + 7) // 8 * 8

    types, names, position, leaf = [], b"", names_at, 0
    for resources in tree.values():
        types.append(folder | position)
        names += directory(list(resources), [folder | (languages_at + 24 * (leaf + i)) for i in range(len(resources))])
        position += 16 + 8 * len(resources)
        leaf += len(resources)
    section = directory(list(tree), types) + names
    section += b"".join(directory([1033], [entries_at + 16 * i]) for i in range(len(leaves)))

    entries, data, relocations = b"", b"", b""
    for index, image in enumerate(leaves):
        entries += struct.pack("<IIII", data_at + len(data), len(image), 0, 0)
        relocations += struct.pack("<IIH", entries_at + 16 * index, 0, 3)  # IMAGE_REL_AMD64_ADDR32NB
        data += image + bytes(-len(image) % 8)
    section += entries
    section += bytes(data_at - len(section)) + data

    section_at = 20 + 40
    relocations_at = section_at + len(section)
    symbols_at = relocations_at + len(relocations)
    header = struct.pack("<HHIIIHH", 0x8664, 1, 0, symbols_at, 1, 0, 0)
    header += struct.pack(
        "<8sIIIIIIHHI", b".rsrc", 0, 0, len(section), section_at, relocations_at, 0, len(leaves), 0, 0x40000040
    )
    symbol = struct.pack("<8sIhHBB", b".rsrc", 0, 1, 0, 3, 0)
    return header + section + relocations + symbol + struct.pack("<I", 4)


def main():
    color, ink, width, height = load_logo()
    outlines = trace(ink, width, height)
    xs = [x for points in outlines for x, _ in points]
    ys = [y for points in outlines for _, y in points]
    side = max(max(xs) - min(xs), max(ys) - min(ys))
    left, top = (min(xs) + max(xs) - side) / 2, (min(ys) + max(ys) - side) / 2
    box = (left, top, side)

    def number(value):
        return f"{value:.1f}".removesuffix(".0")

    path = ""
    for points in outlines:
        scaled = [f"{number((x - left) * 256 / side)} {number((y - top) * 256 / side)}" for x, y in simplify(points, 0.5)]
        path += "M" + "L".join(scaled) + "Z"
    program, plugin = (color, WHITE), (WHITE, color)

    def write_svg(name, inside):
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">{inside}</svg>\n'
        (ROOT / "assets" / name).write_text(svg, encoding="utf-8", newline="\n")

    write_svg("logo.svg", f'<path fill="{hexadecimal(color)}" d="{path}"/>')
    write_svg("icon-program.svg", tile_svg(path, program))
    write_svg("icon-plugin.svg", tile_svg(path, plugin))
    (ROOT / "assets" / "icon-plugin.png").write_bytes(png(STORE_SIZE, tile(ink, box, STORE_SIZE, plugin)))

    page = ROOT / "internal" / "app" / "dashboard" / "index.html"
    html, count = re.subn(
        r'(<svg id="logo"[^>]*>).*?(</svg>)',
        lambda match: match[1] + tile_svg(path, program) + match[2],
        page.read_bytes().decode("utf-8"),
    )
    if count != 1:
        raise SystemExit("could not find the logo in the dashboard")
    page.write_bytes(html.encode("utf-8"))

    images = [(size, (png if size == 256 else bitmap)(size, tile(ink, box, size, program))) for size in ICON_SIZES]
    (ROOT / "assets" / "icon-program.ico").write_bytes(ico(images))
    (ROOT / "cmd" / "assetreuploader" / "rsrc_windows_amd64.syso").write_bytes(syso(images))

    pixels = base64.b64encode(tile(ink, box, PLUGIN_SIZE, plugin)).decode()
    (ROOT / "plugin" / "src" / "UiLibrary" / "LogoPixels.luau").write_text(
        "-- Generated from assets/logo.png by tools/build_logo.py. Four bytes per pixel, in base64.\n"
        f'return {{ size = {PLUGIN_SIZE}, rgba = "{pixels}" }}\n',
        encoding="utf-8",
        newline="\n",
    )
    print(f"{hexadecimal(color)}, {len(outlines)} outlines, {len(path)} byte path")


if __name__ == "__main__":
    main()
