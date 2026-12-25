import glob
import json
import os
import re
import shutil

from PIL import Image

Image.MAX_IMAGE_PIXELS = None

LIMIT = 4096
WORTH = 4096
HARD_LIMIT = 8192
PADDING = 2
ROOTS = ("assets/preload/images", "assets/shared/images")
STRAY = "assets/preload/music/images"
TAG = re.compile(r"<SubTexture\b[^>]*>[ \t]*(?:\r?\n)?")
CHARACTERS = "assets/shared/images"
EXTRA = {
    "characters/shaggy": ("burst",),
    "characters/pshaggy": ("solo_legs",),
    "characters/Bf": ("BF idle dance",),
}


def used_prefixes():
    found = {}
    for path in glob.glob("assets/**/characters/*.json", recursive=True):
        try:
            with open(path, encoding="utf-8-sig") as file:
                data = json.load(file)
        except ValueError:
            continue
        image = data.get("image")
        if not image or not str(image).startswith("characters/"):
            continue
        names = found.setdefault(image, set())
        for animation in data.get("animations", []):
            names.add(animation["name"])
    for image, names in EXTRA.items():
        if image in found:
            found[image].update(names)
    return found


def drop_unused(text, prefixes):
    count = [0, 0]

    def check(match):
        name = re.search(r'\bname="([^"]*)"', match.group(0)).group(1)
        if any(name.startswith(prefix) for prefix in prefixes):
            count[0] += 1
            return match.group(0)
        count[1] += 1
        return ""

    result = TAG.sub(check, text)
    if not count[0] or not count[1]:
        return text, 0
    return result, count[1]


def attribute(tag, name):
    return int(float(re.search(r'\b%s="(-?[\d.]+)"' % name, tag).group(1)))


def attribute_or(tag, name, fallback):
    found = re.search(r'\b%s="(-?[\d.]+)"' % name, tag)
    return int(float(found.group(1))) if found else fallback


def set_attribute(tag, name, value):
    if re.search(r'\b%s="' % name, tag):
        return re.sub(r'\b%s="-?[\d.]+"' % name, '%s="%d"' % (name, value), tag, count=1)
    return re.sub(r'(\s*/?>)([ \t]*(?:\r?\n)?)$', r' %s="%d"\1\2' % (name, value), tag, count=1)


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


def repack(png, xml, prefixes=None):
    with Image.open(png) as source:
        if not prefixes and max(source.size) <= WORTH:
            return
        sheet = source.convert("RGBA")

    with open(xml, encoding="utf-8-sig", newline="") as file:
        text = file.read()

    removed = 0
    if prefixes:
        text, removed = drop_unused(text, prefixes)
        if removed:
            print("dropped", removed, "unused frames from", xml)

    frames = {}
    keys = []
    trims = []
    for tag in TAG.findall(text):
        x, y, w, h = (attribute(tag, name) for name in ("x", "y", "width", "height"))
        image = sheet.crop((x, y, x + w, y + h))
        left = top = 0
        if 'rotated="true"' not in tag:
            box = image.getchannel("A").getbbox()
            if box and box != (0, 0, w, h):
                left, top = box[0], box[1]
                image = image.crop(box)
        key = (image.size, image.tobytes())
        frames.setdefault(key, image)
        keys.append(key)
        trims.append((
            left,
            top,
            attribute_or(tag, "frameX", 0),
            attribute_or(tag, "frameY", 0),
            attribute_or(tag, "frameWidth", w),
            attribute_or(tag, "frameHeight", h),
        ))

    sizes = {key: image.size for key, image in frames.items()}
    for width in (LIMIT, HARD_LIMIT):
        places, used, height = pack(sizes, width)
        if height <= (LIMIT if width == LIMIT else HARD_LIMIT):
            break
    else:
        places, used, height = pack(sizes, LIMIT)

    if used > HARD_LIMIT or height > HARD_LIMIT or used * height >= sheet.width * sheet.height:
        print("kept", png, sheet.size)
        if removed:
            with open(xml, "w", encoding="utf-8", newline="") as file:
                file.write(text)
        return

    result = Image.new("RGBA", (used, height))
    for key, image in frames.items():
        result.paste(image, places[key])
    result.save(png, optimize=False)

    index = iter(zip(keys, trims))

    def move(match):
        key, (left, top, frame_x, frame_y, frame_w, frame_h) = next(index)
        x, y = places[key]
        width, height = key[0]
        tag = match.group(0)
        trimmed = (left, top) != (0, 0) or (width, height) != (attribute(tag, "width"), attribute(tag, "height"))
        tag = re.sub(r'\bx="-?[\d.]+"', 'x="%d"' % x, tag, count=1)
        tag = re.sub(r'\by="-?[\d.]+"', 'y="%d"' % y, tag, count=1)
        if trimmed:
            tag = set_attribute(tag, "width", width)
            tag = set_attribute(tag, "height", height)
            tag = set_attribute(tag, "frameX", frame_x - left)
            tag = set_attribute(tag, "frameY", frame_y - top)
            tag = set_attribute(tag, "frameWidth", frame_w)
            tag = set_attribute(tag, "frameHeight", frame_h)
        return tag

    with open(xml, "w", encoding="utf-8", newline="") as file:
        file.write(TAG.sub(move, text))

    print("repacked", png, sheet.size, "->", result.size)


def main():
    shutil.rmtree(STRAY, ignore_errors=True)
    prefixes = used_prefixes()
    for root in ROOTS:
        for folder, _, files in os.walk(root):
            for name in sorted(files):
                base, extension = os.path.splitext(os.path.join(folder, name))
                if extension.lower() == ".png" and os.path.exists(base + ".xml"):
                    key = os.path.relpath(base, root).replace(os.sep, "/")
                    own = prefixes.get(key) if root == CHARACTERS else None
                    repack(base + extension, base + ".xml", own)


if __name__ == "__main__":
    main()
