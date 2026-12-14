"""去水印 + 重命名小王子水彩素材。

水印位于右下角，所在区域是纯奶油底，用上方同宽高的干净区域覆盖即可。
"""
from pathlib import Path
from PIL import Image

DIR = Path(__file__).resolve().parent.parent / "assets" / "prince"

MAP = {
    "Hand_painted_children_s_pictur_2026-12-13T18-20-02.png": "hero_boy_fox.png",
    "Isolated_hand_painted_WATERCOL_2026-12-13T18-20-15.png": "rose_dome.png",
    "Hand_painted_WATERCOLOR_illust_2026-12-13T18-20-26.png": "planet.png",
}


def patch(img: Image.Image) -> Image.Image:
    w, h = img.size
    pw = int(w * 0.18)
    ph = int(h * 0.10)
    right = w - pw
    bottom = h - ph
    src_box = (right, bottom - ph - 120, w, bottom - 120)
    clean = img.crop(src_box)
    img = img.copy()
    img.paste(clean, (right, bottom))
    return img


for old, new in MAP.items():
    p = DIR / old
    if not p.exists():
        print(f"MISSING {old}")
        continue
    im = Image.open(p)
    out = patch(im)
    out.save(DIR / new)
    print(f"OK {old} -> {new}  {im.size[0]}x{im.size[1]}")

for f in sorted(DIR.glob("*.png")):
    print(f"  {f.name:24s} {f.stat().st_size:>8d} bytes")
