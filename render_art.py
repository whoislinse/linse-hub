import os
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image


ASSETS = Path(__file__).resolve().parent / "assets"


def edge_path():
    for key in ("ProgramFiles(x86)", "ProgramFiles"):
        directory = os.environ.get(key)
        if directory:
            edge = Path(directory) / "Microsoft" / "Edge" / "Application" / "msedge.exe"
            if edge.is_file():
                return edge
    raise RuntimeError("Microsoft Edge is required to rasterize the Paper artwork.")


def render():
    artwork = (ASSETS / "paper-art.svg").read_text(encoding="utf-8")
    svg = ET.fromstring(artwork)
    width, height = int(svg.attrib["width"]), int(svg.attrib["height"])
    with tempfile.TemporaryDirectory(prefix="paper-art-") as folder:
        temporary = Path(folder)
        html = temporary / "atlas.html"
        png = temporary / "capture.png"
        html.write_text(
            '<!doctype html><meta charset="utf-8"><style>'
            'html,body{margin:0;background:transparent;overflow:hidden}svg{display:block}'
            '</style>' + artwork,
            encoding="utf-8",
        )
        subprocess.run(
            [
                str(edge_path()), "--headless=new", "--disable-gpu", "--no-first-run",
                "--hide-scrollbars", "--force-device-scale-factor=1",
                "--default-background-color=00000000", f"--window-size={width},{height + 120}",
                f"--user-data-dir={temporary / 'edge'}", f"--screenshot={png}", html.as_uri(),
            ],
            check=True,
            timeout=45,
            capture_output=True,
            creationflags=subprocess.CREATE_NO_WINDOW,
        )
        with Image.open(png) as screenshot:
            atlas = screenshot.crop((0, 0, width, height))
            if atlas.mode != "RGBA" or atlas.getpixel((0, 0))[3] != 0 or not atlas.getbbox():
                raise RuntimeError("The Paper render did not produce a transparent atlas.")
            atlas.save(ASSETS / "paper-atlas.png", optimize=True)


if __name__ == "__main__":
    render()
