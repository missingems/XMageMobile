import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common

M = common.MANIFEST
FINAL = os.environ.get("ART_FINAL", common.work("final", "x")[:-2])


def load(path):
    if path.endswith(".heic"):
        png = common.work("tmp", os.path.basename(path) + ".png")
        subprocess.run(["sips", "-s", "format", "png", path, "--out", png], check=True, stdout=subprocess.DEVNULL)
        path = png
    return Image.open(path).convert("RGBA")


def main():
    os.makedirs(FINAL, exist_ok=True)
    width = 2400
    font = ImageFont.truetype(os.path.join(common.ROOT, "app", "XMageMobile", "Resources", "Fonts", "Skranji-Bold.ttf"), 22)
    title = font.font_variant(size=38)
    sections = [
        ("Table: beauty render", [("table_beauty", common.work("shots", "table_beauty.png"))], 1180),
        ("Table: baked mesh, unlit", [("table_baked", common.work("shots", "table_baked.png"))], 1180),
        ("Table with two mats and the toys, baked models", [("toys_on_table", common.work("shots", "toys_on_table.png"))], 1180),
        ("Mats", [(f"mat-{t}", common.work("shots", f"mat_{t}.png")) for t in M["mats"]["themes"]], 780),
        ("Token frames", [(f"frame-{n}", common.out(f"frame-{n}.png")) for n in M["frames"]["names"]], 384),
        ("Land coins", [(f"coin-{n}", common.out(f"coin-{n}.png")) for n in M["coins"]["names"]], 384),
        ("Badges", [(f"badge-{n}", common.out(f"badge-{n}.png")) for n in M["badges"]], 256),
        ("Buttons", [(n, common.out(n + ".png")) for n in M["ui"] if n.startswith("ui-button")], 540),
        ("Panels, ribbon, medallion", [(n, common.out(n + ".png")) for n in M["ui"] if not n.startswith("ui-button")], 960),
        ("Toys", [(f"toy-{n}", common.work("shots", f"toy_{n}.png")) for n in M["toys"]], 390),
        ("Backdrop and environment", [("backdrop", common.out("backdrop.heic")), ("environment", common.out("environment.heic"))], 1180),
    ]
    sheet = Image.new("RGBA", (width, 20000), (44, 62, 72, 255))
    draw = ImageDraw.Draw(sheet)
    y = 20
    for heading, items, cell in sections:
        draw.text((20, y), heading, font=title, fill="#FFE3A1")
        y += 56
        x, row = 20, 0
        for name, path in items:
            if not os.path.exists(path):
                continue
            picture = load(path)
            if name.startswith("mat-"):
                picture = picture.crop((340, 230, 1160, 540))
            if picture.width > cell:
                picture = picture.resize((cell, round(picture.height * cell / picture.width)), Image.LANCZOS)
            if x + picture.width > width - 10:
                x, y, row = 20, y + row + 40, 0
            sheet.alpha_composite(picture, (x, y))
            draw.text((x, y + picture.height + 4), name, font=font, fill="#F4E6C6")
            x += picture.width + 20
            row = max(row, picture.height)
        y += row + 60
    sheet.crop((0, 0, width, y)).convert("RGB").save(os.path.join(FINAL, "contact-sheet.png"))


main()
