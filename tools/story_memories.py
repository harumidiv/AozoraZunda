"""Chapter keepsakes, room decorations and seven 192 × 112 pixel illustrations."""
from functools import lru_cache
from math import sin
from pathlib import Path
import random

from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parents[1] / "AozoraZunda/Assets.xcassets"
GOLD = "#ffd77a"
DARK = "#231c37"
WHITE = "#fff1cc"


@lru_cache(None)
def asset(name):
    path = next(ASSETS.glob(f"*/sprite_{name}.imageset/*.png"))
    with Image.open(path) as src:
        return src.convert("RGBA")


def star(d, x, y, r, color=WHITE):
    d.polygon([(x,y-r), (x+1,y-1), (x+r,y), (x+1,y+1),
               (x,y+r), (x-1,y+1), (x-r,y), (x-1,y-1)], color)


def keepsake(i):
    im = Image.new("RGBA", [(12,12),(14,9),(10,14),(26,15),(20,14),(9,16),(16,10)][i])
    d = ImageDraw.Draw(im)
    if i == 0:
        d.polygon([(6,0),(8,4),(11,4),(9,7),(10,11),(6,9),(2,11),(3,7),(0,4),(4,4)], GOLD, DARK)
        d.line((5,5,7,5), WHITE)
    elif i == 1:
        d.rectangle((0,0,13,8), "#f4bf7e", DARK)
        d.line((3,2,3,6),"#a65243")
        d.line((5,2,11,2), DARK)
        d.line((6,5,9,5), "#b86438")
        d.ellipse((10,4,12,6), "#8a5036")
    elif i == 2:
        d.line((4,0,4,7),DARK,2)
        d.line((2,3,7,3),"#c33340",2)
        d.ellipse((0,5,9,13), "#dd893d", DARK)
        d.ellipse((2,6,6,9), GOLD)
        d.line((2,10,7,10), DARK)
        d.point((5,11),DARK)
    elif i == 3:
        d.rectangle((0,0,25,14), "#c5814b", DARK)
        d.rectangle((2,2,23,12), "#304175")
        star(d,7,5,2)
        for x in [4,10,16]:
            d.rectangle((x,9,x+4,11),DARK)
            d.line((x+1,10,x+3,10),GOLD)
        d.point((14,5),WHITE)
        d.ellipse((18,3,21,6),WHITE)
    elif i == 4:
        d.rectangle((0,1,19,13),"#763d2d",DARK)
        d.rectangle((2,3,17,11),"#af633d",GOLD)
        d.polygon([(5,5),(8,7),(11,7),(14,5),(13,10),(6,10)],DARK)
        d.point((8,8),GOLD)
        d.point((11,8),GOLD)
    elif i == 5:
        d.rectangle((0,3,8,15),WHITE,DARK)
        d.line((4,3,6,0),"#b63147",2)
        d.line((4,7,4,13),"#589453")
        d.line((4,12,6,10),"#589453")
        star(d,4,8,3,"#b96e9d")
        d.point((4,8),GOLD)
    else:
        d.rectangle((5,5,15,9),GOLD,DARK)
        d.line((8,7,12,7),DARK)
        for x in (0,7):
            d.ellipse((x,0,x+6,6),"#a8c5e2",DARK)
            d.point((x+2,1),"white")
        d.point((6,3),DARK)
    return im


def illustration(i):
    im = Image.new("RGBA",(192,112),DARK)
    d = ImageDraw.Draw(im)
    rng = random.Random(319+i)
    sky = [("171538","67529a"),("83375b","ffad5b"),("b36950","ffc779"),
           ("100e35","4264a4"),("314359","df9263"),("1f224c","728bc4"),("706198","ffce93")]
    a,b = [bytes.fromhex(c) for c in sky[i]]
    for y in range(112):
        t = min(y//4/19,1)
        d.line((0,y,191,y),tuple(round(u+(v-u)*t) for u,v in zip(a,b)))

    def put(name,x,y,scale=1,flip=False):
        pic = asset(name) if isinstance(name,str) else name
        if flip:
            pic = pic.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if scale != 1:
            pic = pic.resize((pic.width*scale,pic.height*scale),Image.Resampling.NEAREST)
        im.alpha_composite(pic,(x,y))

    def hills(base,tone):
        for x in range(192):
            h = int(base + 5*sin(x/26) + 3*sin(x/9))
            d.line((x,h,x,112),tone)

    if i in (0,3,5):
        for _ in range(155):
            d.point((rng.randrange(192),rng.randrange(78)),rng.choice([WHITE,"#94a4d7","#8385c5"]))
        for x,y in [(17,31),(32,9),(74,23),(143,34),(170,15),(117,9)]:
            star(d,x,y,2)
    if i == 0:
        d.ellipse((110,13,150,53), "#b88d68")
        d.ellipse((113,16,147,50),GOLD)
        star(d,130,33,13)
        for x in (5,46,91,155,184):
            d.rectangle((x,0,x+3,81),DARK)
        d.rectangle((0,59,191,62),DARK)
        for x in (0,160):
            for y in (18,50):
                put("bookshelf_1",x,y)
        d.rectangle((0,80,191,111),"#663d43")
        for y in (82,93,105):
            d.line((0,y,191,y),DARK)
        put("player_side_stand",48,56,2)
        put("child_happy_0",94,56,2)
        put("item_picture_book",75,72)
        for x,y in [(108,50),(115,43),(112,31),(103,25)]:
            star(d,x,y,3,GOLD)
    elif i == 1:
        d.ellipse((96,21,144,69), "#ffdd86")
        for _ in range(14):
            x,y=rng.randrange(190),rng.randrange(10,48)
            d.line((x,y,x+rng.randrange(8,38),y),"#f79764")
        hills(58,"#aa5361")
        hills(68,"#673750")
        for x in range(0,192,16):
            put("melos_city_wall",x,62)
        put("melos_gate_arch",80,45)
        d.rectangle((0,78,191,111),"#503041")
        d.polygon([(84,78),(111,78),(170,111),(12,111)],"#e08b50")
        put("melos_down_stand",70,63,2)
        put("selinuntius",99,63,2)
        put("player_up_stand",35,74,2)
        put("taku_happy_0",142,75,2)
    elif i == 2:
        d.ellipse((119,6,162,49),"#ffe3a1")
        hills(42,"#ae5042")
        hills(52,"#7e3941")
        for x in range(0,193,18):
            d.rectangle((x,55,x+3,88),"#512f36")
        d.rectangle((0,59,191,62),DARK)
        d.rectangle((0,79,191,111),"#a55e42")
        for x in range(-10,202,20):
            d.line((x,79,x-12,111),"#6f3b34")
        for x in (0,170):
            d.rectangle((x,0,x+20,86),"#5e3432")
        for _ in range(22):
            x,y=rng.randrange(191),rng.randrange(65)
            d.line((x,y,x+3,y+1),rng.choice([GOLD,"#d85031"]))
        put("player_side_stand",51,51,2)
        put("tama_0",93,49,2)
        put("item_annotated_book",76,76)
        put(keepsake(2),137,6,2)
    elif i == 3:
        for _ in range(440):
            x=rng.randrange(192)
            d.point((x,round(69-x*0.32+rng.gauss(0,6))),rng.choice(["#7b85c7","#947ec1",WHITE]))
        d.ellipse((146,9,168,31),WHITE)
        d.ellipse((142,7,163,27),"#1d204e")
        for x in range(0,192,32):
            d.rectangle((x,53,x+30,77), "#233864", DARK)
            d.line((x,55,x+30,55),GOLD)
            for j in range(4):
                d.rectangle((x+3+j*7,59,x+7+j*7,67),GOLD)
            for j in (4,21):
                d.ellipse((x+j,73,x+j+6,79),DARK)
        d.rectangle((0,79,191,111),"#373e6a")
        d.line((0,80,191,80),WHITE)
        put("sachi_happy_0",62,59,2)
        put("author_0",107,55,2)
        put("item_letter",91,57)
        put("ginga_susuki",2,64,2)
        put("ginga_susuki",160,64,2)
    elif i == 4:
        hills(55,"#65394a")
        hills(65,"#41404f")
        for x in (7,26,141,152):
            put("snow_fir",x,30)
        for x in range(192):
            y=rng.randrange(69,86)
            d.line((x,y,x,112),rng.choice(["#945447","#bd7951","#d39b56"]))
        d.rectangle((0,88,191,111),"#663f42")
        put(keepsake(4),78,9,2)
        put("brother_elder_0",40,53,2)
        put("player_down_stand",81,61,2)
        put("brother_younger_0",119,53,2)
        for x in (38,77,153):
            star(d,x,51,4,GOLD)
    else:
        for x in (18,60,100,145,181):
            d.rectangle((x,0,x+4,74),DARK)
        d.rectangle((0,38,191,41),DARK)
        d.rectangle((0,70,191,111),"#74434a" if i==5 else "#ac6d4a")
        for y in (71,81,96):
            d.line((0,y,191,y), "#502e41")
        if i == 5:
            for x in (0,160):
                for y in (9,41):
                    put("bookshelf_2",x,y)
            put("haru_shadow_0",113,31,2)
            put("window_flower",42,42,2)
            put("item_lending_card",76,60,2)
            put(keepsake(5),107,72)
        else:
            d.ellipse((110,16,138,44),WHITE)
            put("fumi_0",80,21,2)
            put("counter",50,43,2)
            put("player_up_stand",54,64,2)
            put("haru_happy_0",110,62,2)
            put("window_flower",18,44,2)
            for x,y in [(73,21),(115,30),(96,13),(151,49)]:
                star(d,x,y,3)
    d.rectangle((1,1,190,110),outline="#d8a565")
    for x in (5,186):
        for y in (5,106):
            star(d,x,y,3,GOLD)
    return im


def sprites():
    return {**{f"memory_{i}":illustration(i) for i in range(7)},
            **{f"keepsake_{i}":keepsake(i) for i in range(7)}}


if __name__ == "__main__":
    from generate_pixel_art import write_asset_catalog
    write_asset_catalog(sprites())
