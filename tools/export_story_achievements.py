"""Run with Pillow installed to export Japanese Game Center metadata and icons."""
import csv
from io import BytesIO, StringIO
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

from PIL import Image

SPRITES = Path(__file__).resolve().parents[1] / "AozoraZunda/Assets.xcassets/Sprites"
REWARDS = ["ポロンの星", "タクの切符", "タマの鈴", "銀河鉄道の絵", "山猫軒の看板", "押し花のしおり", "丸眼鏡と司書の名札"]


def export(destination):
    metadata = StringIO()
    writer = csv.writer(metadata)
    writer.writerow(["id", "locale", "title", "before", "after", "points", "icon"])
    with ZipFile(destination, "w", compression=ZIP_DEFLATED) as archive:
        for i, reward in enumerate(REWARDS):
            chapter = {0: "序章", 6: "終章"}.get(i, f"第{i}章")
            key = {0: "prologue", 6: "epilogue"}.get(i, f"chapter{i}")
            name = f"{key}.png"
            writer.writerow([f"harumidiv.AozoraZunda.story.{key}Cleared", "ja-JP", reward,
                             f"{chapter}を最後まで読む", f"{chapter}を読み、{reward}を手に入れた。", 10, name])
            item = Image.open(SPRITES / f"sprite_keepsake_{i}.imageset/keepsake_{i}.png").convert("RGBA")
            item = item.crop(item.getbbox())
            scale = 640 // max(item.size)
            item = item.resize((item.width * scale, item.height * scale), Image.Resampling.NEAREST)
            icon = Image.new("RGB", (1024, 1024), "#242346")
            icon.paste(item, (512 - item.width // 2, 512 - item.height // 2), item)
            buf = BytesIO()
            icon.save(buf, "PNG")
            archive.writestr(name, buf.getvalue())
        archive.writestr("achievements.csv", metadata.getvalue().encode("utf-8-sig"))


if __name__ == "__main__":
    import sys
    export(sys.argv[1])
