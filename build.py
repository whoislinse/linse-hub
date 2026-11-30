import argparse
import hashlib
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parent
OUTPUT = ROOT / "SuperExternal.luau"
MODULES = ("Theme", "Fixtures", "Assets", "Motion", "Widgets", "Navigation", "Controls", "Panel", "Bootstrap")


def lua_bytes(data):
    chunks = []
    for start in range(0, len(data), 768):
        encoded = []
        for byte in data[start:start + 768]:
            if byte in (34, 92):
                encoded.append(chr(92) + chr(byte))
            elif 32 <= byte <= 126:
                encoded.append(chr(byte))
            else:
                encoded.append(chr(92) + f"{byte:03d}")
        chunks.append('        "' + "".join(encoded) + '",')
    return "\n".join(chunks)


def asset(key, filename, rectangles):
    png = (ROOT / "assets" / filename).read_bytes()
    sprites = json.loads((ROOT / "assets" / rectangles).read_text(encoding="utf-8"))
    digest = hashlib.sha256(png).hexdigest()[:16]
    lines = [f"    {key} = {{", f'        filename = "{key.lower()}-{digest}.png",']
    if "scale" in sprites:
        lines.append(f'        scale = {sprites["scale"]},')
        sprites = sprites["sprites"]
    lines.append("        sprites = {")
    for name, rect in sprites.items():
        coordinates = ", ".join(map(str, rect))
        escaped = json.dumps(name, ensure_ascii=False)
        lines.append(f"            [{escaped}] = {{{coordinates}}},")
    lines.extend(("        },", "        bytes = table.concat({", lua_bytes(png), "        }),", "    },"))
    return "\n".join(lines)


def bundle():
    parts = ['local FontFamilyAsset = ""', "local Modules = {}"]
    for name in MODULES:
        source = (ROOT / "src" / f"{name}.luau").read_text(encoding="utf-8").strip()
        body = "\n".join("    " + line if line else "" for line in source.splitlines())
        parts.append(f"Modules.{name} = (function()\n{body}\nend)()")

    parts.append("\n".join((
        "local Atlas = {",
        asset("Paper", "paper-atlas.png", "sprites.json"),
        asset("Text", "paper-text.png", "text.json"),
        "}",
    )))
    parts.append("return Modules.Bootstrap.mount(Modules, Atlas, FontFamilyAsset)")
    return "\n\n".join(parts) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    result = bundle()
    if args.check:
        if not OUTPUT.is_file() or OUTPUT.read_text(encoding="utf-8") != result:
            parser.exit(1, "SuperExternal.luau is out of date. Run python build.py.\n")
    else:
        OUTPUT.write_text(result, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
