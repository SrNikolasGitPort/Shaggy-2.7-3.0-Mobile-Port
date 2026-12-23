import os
import re
import shutil

from PIL import Image

Image.MAX_IMAGE_PIXELS = None

LIMIT = 4096
HARD_LIMIT = 8192
PADDING = 2
ROOTS = ("assets/preload/images", "assets/shared/images")
STRAY = "assets/preload/music/images"
TAG = re.compile(r"<SubTexture\b[^>]*>")


def attribute(tag, name):
    return int(float(re.search(r'\b%s="(-?[\d.]+)"' % name, tag).group(1)))


def pack(sizes, width):
    places = {}
    x = y = shelf = used = 0
    for key, (w, h) in sorted(sizes.items(), key=lambda item: (-item[1][1], -item[1][0])):
        if x + w > width:
            x = 0
            y += shelf + PADDING
            shelf = 0
        places[key] = (x, y)
        used = max(used, x + w)
        x += w + PADDING
        shelf = max(shelf, h)
    return places, used, y + shelf


def repack(png, xml):
    with Image.open(png) as source:
        if max(source.size) <= LIMIT:
            return
        sheet = source.convert("RGBA")

    with open(xml, encoding="utf-8-sig", newline="") as file:
        text = file.read()

    frames = {}
    keys = []
    for tag in TAG.findall(text):
        x, y, w, h = (attribute(tag, name) for name in ("x", "y", "width", "height"))
        image = sheet.crop((x, y, x + w, y + h))
        key = (image.size, image.tobytes())
        frames.setdefault(key, image)
        keys.append(key)

    sizes = {key: image.size for key, image in frames.items()}
    for width in (LIMIT, HARD_LIMIT):
        places, used, height = pack(sizes, width)
        if height <= (LIMIT if width == LIMIT else HARD_LIMIT):
            break
    else:
        places, used, height = pack(sizes, LIMIT)

    if used > HARD_LIMIT or height > HARD_LIMIT or used * height >= sheet.width * sheet.height:
        print("kept", png, sheet.size)
        return

    result = Image.new("RGBA", (used, height))
    for key, image in frames.items():
        result.paste(image, places[key])
    result.save(png, optimize=False)

    index = iter(keys)

    def move(match):
        x, y = places[next(index)]
        tag = re.sub(r'\bx="-?[\d.]+"', 'x="%d"' % x, match.group(0), count=1)
        return re.sub(r'\by="-?[\d.]+"', 'y="%d"' % y, tag, count=1)

    with open(xml, "w", encoding="utf-8", newline="") as file:
        file.write(TAG.sub(move, text))

    print("repacked", png, sheet.size, "->", result.size)


def main():
    shutil.rmtree(STRAY, ignore_errors=True)
    for root in ROOTS:
        for folder, _, files in os.walk(root):
            for name in sorted(files):
                base, extension = os.path.splitext(os.path.join(folder, name))
                if extension.lower() == ".png" and os.path.exists(base + ".xml"):
                    repack(base + extension, base + ".xml")


if __name__ == "__main__":
    main()
