import json
import math
import os
from functools import cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ASSETS = Path(__file__).resolve().parent / "assets"
FONT = Path(os.environ["WINDIR"]) / "Fonts" / "bahnschrift.ttf"
SCALE = 2
WIDTH = 1024
STYLES = (
    (15, 350, 20, 0, (
        "Você", "Jogadores", "Atual", "Veículos", "Mira", "Armas", "Diversos",
        "Recursos (103)", "Statebags (746)", "Lua Executor", "Reviver Imediatamente",
        "Colete Máximo", "Força do Soco", "Corrida", "Soco Rápido", "Sem Colisão",
        "Invisível", "Deus", "Freecam", "Rolamento Inf.", "Sem Cair", "Sem Estamina",
        "À Prova d’Água", "NoClip", "Oxigênio Inf.", "Sessão Solo",
    )),
    (15, 350, 18, 0, ("Navegando por ", "Maze Bank", "Airport", "Pier")),
    (13, 350, 17, 0, ("Jogador", "Veículo", "Combate", "Outros", "Você")),
    (14, 350, 17, 0, ("Pesquisar", "Teleportar pro Waypoint", "Teleportar pro final da Rota")),
    (13, 350, 16, 0, ("Pressione", "para ver mais informações de", "Colete Máximo")),
    (12, 700, 15, 0, ("H",)),
    (13, 400, 15, 0.01, ("RatinhoMenu",)),
    (12, 350, 14, 0, ("Silver",)),
    (11, 400, 14, 0.02, ("9999 dias",)),
    (14, 600, 18, 0.02, ("198", "0")),
    (15, 400, 20, 0.02, ("Teleporte",)),
    (14, 400, 18, 0.02, ("-261, -1874, 26", "-1004, -2977, 14", "-1610, -960, 13")),
    (12, 400, 15, 0.01, ("v3.8.6",)),
    (14, 400, 19, 0.08, ("super-remake",)),
)


@cache
def face(size, weight):
    font = ImageFont.truetype(str(FONT), size * SCALE)
    font.set_variation_by_axes([weight, 100])
    return font


def render():
    image = Image.new("RGBA", (WIDTH, 1024))
    draw = ImageDraw.Draw(image)
    sprites = {}
    x = y = 2
    row_height = 0
    for size, weight, height, spacing, phrases in STYLES:
        font = face(size, weight)
        ascent, descent = font.getmetrics()
        tracking = spacing * size * SCALE
        for text in phrases:
            left, _, right, _ = font.getbbox(text, anchor="ls")
            origin = max(0, -left)
            width = math.ceil(origin + max(right, font.getlength(text)) + tracking * (len(text) - 1))
            scaled_height = height * SCALE
            if x + width + 2 > WIDTH:
                x, y = 2, y + row_height + 4
                row_height = 0

            baseline = y + (scaled_height - ascent - descent) / 2 + ascent
            position = x + origin
            if tracking:
                for index, character in enumerate(text):
                    advance = font.getlength(text[:index]) + tracking * index
                    draw.text((position + advance, baseline), character, "#FFFFFF", font, anchor="ls")
            else:
                draw.text((position, baseline), text, "#FFFFFF", font, anchor="ls")

            sprites[f"{size}:{weight}:{text}"] = [x, y, width, scaled_height]
            x += width + 4
            row_height = max(row_height, scaled_height)

    image.crop((0, 0, WIDTH, y + row_height + 2)).save(ASSETS / "paper-text.png", optimize=True)
    (ASSETS / "text.json").write_text(json.dumps(sprites, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    render()
