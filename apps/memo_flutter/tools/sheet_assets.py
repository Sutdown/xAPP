"""从用户提供的小王子水彩贴纸总集（sheet_raw.jpg）里裁出各页要用的元素。

背景是奶油色纸面，直接矩形裁切会带一块底色。处理方式：
1. 以四角纸色为基准算颜色距离；
2. 距离低且从边缘连通的区域判为背景，抠成透明（保留主体内部的白色，
   比如绵羊的毛、玫瑰的留白，不会掏空）；
3. 按给定矩形裁切，输出最长边 ≤ max_side 的透明 PNG。

用法：python tools/sheet_assets.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

DIR = Path(__file__).resolve().parent.parent / "assets" / "prince"
SRC = DIR / "sheet_raw.jpg"

# (输出名, 裁切矩形 (l, t, r, b), 最长边上限)
CROPS = {
    "fox": ((254, 599, 425, 810), 360),             # 坐着望向右边的狐狸（侧栏）
    "prince_fox_sit": ((652, 60, 978, 349), 640),  # 小王子与卧着的狐狸（记录页页头）
    "prince_hug_fox": ((1273, 48, 1517, 324), 520),  # 小王子抱着狐狸（聊聊空白页）
    "dome_rose": ((28, 356, 200, 556), 420),        # 玻璃罩里的玫瑰（种下页页头）
    "watering_can": ((521, 415, 655, 507), 320),    # 水壶（种下页空状态）
    "sheep": ((751, 527, 937, 675), 400),           # 绵羊（记录页空状态「请给我画一只羊」）
    "moon": ((26, 841, 138, 971), 320),             # 月亮（足迹页页头）
    "stamp": ((548, 841, 747, 976), 420),           # 邮票（我的信息页脚）
    "scarf": ((944, 854, 1225, 970), 460),          # 围巾（设置页脚）
    "crown": ((1072, 720, 1178, 807), 240),         # 王冠（生长页里程碑）
    "stars": ((873, 393, 1006, 460), 320),          # 星星与流星（点缀）
    "cloud": ((196, 899, 340, 951), 320),           # 云（点缀）
    "book_open": ((838, 690, 1040, 824), 360),      # 摊开的书（空分类提示）
    "book_closed": ((600, 668, 782, 802), 320),     # 合上的蓝书（设置页页头）
    "sheep_sleep": ((1024, 570, 1248, 704), 380),   # 睡着的绵羊（足迹空日）
    "plane": ((1212, 372, 1524, 528), 460),         # 小飞机（侧栏页脚）
}

# 这些素材只保留最大连通块：旁边散落的珠子、云边不要
ONLY_MAIN = {"plane", "sheep_sleep"}


def key_background(im: Image.Image, bg: np.ndarray) -> Image.Image:
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    dist = np.sqrt(((rgb - bg) ** 2).sum(axis=2))
    alpha = np.clip((dist - 13.0) / 17.0, 0.0, 1.0)
    mask = alpha > 0.42
    # 只把与主体相连的浅色内部区域补实（保留绵羊毛、云朵等白色），
    # 外部纸面一律保持透明
    filled = ndimage.binary_fill_holes(mask)
    interior = filled & ~mask
    alpha = np.where(interior, 1.0, alpha)
    # 去掉孤立的小噪点
    keep = alpha > 0.12
    labels, n = ndimage.label(keep)
    if n > 1:
        sizes = ndimage.sum(keep, labels, range(1, n + 1))
        main = int(np.argmax(sizes)) + 1
        # 保留面积不小于主体 0.5% 的连通块（星星、花瓣、水花等小件）
        keep_ids = {i + 1 for i, s in enumerate(sizes) if s >= max(40, sizes.max() * 0.004)}
        keep_ids.add(main)
        drop = keep & ~np.isin(labels, list(keep_ids))
        alpha = np.where(drop, 0.0, alpha)
    out = np.dstack([rgb, alpha * 255.0]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def trim(im: Image.Image, pad: int = 6) -> Image.Image:
    alpha = np.asarray(im.split()[-1])
    ys, xs = np.where(alpha > 16)
    if len(xs) == 0:
        return im
    l, r = max(0, int(xs.min()) - pad), min(im.width, int(xs.max()) + pad + 1)
    t, b = max(0, int(ys.min()) - pad), min(im.height, int(ys.max()) + pad + 1)
    return im.crop((l, t, r, b))


def fit(im: Image.Image, max_side: int) -> Image.Image:
    if max(im.size) <= max_side:
        return im
    scale = max_side / max(im.size)
    return im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.LANCZOS)


def main() -> None:
    im = Image.open(SRC).convert("RGB")
    arr = np.asarray(im)
    bg = np.median(np.concatenate([
        arr[:6, :6].reshape(-1, 3), arr[:6, -6:].reshape(-1, 3),
        arr[-6:, :6].reshape(-1, 3), arr[-6:, -6:].reshape(-1, 3),
    ]), axis=0)
    print("paper bg:", bg)
    for name, (box, max_side) in CROPS.items():
        crop = im.crop(box)
        keyed = key_background(crop, bg)
        if name in ONLY_MAIN:
            a = np.array(keyed)
            alpha = a[..., 3]
            labels, n = ndimage.label(alpha > 12)
            if n > 1:
                sizes = ndimage.sum(alpha > 12, labels, range(1, n + 1))
                main = int(np.argmax(sizes)) + 1
                keep = ndimage.binary_dilation(labels == main, iterations=2)
                a[..., 3] = np.where(keep, alpha, 0)
                keyed = Image.fromarray(a, "RGBA")
        out = fit(trim(keyed), max_side)
        path = DIR / f"{name}.png"
        out.save(path, optimize=True)
        print(f"  {name:16s} {out.width}x{out.height}  {path.stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
    main()
