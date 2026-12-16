"""Dialogue portraits. Colours and accessories follow the map sprites."""
from PIL import Image, ImageDraw

INK = "#302338"
GOLD = "#f4bd55"
WHITE = "#fff2d9"
# Hair, highlight, coat, headwear
PEOPLE = {
    "child": ("684238", "b67749", "f2bc56", "hood"),
    "taku": ("30304b", "565478", "303353", "school"),
    "melos": ("563433", "975741", "be4942", "curls"),
    "selinuntius": ("966039", "d79454", "657981", "curls"),
    "sachi": ("28273e", "585273", "687bbb", "tails"),
    "author": ("454054", "756b7c", "494a61", "fedora"),
    "giovanni": ("4c3432", "875645", "906040", "swept"),
    "campanella": ("c18841", "ffdd85", "e4dfba", "waves"),
    "conductor": ("433543", "875047", "384776", "rail"),
    "birdcatcher": ("844936", "c18045", "976644", "cap"),
    "keeper": ("736469", "c9bda6", "914344", "beard"),
    "taichi": ("503331", "985c39", "679554", "flat"),
    "jiro": ("533831", "906046", "789ac9", "bowl"),
    "hatter": ("817172", "d1b796", "6e4742", "top"),
    "newcomer": ("47313f", "674253", "59a5bd", "straw"),
    "baker": ("864833", "c07645", "c85b42", "kerchief"),
    "boy": ("5e3630", "944838", "e2a23f", "baseball"),
    "grandpa": ("b6a9a2", "fff2dc", "786453", "bald"),
    "student": ("312c48", "5e5873", "364064", "bob"),
    "bookworm": ("c0babe", "fff4df", "947658", "bald"),
    "shosei": ("2f2840", "55475f", "344571", "school"),
    "haikara": ("35283d", "735478", "984c89", "bob"),
}


def canvas():
    image = Image.new("RGBA", (48, 48))
    return image, ImageDraw.Draw(image)


def person(name, mood):
    im, d = canvas()
    base, shine, coat, style = PEOPLE[name]
    hair, light, cloth = "#" + base, "#" + shine, "#" + coat
    adult = name in ("melos", "selinuntius", "author", "hatter", "keeper",
                     "conductor", "birdcatcher", "grandpa", "bookworm")
    skin, shade = ("#efb985", "#bc725a") if name in (
        "melos", "selinuntius", "keeper", "birdcatcher") else ("#ffdfbb", "#e39d82")
    oval, poly, box = d.ellipse, d.polygon, d.rectangle
    if style == "tails":
        for x in (2, 36):
            oval((x, 23, x+9, 38), hair, INK)
            box((x+2, 25, x+8, 27), "#cc5060")
    if style == "bob":
        box((6, 22, 41, 39), hair, INK)
    if style == "hood":
        oval((3, 5, 44, 43), WHITE, INK)
    oval((5 if adult else 8, 35, 42 if adult else 39, 57), cloth, INK)
    if name in ("melos", "selinuntius"):
        poly([(9,42),(15,37),(35,44),(38,47),(28,47)], WHITE, INK)
        oval((12,39,17,44), GOLD, INK)
    elif name in ("taku", "conductor", "shosei"):
        box((16,37,31,41), cloth, INK)
        box((23,42,25,44), GOLD)
        d.line((24,45,24,47), INK)
    elif name in ("student", "sachi", "haikara"):
        poly([(11,39),(17,36),(24,42),(30,36),(36,39),(24,46)], WHITE, INK)
        poly([(17,40),(24,42),(31,40),(30,46),(24,44),(18,46)], "#ce485b", INK)
    else:
        scarf = {"giovanni":"#398789","keeper":"#e85e42","campanella":"#759ec6",
                 "jiro":WHITE, "taichi":"#bed469","newcomer":"#82d8da"}.get(name, WHITE)
        poly([(12,38),(24,36),(36,38),(30,44),(18,43)], scarf, INK)
        d.line((18,44,29,42), INK)
    oval((6,7,41,36), hair, INK)
    for x in (6,35):
        oval((x,25,x+6,31), shade, INK)
    edge = 10 if adult else 9
    oval((edge,11,47-edge,39), shade, INK)
    oval((edge+1,13,46-edge,37), skin)
    if style == "bald":
        oval((10,7,37,25), skin)
        for x in (8,33):
            oval((x,13,x+6,24),hair)
            d.arc((x,13,x+6,22),180,280,light)
        d.line((20,16,27,16),shade)
        d.line((22,13,25,13),shade)
    else:
        d.pieslice((7,8,40,27),180,360,hair)
        fringe = [(7,17),(10,26),(15,18),(14,22),(22,17),(20,22),(29,16),(37,24),(40,17)]
        if style in ("tails","bob","bowl"):
            fringe = [(7,17),(9,30),(13,21),(18,21),(20,17),(20,21),(29,21),(29,18),(31,21),(35,21),(38,30),(40,17)]
        if style in ("waves","swept","beard"):
            fringe = [(7,16),(10,25),(19,18),(14,22),(24,19),(29,14),(37,23),(40,17)]
        poly(fringe,hair)
        d.line(fringe,INK)
        d.arc((9,10,38,27),202,272,light,2)
        d.line((30,12,34,14),light,2)
        if style in ("curls","waves","beard"):
            for x,y in [(5,14),(8,9),(14,6),(21,7),(27,6),(32,10),(35,14)]:
                oval((x,y,x+7,y+7),hair)
                d.arc((x,y,x+7,y+7),185,275,light)
    if style in ("school","rail","flat","cap","baseball","fedora","straw","top","kerchief"):
        hat = {"rail":"#374873","school":"#292a43","flat":"#906440","cap":"#945939",
               "baseball":"#d44748","fedora":"#585165","straw":"#e6ab4d",
               "top":"#48364a","kerchief":WHITE}[style]
        if style in ("fedora","top","straw"):
            poly([(10,16),(13,2 if style=="top" else 6),(33,4),(37,16)],hat,INK)
            box((11,11,36,14), "#9d4147" if style=="top" else INK)
            box((3,15,44,17),hat,INK)
        else:
            oval((5,5,42,22),hat,INK)
            d.arc((7,7,40,23),210,268, WHITE if style=="kerchief" else light,2)
            box((6,15,41,19),hat,INK)
            if style not in ("kerchief","flat"):
                box((8,18,39,20),INK)
            if style in ("rail","school"):
                oval((21,11,26,16), GOLD, INK)
                if style=="rail":
                    d.line((9,16,38,16),GOLD)
            if style in ("flat","baseball","cap"):
                box((2,17,34,20),hat,INK)
        if style=="kerchief":
            poly([(39,12),(46,8),(44,16),(47,21),(40,18)],WHITE,INK)
    if name=="haikara":
        poly([(29,8),(30,1),(37,7),(46,4),(44,16),(36,11),(29,15)],"#d94763",INK)
        oval((34,7,39,12), GOLD, INK)
    if style=="beard":
        poly([(10,28),(16,33),(24,31),(32,33),(37,28),(35,36),(24,42),(13,36)],hair,INK)
    for x,s in [(17,-1),(30,1)]:
        tilt = -2 if mood=="quiet" else (2 if name=="melos" else 0)
        d.line((x-3,23-s*tilt,x+2,23),INK,2 if adult else 1)
        if mood=="smile":
            d.arc((x-2,26,x+2,31),180,360,INK,2)
        else:
            oval((x-2,26,x+1,29 if adult else 30),INK)
            d.point((x-1,27),WHITE)
            if name=="child" and mood=="quiet":
                box((x-1,30,x,34),"#65bff8")
        if not adult:
            d.line((x-2+2*s,31,x+1+2*s,31),"#e88e81",2)
        if name in ("author","bookworm","shosei","hatter"):
            d.ellipse((x-5,24,x+5,32),outline=INK)
            d.line((22,27,25,27),INK)
            d.point((x-3,26),"white")
    if name in ("birdcatcher","grandpa","hatter","keeper","conductor"):
        for x in (17,23):
            oval((x,31,x+7,34),hair)
    if mood=="smile":
        oval((21,33,26,37),"#bf5862",INK)
    elif mood=="quiet" or name in ("melos","selinuntius","shosei","author"):
        d.line((22,35,25,35),INK)
    else:
        d.line([(21,34),(22,35),(25,35),(26,34)],INK)
    if name in ("bookworm","child","boy"):
        poly([(10,42),(20,42),(24,44),(28,42),(37,42),(37,47),(10,47)],WHITE,INK)
        d.line([(10,45),(19,45),(24,47),(29,45),(37,45)],"#3b6594",3)
    return im


def creature(name, mood):
    im, d = canvas()
    if name == "unknown":
        d.ellipse((8,7,39,38), "#25213e", "#9b97c5")
        d.ellipse((5,35,42,61), "#25213e")
        d.line([(19,20),(19,18),(21,16),(26,16),(28,18),(28,21),(24,25),(24,27)],WHITE,2)
        d.rectangle((23,30,25,32),WHITE)
        return im
    if name == "wisp":
        d.polygon([(7,30),(17,16),(19,4),(26,13),(27,7),(38,23),(40,34)],"#62b7fa")
        d.ellipse((7,15,40,46),"#62b7fa")
        d.ellipse((11,20,36,43),"#a1ecff")
        d.ellipse((15,25,32,42),"#e8ffff")
        for x in (19,27):
            d.ellipse((x,30,x+1,33),INK)
        for x,y in ((5,16),(39,9),(42,38)):
            d.line((x-2,y,x+2,y),WHITE)
            d.line((x,y-2,x,y+2),WHITE)
        return im
    if name=="wildcat":
        d.rectangle((3,6,44,47),"#211932",INK)
        for x in (4,37):
            d.rectangle((x,6,x+6,47),"#85513c",INK)
            d.line((x+2,7,x+2,47),"#cc925e")
            d.rectangle((x+2,14,x+4,16),GOLD)
        for x,s in ((17,1),(30,-1)):
            d.ellipse((x-4,23,x+4,29),GOLD)
            d.line((x-4,22-2*s,x+4,22+2*s),"#211932",4)
            d.line((x,24,x,28),INK,2)
        d.arc((20,30,27,34),0,180,WHITE)
        return im
    fox = name.startswith("fox")
    child = name=="foxChild"
    mother = name=="foxMother"
    fur = "#c1c7dd" if mother else ("#e2e6fa" if child else WHITE)
    patch = "#e09b52" if name=="tama" else "#9d5839"
    for x,s in ((6,1),(41,-1)):
        tip = 1 if fox else 7
        d.polygon([(x,25),(x,tip),(x+s*15,16)],fur,INK)
        d.polygon([(x+s*3,19),(x+s*3,tip+6),(x+s*10,16)],"#df938c")
    d.ellipse((11,35,36,55),fur,INK)
    d.ellipse((4,13,43,42),fur,INK)
    if fox:
        d.polygon([(4,25),(17,30),(24,35),(30,30),(43,25),(39,36),(24,44),(9,36)],"#fff8ed")
    else:
        d.pieslice((7,13,29,31),180,320,patch)
        if name=="mikeko":
            d.pieslice((23,14,41,33),210,360,"#51414b")
        d.rectangle((13,40,34,43),"#c64146",INK)
        d.ellipse((20,40,27,47),GOLD,INK)
        d.line((22,44,25,44),INK)
    for x,s in ((15,-1),(32,1)):
        if mood=="smile" or mother:
            d.arc((x-3,26,x+3,31),180,360,INK,2)
        else:
            d.ellipse((x-2,25,x+2,31),INK)
            d.point((x,26),WHITE)
        d.line((x+s*2,32,x+s*5,32),"#efa29b",2)
        if not fox:
            for dy in (-2,2):
                d.line((x+s*3,34,x+s*14,34+dy),INK)
    d.polygon([(21,31),(26,31),(24,34)],INK)
    for x in (19,24):
        d.arc((x,32,x+5,36),0,180,INK)
    if child:
        im = im.resize((38,38),Image.Resampling.NEAREST)
        small,_ = canvas()
        small.paste(im,(5,10))
        return small
    return im


CREATURES = ("tama","mikeko","foxMother","foxChild","wildcat","unknown","wisp")
EXPRESSIONS = {
    "quiet": ("child", "melos", "taku", "sachi", "jiro"),
    "smile": ("child", "taku", "tama", "mikeko", "sachi", "taichi", "jiro", "newcomer"),
}


def sprites():
    result = {}
    for mood, names in {"normal": (*PEOPLE, *CREATURES), **EXPRESSIONS}.items():
        for name in names:
            draw = person if name in PEOPLE else creature
            result[f"face_{name}_{mood}"] = draw(name, mood)
    return result
