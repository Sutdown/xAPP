"""人设头像：从现有水彩插画里裁出三个角色，统一成方形对照图。

不生成新素材 —— 头像必须和页面用的是同一批笔触，否则一换人设就像贴了别的画册。
输出：assets/prince/avatar_{boy,rose,fox}.png
"""

from pathlib import Path

from PIL import Image

DIR = Path(__file__).resolve().parent.parent / "assets" / "prince"

# 裁切框按插画实际构图定（hero.png 631x760：男孩居中偏左，狐狸坐在他右边）
# (源文件, 左, 上, 右, 下)
CROPS = {
    # hero 里男孩头约在 (252, 365)、狐狸头约在 (380, 455)，按头肩特写取方框；
    # 玫瑰取花头为主，茎叶让出去 —— 46px 的头像看不清全身
    "boy": ("hero.png", 183, 320, 333, 470),
    "fox": ("hero.png", 360, 425, 500, 565),
    "rose": ("rose.png", 14, 22, 250, 258),
}

SIZE = 192
PAD = 0.06  # 角色四周留一点气，圆形裁切时不会贴边


def square(im: Image.Image) -> Image.Image:
    """补成正方形：透明画布居中，避免非等比拉伸把脸拉扁。"""
    side = max(im.size)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(im, ((side - im.width) // 2, (side - im.height) // 2), im)
    return canvas


def trim_alpha(im: Image.Image, floor: int = 8) -> Image.Image:
    box = im.getchannel("A").point(lambda v: 255 if v > floor else 0).getbbox()
    return im.crop(box) if box else im


for name, (src, l, t, r, b) in CROPS.items():
    im = Image.open(DIR / src).convert("RGBA").crop((l, t, r, b))
    im = trim_alpha(im)
    im = square(im)
    inner = int(SIZE * (1 - PAD * 2))
    im = im.resize((inner, inner), Image.LANCZOS)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    canvas.paste(im, ((SIZE - inner) // 2, (SIZE - inner) // 2), im)
    out = DIR / f"avatar_{name}.png"
    canvas.save(out, optimize=True)
    print(f"{out.name:18s} {canvas.size}  {out.stat().st_size // 1024} KB")

# 预览：三个头像放在纸底与米黄底上，按 46 / 28 两档实际尺寸放大看
paper = (0xFB, 0xFA, 0xF6)
cream = (0xFD, 0xF6, 0xE8)
rows = []
for name in CROPS:
    im = Image.open(DIR / f"avatar_{name}.png").convert("RGBA")
    cells = []
    for d, bgc in ((92, paper), (92, cream), (56, cream)):
        small = im.resize((d, d), Image.LANCZOS)
        mask = Image.new("L", (d, d), 0)
        from PIL import ImageDraw

        ImageDraw.Draw(mask).ellipse((0, 0, d - 1, d - 1), fill=255)
        cell = Image.new("RGB", (d + 16, d + 16), bgc)
        # 用图自身 alpha 合成到背景色上 —— 直接拿椭圆当 mask 会把透明区压成黑
        cell.paste(small, (8, 8), small)
        ring = Image.new("RGB", cell.size, bgc)
        ring.paste(cell, (0, 0))
        cell = ring
        cells.append(cell)
    w = sum(c.width for c in cells) + 12 * len(cells)
    row = Image.new("RGB", (w, max(c.height for c in cells)), paper)
    x = 0
    for c in cells:
        row.paste(c, (x, 0))
        x += c.width + 12
    rows.append(row)

W = sum(r.width for r in rows) + 16 * len(rows)
H = max(r.height for r in rows)
sheet = Image.new("RGB", (W, H), paper)
x = 0
for r in rows:
    sheet.paste(r, (x, 0))
    x += r.width + 16
sheet = sheet.resize((sheet.width * 2, sheet.height * 2), Image.LANCZOS)
out = Path(__file__).resolve().parent.parent / "build" / "chk_avatars.png"
out.parent.mkdir(exist_ok=True)
sheet.save(out)
print("preview", out)
