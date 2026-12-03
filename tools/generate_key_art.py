"""章ごとのキーアートを、ゲームのドット絵スプライトから組み立てる。

使い方（Pillow が必要）:
    python3 tools/generate_key_art.py AozoraZunda/Assets.xcassets <出力フォルダ> [keyart_chapter1 ...]
出力した JPEG を Assets.xcassets/KeyArt/<名前>.imageset/ に置く。名前を省くと全章を描く。
192x128 のドット絵として描き、10倍に拡大して 1920x1280 にしてから、
やわらかい光とまわりの暗がりを足す。
"""

import glob
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ASSETS = Path(sys.argv[1])
OUT = Path(sys.argv[2])
W, H = 192, 128
UP = 10

_cache = {}


def sp(name):
    if name not in _cache:
        f = glob.glob(str(ASSETS / "*" / f"sprite_{name}.imageset" / "*.png"))[0]
        _cache[name] = Image.open(f).convert("RGBA")
    return _cache[name]


def hexc(v, a=255):
    return ((v >> 16) & 255, (v >> 8) & 255, v & 255, a)


class Scene:
    def __init__(self):
        self.img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
        self.d = ImageDraw.Draw(self.img)
        self.glows = []  # (x, y, r, color, strength) を下絵の座標で
        self.ghost_layers = []

    def grad(self, stops, y0=0, y1=H):
        """縦のグラデーション。境目を市松模様でまぜて、ドット絵らしくする"""
        n = y1 - y0
        for y in range(y0, y1):
            t = (y - y0) / max(1, n - 1) * (len(stops) - 1)
            i = min(int(t), len(stops) - 2)
            f = t - i
            a, b = hexc(stops[i]), hexc(stops[i + 1])
            # 4段階に丸めて、あいだは市松でまぜる
            q = f * 4
            lo = math.floor(q) / 4
            hi = min(1, lo + 0.25)
            frac = q - math.floor(q)
            for x in range(W):
                use_hi = frac > 0.5 if (x + y) % 2 == 0 else frac > 0.85
                ff = hi if use_hi else lo
                c = tuple(int(a[k] + (b[k] - a[k]) * ff) for k in range(3)) + (255,)
                self.img.putpixel((x, y), c)

    def rect(self, x0, y0, x1, y1, color):
        self.d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=hexc(color) if isinstance(color, int) else color)

    def px(self, x, y, color):
        if 0 <= x < W and 0 <= y < H:
            self.img.putpixel((x, y), hexc(color) if isinstance(color, int) else color)

    def stars(self, n, y1, seed, colors=(0xFFF6D0, 0xBFD8FF, 0xFFFFFF)):
        r = random.Random(seed)
        for _ in range(n):
            x, y = r.randrange(W), r.randrange(y1)
            c = r.choice(colors)
            self.px(x, y, c)
            if r.random() < 0.12:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    self.px(x + dx, y + dy, hexc(c, 140))

    def put(self, name, x, y, k=1, alpha=1.0, flip=False, tint=None):
        im = sp(name)
        if flip:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        if k != 1:
            im = im.resize((im.width * k, im.height * k), Image.NEAREST)
        if tint is not None:
            # 幽霊は青白く透かす
            t = Image.new("RGBA", im.size, hexc(tint))
            rgb = Image.blend(im.convert("RGB"), t.convert("RGB"), 0.35).convert("RGBA")
            rgb.putalpha(im.getchannel("A"))
            im = rgb
        if alpha < 1:
            a = im.getchannel("A").point(lambda v: int(v * alpha))
            im = im.copy()
            im.putalpha(a)
        self.img.alpha_composite(im, (x, y))
        return im.size

    def tile(self, name, x0, y0, x1, y1, k=1):
        im = sp(name)
        w, h = im.width * k, im.height * k
        for y in range(y0, y1, h):
            for x in range(x0, x1, w):
                self.put(name, x, y, k)

    def glow(self, x, y, r, color, strength=0.6):
        self.glows.append((x, y, r, color, strength))

    def render(self, path, vignette=0.55):
        big = self.img.resize((W * UP, H * UP), Image.NEAREST).convert("RGB")
        if self.glows:
            light = Image.new("RGB", big.size, (0, 0, 0))
            for x, y, r, color, s in self.glows:
                layer = Image.new("RGB", big.size, (0, 0, 0))
                dd = ImageDraw.Draw(layer)
                c = hexc(color)
                cc = tuple(int(v * s) for v in c[:3])
                R = r * UP
                dd.ellipse([x * UP - R, y * UP - R, x * UP + R, y * UP + R], fill=cc)
                layer = layer.filter(ImageFilter.GaussianBlur(R * 0.45))
                light = ImageChops.add(light, layer)
            big = ImageChops.screen(big, light)
        if vignette:
            mask = Image.new("L", big.size, 0)
            md = ImageDraw.Draw(mask)
            md.ellipse([-big.width * 0.15, -big.height * 0.2, big.width * 1.15, big.height * 1.2], fill=255)
            mask = mask.filter(ImageFilter.GaussianBlur(220))
            dark = Image.new("RGB", big.size, (4, 4, 14))
            inv = mask.point(lambda v: int((255 - v) * vignette))
            big = Image.composite(dark, big, inv)
        big.save(path, quality=88)
        return big


def sparkles(s, n, box, seed, names=("sparkle_0", "sparkle_1", "sparkle_2")):
    r = random.Random(seed)
    x0, y0, x1, y1 = box
    for _ in range(n):
        x, y = r.randrange(x0, x1), r.randrange(y0, y1)
        s.put(r.choice(names), x - 8, y - 8, 1, alpha=r.choice((0.6, 0.85, 1.0)))
        s.glow(x, y, 5, 0xFFE9A8, 0.35)


GHOST = 0xBFD8FF


# ---------------------------------------------------------------- 第1章 走れメロス
def chapter1():
    s = Scene()
    s.grad([0x2B1E4F, 0x7A3D6E, 0xE0745A, 0xFFC27A], 0, 78)
    # 沈む夕日
    s.d.ellipse([118, 52, 150, 84], fill=hexc(0xFFE6A0))
    s.glow(134, 66, 34, 0xFFB070, 0.75)
    # 遠くの山並み
    r = random.Random(1)
    for x in range(W):
        h1 = 62 + int(6 * math.sin(x / 17) + 4 * math.sin(x / 7 + 1))
        for y in range(h1, 80):
            s.px(x, y, 0x5B3A5E)
    # シラクスの町の城壁（右奥の丘の上）
    for x in range(150, 192, 4):
        top = 58 if (x // 4) % 3 else 54
        s.rect(x, top, x + 3, 74, 0x3E2A44)
    s.rect(150, 62, 192, 74, 0x3E2A44)
    s.rect(166, 46, 172, 62, 0x3E2A44)
    s.px(169, 50, 0xFFD27A)
    # 野原
    s.grad([0x4E6A3A, 0x2E4A2A, 0x1E3020], 74, H)
    # 道（手前から奥へ細くなる）
    for y in range(74, H):
        t = (y - 74) / (H - 74)
        cx = 120 + int(30 * (1 - t))
        hw = int(4 + 46 * t)
        for x in range(cx - hw, cx + hw):
            c = 0xC9A06A if (x * 7 + y * 3) % 11 else 0xA9845A
            s.px(x, y, c)
    s.glow(110, 100, 40, 0xFF9A60, 0.25)
    # 木
    s.put("melos_tree", 14, 54, 2)
    s.put("melos_tree", 170, 70, 1)
    # 草
    for i, x in enumerate(range(0, W, 16)):
        if not 70 < x < 170:
            s.put("melos_grass_1" if i % 2 else "melos_grass_2", x, 112, 1, alpha=0.9)
    # メロスが走る、ずんだもんが追いかける
    s.put("melos_side_step1", 106, 66, 3, flip=True)
    s.put("player_side_step1", 58, 82, 3)
    # タクの幽霊が見守る
    s.glow(36, 36, 16, GHOST, 0.55)
    s.put("taku_happy_0", 20, 20, 2, alpha=0.7, tint=GHOST)
    # 切符のしおり
    s.put("item_ticket_bookmark", 60, 28, 2)
    s.glow(76, 44, 12, 0xFFE9A8, 0.5)
    sparkles(s, 7, (40, 10, 180, 60), 11)
    return s


# ---------------------------------------------------------------- 第2章 吾輩は猫である
def chapter2():
    s = Scene()
    # 土壁と障子
    s.tile("neko_wall", 0, 0, W, 48, 1)
    s.rect(0, 0, W, 6, 0x4A2E1C)
    for x in range(48, 144, 16):
        for y in range(8, 72, 16):
            s.put("neko_shoji", x, y, 1)
    s.rect(46, 6, 146, 8, 0x5A3820)
    s.rect(46, 72, 146, 74, 0x5A3820)
    # 障子ごしの月明かり
    s.glow(96, 40, 40, 0xCFE0FF, 0.35)
    s.tile("neko_wall", 0, 48, 48, 74, 1)
    s.tile("neko_wall", 144, 48, W, 74, 1)
    s.rect(0, 72, W, 76, 0x4A2E1C)
    # 畳
    s.tile("neko_tatami_h", 0, 76, W, H, 1)
    # 夜なので全体を少し暗く、青く
    shade = Image.new("RGBA", (W, H), (16, 18, 50, 150))
    s.img.alpha_composite(shade)
    # 火鉢のあかり
    s.put("neko_brazier", 132, 78, 2)
    s.glow(148, 86, 26, 0xFF9A50, 0.7)
    # 書き込みだらけの文庫本と光る書き込み
    s.put("item_annotated_book", 70, 100, 1)
    s.glow(78, 108, 14, 0xFFE9A8, 0.45)
    s.put("note_glow_0", 66, 66, 1)
    s.put("note_glow_1", 104, 58, 1)
    s.put("note_glow_2", 90, 48, 1)
    s.put("note_glow_0", 120, 70, 1)
    for x, y in ((74, 74), (112, 66), (98, 56), (128, 78)):
        s.glow(x, y, 7, 0xFFE9A8, 0.4)
    # ずんだもんとタマ
    s.put("player_down_stand", 30, 70, 3)
    s.glow(108, 92, 14, GHOST, 0.3)
    s.put("tama_0", 92, 78, 2, alpha=0.88, tint=GHOST)
    sparkles(s, 6, (50, 30, 170, 80), 22)
    return s


# ---------------------------------------------------------------- 第3章 銀河鉄道の夜
def chapter3():
    s = Scene()
    s.grad([0x05071C, 0x0E1640, 0x1D2A66, 0x0A0F2E], 0, H)
    # 天の川
    r = random.Random(3)
    for i in range(900):
        t = r.random()
        x = int(t * W)
        y = int(10 + t * 60 + r.gauss(0, 9))
        s.px(x, y, r.choice((0xDDE6FF, 0x9FB8FF, 0xFFF2C8, 0x7E90D8)))
    for t in range(0, 100):
        s.glow(t * W / 100, 10 + t * 0.6 + 0, 7, 0x6E86E0, 0.06)
    s.stars(140, H, 31)
    # 星の中をゆく汽車（窓に灯り）
    ty = 36
    for i, x in enumerate(range(10, 150, 22)):
        yy = ty + int((x - 10) * 0.12)
        s.rect(x, yy, x + 20, yy + 10, 0x1A2140)
        s.rect(x, yy, x + 20, yy + 1, 0x3A4A80)
        for wx in range(x + 3, x + 18, 5):
            s.rect(wx, yy + 3, wx + 3, yy + 6, 0xFFE08A)
        s.glow(x + 10, yy + 5, 8, 0xFFD27A, 0.35)
    s.rect(150, 52, 168, 64, 0x111830)
    s.rect(162, 46, 166, 52, 0x111830)
    s.glow(172, 58, 6, 0xFFF2C8, 0.8)
    # 線路の光の帯
    for x in range(0, 176):
        y = ty + 11 + int((x - 10) * 0.12)
        s.px(x, y, 0x8FA8FF)
    # ホーム
    s.tile("ginga_platform", 0, 104, W, H, 1)
    s.rect(0, 102, W, 104, 0x6A7499)
    for x in range(0, W, 16):
        if x < 30 or x > 160:
            s.put("ginga_susuki", x, 88, 1, alpha=0.9)
    s.put("ginga_sign", 150, 82, 1)
    # ずんだもんとサチ
    s.put("player_up_stand", 64, 56, 3)
    s.glow(124, 80, 16, GHOST, 0.28)
    s.put("sachi_normal_0", 106, 58, 3, alpha=0.88, tint=GHOST)
    # 手紙
    s.put("item_letter", 88, 14, 2)
    s.glow(104, 28, 12, 0xFFF2C8, 0.5)
    sparkles(s, 8, (20, 10, 180, 80), 33)
    return s


# ---------------------------------------------------------------- 第4章 注文の多い料理店
def chapter4():
    s = Scene()
    s.grad([0x0B1420, 0x16263A, 0x22344A], 0, 90)
    s.stars(40, 30, 4)
    s.d.ellipse([20, 10, 36, 26], fill=hexc(0xF4F0D8))
    s.d.ellipse([25, 8, 40, 24], fill=hexc(0x0D1622))
    # 森のシルエット
    r = random.Random(4)
    for layer, (c, base) in enumerate(((0x15243A, 50), (0x0E1A2A, 62))):
        x = -10
        while x < W:
            h = r.randrange(18, 34)
            w = r.randrange(10, 18)
            for yy in range(base - h, 90):
                half = int((yy - (base - h)) * w / (2 * h)) + 1
                for xx in range(x - half, x + half):
                    s.px(xx, yy, c)
            x += r.randrange(8, 16)
    # 山猫の目
    for ex, ey in ((22, 66), (172, 60)):
        s.px(ex, ey, 0xFFE040)
        s.px(ex + 3, ey, 0xFFE040)
        s.glow(ex + 1, ey, 3, 0xFFE040, 0.5)
    # 山猫軒（西洋づくりの家）
    x0, x1, y0 = 56, 136, 40
    s.tile("yama_brick", x0, y0, x1, 96, 1)
    tri = [(x0 - 6, y0), (x1 + 6, y0), ((x0 + x1) // 2, y0 - 22)]
    s.d.polygon(tri, fill=hexc(0x3A2030))
    s.d.line(tri + [tri[0]], fill=hexc(0x1E1018))
    s.put("yama_signboard", 64, 40, 1)
    s.put("yama_signboard", 96, 40, 1)
    s.put("yama_door_0", 80, 64, 1)
    s.rect(80, 80, 112, 96, 0x2A1C14)
    s.glow(96, 72, 22, 0xFFD890, 0.55)
    # 窓
    for wx in (60, 122):
        s.rect(wx, 62, wx + 10, 76, 0xFFD27A)
        s.rect(wx + 4, 62, wx + 6, 76, 0x3A2416)
        s.glow(wx + 5, 69, 10, 0xFFB860, 0.45)
    # 地面
    s.grad([0x24301E, 0x141C12], 90, H)
    for x in range(0, W, 16):
        if x < 50 or x > 140:
            s.put("yama_susuki", x, 84, 1)
    # 兄弟とずんだもん
    s.glow(46, 100, 14, GHOST, 0.25)
    s.put("brother_elder_0", 30, 82, 2, alpha=0.88, tint=GHOST)
    s.glow(152, 102, 14, GHOST, 0.25)
    s.put("brother_younger_0", 136, 84, 2, alpha=0.88, tint=GHOST, flip=True)
    s.put("player_up_stand", 80, 90, 2)
    s.put("item_order_key", 104, 98, 1)
    s.glow(112, 106, 8, 0xFFE9A8, 0.5)
    sparkles(s, 5, (40, 30, 160, 90), 44)
    return s


# ---------------------------------------------------------------- 第5章 消えた本
def chapter5():
    s = Scene()
    s.tile("night_wall_upper", 0, 0, W, 64, 1)
    s.rect(0, 0, W, H, (0, 0, 0, 0))
    # 本棚がならぶ夜の図書室
    for x in range(0, W, 32):
        name = "bookshelf_empty" if x == 96 else "bookshelf_0"
        s.put(name, x, 16, 1)
        s.put("bookshelf_0" if x != 96 else "bookshelf_0", x, 48, 1)
    # すみの棚の、一冊ぶんの隙間
    s.rect(96, 16, 128, 48, (0, 0, 0, 0))
    s.put("bookshelf_0", 96, 16, 1)
    GAP = True
    s.tile("night_rug", 0, 80, W, H, 1)
    s.tile("floor_0", 0, 80, W, H, 1)
    # 夜の暗さ
    shade = Image.new("RGBA", (W, H), (10, 14, 50, 150))
    s.img.alpha_composite(shade)
    # 一冊ぶんの隙間（暗くしたあとで、光らせる）
    s.rect(108, 19, 113, 30, 0x050306)
    s.glow(110, 25, 12, 0xFFE0A0, 0.8)
    # 窓からの月明かり
    s.put("rain_window_0", 8, 12, 2)
    s.glow(24, 28, 26, 0xBFD0FF, 0.45)
    poly = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(poly).polygon([(8, 44), (40, 44), (120, H), (40, H)], fill=(190, 210, 255, 40))
    s.img.alpha_composite(poly)
    # 貸出カードの箱
    s.put("card_box", 150, 84, 2)
    s.glow(166, 92, 12, 0xFFE9A8, 0.4)
    # 本をかかえた小さな影
    s.put("haru_shadow_0", 140, 52, 2, alpha=0.8)
    s.glow(156, 66, 14, 0x9A7CFF, 0.35)
    # ずんだもん（後ろ姿で、隙間を見上げる）
    s.put("player_up_stand", 80, 74, 3)
    s.put("item_lending_card", 60, 70, 1)
    s.glow(68, 78, 7, 0xFFE9A8, 0.4)
    sparkles(s, 4, (90, 10, 140, 50), 55)
    return s


# ---------------------------------------------------------------- 終章 手袋を買いに
def finale():
    s = Scene()
    s.grad([0x0A1030, 0x1C2858, 0x3A4C86], 0, 80)
    s.stars(70, 60, 6)
    s.d.ellipse([140, 10, 164, 34], fill=hexc(0xFFF6D8))
    s.glow(152, 22, 22, 0xFFF0C0, 0.6)
    # 雪の町（遠く）
    for i, x in enumerate(range(24, 140, 24)):
        h = 18 + (i * 7) % 10
        s.rect(x, 70 - h, x + 20, 72, 0x2A3050)
        s.d.polygon([(x - 2, 70 - h), (x + 22, 70 - h), (x + 10, 62 - h)], fill=hexc(0xE8F0FF))
        s.rect(x + 7, 62 - h + 12, x + 13, 62 - h + 18, 0xFFD27A)
        s.glow(x + 10, 62 - h + 15, 7, 0xFFC070, 0.45)
    # 雪の野原
    s.grad([0xC8D4F0, 0xE8EEFF, 0xF4F6FF], 72, H)
    shade = Image.new("RGBA", (W, H), (40, 50, 110, 70))
    s.img.alpha_composite(shade)
    for x in (4, 170):
        s.put("snow_fir", x, 54, 1)
    s.put("snow_fir", 156, 70, 1)
    s.put("street_lamp_0", 132, 56, 1)
    s.glow(137, 59, 12, 0xFFD890, 0.6)
    # 足あと
    for i in range(8):
        s.px(40 + i * 9, 120 - i * 3, 0x9AA8D0)
        s.px(44 + i * 9, 118 - i * 3, 0x9AA8D0)
    # 狐の親子、ずんだもん、はる、おフミさん
    s.put("fox_mother", 12, 88, 2)
    s.put("fox_child", 44, 98, 2)
    s.put("player_down_stand", 78, 70, 3)
    s.put("item_mittens", 64, 84, 1)
    s.glow(72, 92, 9, 0xFF8A8A, 0.4)
    s.glow(140, 92, 20, GHOST, 0.22)
    s.put("haru_happy_0", 122, 80, 2, alpha=0.92, tint=GHOST)
    s.put("fumi_0", 148, 76, 2, alpha=0.9, tint=GHOST)
    # 雪
    r = random.Random(66)
    for _ in range(140):
        x, y = r.randrange(W), r.randrange(H)
        s.px(x, y, 0xFFFFFF)
        if r.random() < 0.2:
            s.glow(x, y, 2, 0xFFFFFF, 0.25)
    sparkles(s, 5, (100, 50, 180, 100), 67)
    return s


# ---------------------------------------------------------------- 序章 字を見ると眠いのだ
def prologue():
    s = Scene()
    # 雨の夜の図書室。奥に大きな窓、両側に本棚
    s.tile("night_wall_upper", 0, 0, W, 80, 1)
    s.rect(60, 4, 132, 70, 0x0B1230)
    s.grad([0x0B1230, 0x1C2A5C, 0x2E3F78], 6, 68)
    s.rect(60, 4, 132, 6, 0x4A3020)
    s.rect(60, 68, 132, 71, 0x5A3A24)
    s.rect(95, 6, 97, 68, 0x4A3020)
    s.rect(60, 36, 132, 38, 0x4A3020)
    r = random.Random(7)
    for _ in range(70):
        x, y = r.randrange(62, 130), r.randrange(6, 64)
        for k in range(4):
            s.px(x - k // 2, y + k, 0x8FA8E0)
    s.glow(96, 36, 40, 0x8FB0FF, 0.3)
    for x in (0, 28):
        s.put("bookshelf_0", x, 16, 1)
        s.put("bookshelf_0", x, 48, 1)
    for x in (136, 164):
        s.put("bookshelf_0", x, 16, 1)
        s.put("bookshelf_0", x, 48, 1)
    s.tile("floor_0", 0, 80, W, H, 1)
    s.put("night_rug", 48, 90, 2)
    shade = Image.new("RGBA", (W, H), (10, 14, 50, 130))
    s.img.alpha_composite(shade)
    # ランプのあかり
    s.put("lamp_0", 40, 66, 1)
    s.glow(48, 70, 18, 0xFFC070, 0.6)
    s.put("lamp_0", 144, 66, 1)
    s.glow(152, 70, 18, 0xFFC070, 0.6)
    # 宙に浮かぶ本
    for name, x, y in (("item_melos_book", 66, 22), ("item_annotated_book", 116, 18),
                       ("item_tebukuro_book", 88, 8), ("item_letter", 136, 40), ("item_tattered_book", 46, 42)):
        s.put(name, x, y, 1)
        s.glow(x + 8, y + 8, 10, 0xFFE9A8, 0.45)
    # 迷子の子がさがしている「あおい えほん」
    s.put("item_picture_book", 44, 104, 1)
    s.glow(52, 112, 12, 0x9FC0FF, 0.6)
    # まわりに集まる幽霊たち
    s.glow(30, 96, 16, GHOST, 0.25)
    s.put("child_cry_0", 14, 80, 2, alpha=0.9, tint=GHOST)
    s.glow(160, 92, 16, GHOST, 0.25)
    s.put("fumi_0", 146, 74, 2, alpha=0.9, tint=GHOST, flip=True)
    s.put("wanderer_wisp_0", 56, 64, 1, alpha=0.85)
    s.put("wanderer_wisp_0", 128, 60, 1, alpha=0.85)
    s.glow(64, 72, 6, GHOST, 0.4)
    s.glow(136, 68, 6, GHOST, 0.4)
    # まんなかに、後ろ姿のずんだもん
    s.put("player_up_stand", 72, 80, 3)
    sparkles(s, 9, (40, 4, 160, 70), 77)
    return s


SCENES = {
    "keyart_prologue": prologue,
    "keyart_chapter1": chapter1,
    "keyart_chapter2": chapter2,
    "keyart_chapter3": chapter3,
    "keyart_chapter4": chapter4,
    "keyart_chapter5": chapter5,
    "keyart_finale": finale,
}

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[3:] or list(SCENES)
    for name in only:
        SCENES[name]().render(OUT / f"{name}.jpg")
        print("wrote", name)
