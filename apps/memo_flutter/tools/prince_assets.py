"""把小王子水彩素材处理成能"印"在纸上的插画。

原图三张（hero_boy_fox / rose_dome / planet_flat）四周是奶油底，玫瑰那张还罩着
一层玻璃罩的灰调。直接塞进 UI 会看到一块矩形贴纸，这里把它变成带 alpha 的
透明 PNG，于是插画既能落在 #FBFAF6 的纸面上，也能落在纯白卡片上。

抠图判据（不是纯亮度）：
    s = 彩度(max-min) + 1.5 × (255 - 亮度)
    alpha = clamp((s - 95) / (150 - 95))
奶油纸 s≈60、玻璃灰 s≈84，都被判成背景；墨线 s>200、红瓣 s≈290，全保留。
没用纯亮度是因为玫瑰那张的背景被玻璃罩压暗了，亮度阈值分不开背景和淡彩。

用法：python tools/prince_assets.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

DIR = Path(__file__).resolve().parent.parent / "assets" / "prince"

LOW, HIGH = 95.0, 150.0  # s 值区间：以下全透明，以上全不透明
TRIM_ALPHA = 24  # 裁边时把 alpha 低于这个值的像素当作空


def key_paper(im: Image.Image) -> Image.Image:
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    lum = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    chroma = rgb.max(axis=2) - rgb.min(axis=2)
    s = chroma + 1.5 * (255.0 - lum)
    alpha = np.clip((s - LOW) / (HIGH - LOW), 0.0, 1.0) * 255.0
    out = np.dstack([rgb, alpha]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def trim(im: Image.Image, pad: int = 6) -> Image.Image:
    """按 alpha 范围裁边。不能用 getbbox()——整张画布都算"非空"，裁不掉。"""
    alpha = np.asarray(im.split()[-1])
    ys, xs = np.where(alpha > TRIM_ALPHA)
    if len(xs) == 0:
        return im
    l, r = int(xs.min()), int(xs.max())
    t, b = int(ys.min()), int(ys.max())
    l, t = max(0, l - pad), max(0, t - pad)
    r, b = min(im.width, r + pad), min(im.height, b + pad)
    return im.crop((l, t, r, b))


def fit(im: Image.Image, max_side: int) -> Image.Image:
    """web 端要下载这些图，按最长边压到够用的尺寸就好。"""
    if max(im.size) <= max_side:
        return im
    scale = max_side / max(im.size)
    size = (max(1, int(im.width * scale)), max(1, int(im.height * scale)))
    return im.resize(size, Image.LANCZOS)


def keep_blobs(im: Image.Image, min_ratio: float = 0.0, largest_only: bool = False) -> Image.Image:
    """只保留够大的连通块，抹掉玻璃罩的弧线和竖条纹这类"不是主体的东西"。

    玫瑰那张一定要开：罩子的高光是画上去的灰白笔触，颜色不像背景，抠图抠不掉，
    但它和玫瑰不相连，按连通块面积一筛就干净了。
    """
    arr = np.asarray(im).copy()
    alpha = arr[..., 3]
    labels, count = ndimage.label(alpha > TRIM_ALPHA)
    if count <= 1:
        return im
    sizes = ndimage.sum(alpha > TRIM_ALPHA, labels, range(1, count + 1))
    keep = np.zeros(count + 1, dtype=bool)
    if largest_only:
        keep[int(np.argmax(sizes)) + 1] = True
    else:
        floor = sizes.max() * min_ratio
        keep[1:] = sizes >= floor
    mask = keep[labels]
    arr[..., 3] = np.where(mask, alpha, 0)
    return Image.fromarray(arr, "RGBA")


def save(im: Image.Image, name: str) -> None:
    path = DIR / name
    im.save(path, optimize=True)
    print(f"  {name:12s} {im.width}x{im.height}  {path.stat().st_size / 1024:.0f} KB")


def main() -> None:
    print("抠纸底：")

    # 全书主视觉：小王子与狐狸坐在星球上
    hero = Image.open(DIR / "hero_boy_fox.png")
    save(fit(trim(keep_blobs(key_paper(hero), 0.0004)), 760), "hero.png")

    # 星球：带环、顶上冒一株芽（源文件叫 planet_flat，输出是处理后的 planet）
    planet = Image.open(DIR / "planet_flat.png")
    save(fit(trim(keep_blobs(key_paper(planet), 0.0004)), 520), "planet.png")

    # 玫瑰：从玻璃罩那张里裁出花头和一束茎，罩子与土不要
    rose_src = Image.open(DIR / "rose_dome.png")
    w, h = rose_src.size
    rose = rose_src.crop(
        (int(w * 0.375), int(h * 0.245), int(w * 0.655), int(h * 0.605))
    )
    save(fit(trim(keep_blobs(key_paper(rose), largest_only=True)), 420), "rose.png")


if __name__ == "__main__":
    main()
