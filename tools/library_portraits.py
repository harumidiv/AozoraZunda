"""48px dialogue portraits and the window seat's flower, drawn on an integer grid."""
from PIL import Image, ImageDraw


def portrait(who, mood):
    image = Image.new("RGBA", (48, 48))
    d = ImageDraw.Draw(image)
    ink, skin, shadow = "#342239", "#ffdfbb", "#e79880"
    z, f = who == "zunda", who == "fumi"
    dark, hair, light, coat = {
        "zunda": ("#437644", "#93ce50", "#e0f978", "#598c42"),
        "fumi": ("#484269", "#82789d", "#c7bddb", "#704562"),
        "haru": ("#613842", "#975545", "#dc8b5a", "#bd5054"),
    }[who]
    def oval(box, color, edge=ink):
        d.ellipse(box, color, edge)
    def poly(points, color, edge=ink):
        d.polygon(points, color, edge)
    if f:
        oval((15, 1, 33, 16), dark)
        d.arc((17, 3, 31, 16), 190, 295, light)
    if z:
        for x, s in [(16, -1), (31, 1)]:
            poly([(x,15),(x+s*10,10),(x+s*12,1),(x+s*7,2),(x+s,6)], hair)
            d.line((x+s*10,3,x+s*3,10), dark, 2)
    oval((5, 8, 42, 39), dark)
    if not z and not f:
        for x in [6, 35]:
            for y in (30, 35, 40):
                oval((x,y,x+6,y+7), hair)
            d.rectangle((x,43,x+6,45), coat)
    oval((8, 35, 39, 57), coat)
    poly([(12,39),(21,35),(26,35),(35,39),(29,47),(23,43),(18,47)], "#fff2dc")
    oval((21,41,26,46), "#f6bc53" if f else dark)
    oval((9, 12, 38, 39), shadow)
    d.ellipse((11,15,36,37),skin)
    d.pieslice((6,8,41,34),180,360,hair)
    bangs = [(6,20),(7,29),(11,26),(14,19),(16,23),(20,20),(23,15),
             (27,20),(32,22),(31,18),(38,27),(41,29),(41,20)]
    if f:
        bangs = [(6,20),(8,29),(12,23),(19,20),(26,14),(30,20),(37,23),(40,29),(41,20)]
    poly(bangs,hair,hair)
    d.line(bangs, dark)
    d.arc((8,10,39,33),207,276,light,2)
    d.line((31,13,35,15),light,2)
    if z:
        poly([(23,10),(21,6),(25,3),(29,4),(25,6),(26,11)],hair,dark)
        for x in (5,36):
            oval((x,24,x+6,35),hair)
            d.line((x+2,26,x+2,30),light)
    if not f:
        for x,y in [(9,17),(11,15),(13,17),(11,19)]:
            d.rectangle((x,y,x+1,y+1),"#fff6da")
        d.rectangle((11,17,12,18),"#ee943f")
    for x,s in [(17,-1),(30,1)]:
        d.line((x-2,22+(s if mood=="quiet" else 0),x+2,22),dark)
        d.rectangle((x-2+s*2,31,x+1+s*2,32),"#f49888")
        if mood == "smile":
            d.arc((x-2,26,x+2,31),180,360,ink,2)
        else:
            oval((x-2,25,x+1,30),dark)
            d.point((x-1,26),"white")
            if mood == "quiet":
                d.line((x-2,25,x+2,25),ink)
                d.line((x-1,30,x,30),"#a8e5e8")
        if f:
            d.ellipse((x-5,23,x+5,32),outline=ink)
            d.point((x-3,25),"white")
    if f:
        d.line((22,26,25,26),ink)
    if mood == "smile":
        oval((21,32,26,36),"#d56567")
    elif mood == "quiet":
        d.line((22,34,25,34),ink)
    else:
        d.line([(21,33),(22,34),(25,34),(26,33)],ink)
    if who == "haru":
        d.rectangle((13,41,34,47),"#39618b",ink)
        d.rectangle((15,42,33,43),"#ffebbf")
        for x in (12,30):
            oval((x,44,x+5,49),skin)
    return image


def sprites():
    result = {f"face_{who}_{mood}": portrait(who, mood)
              for who in ("zunda", "fumi", "haru") for mood in ("normal", "quiet", "smile")}
    vase = Image.new("RGBA", (12, 16))
    d = ImageDraw.Draw(vase)
    d.line((6,10,5,3),"#689466")
    d.line((6,9,9,6),"#95bf64",2)
    d.ellipse((2,12,10,15),"#51374c")
    d.ellipse((3,9,9,14),"#84b6be","#393451")
    d.rectangle((4,9,7,10),"#e3fff2")
    for x,y in [(2,3),(5,0),(7,3),(5,5)]:
        d.ellipse((x,y,x+3,y+3),"#fff1cd")
    d.rectangle((5,3,7,5),"#f7aa4b")
    result["window_flower"] = vase
    plate = Image.new("RGBA", (16, 9))
    d = ImageDraw.Draw(plate)
    d.ellipse((0, 2, 15, 8), "#fff4d3", "#423049")
    d.ellipse((2, 2, 7, 6), "#86ba48", "#395638")
    d.ellipse((7, 0, 13, 6), "#92c74a", "#395638")
    d.line((9, 2, 11, 2), "#e1f587")
    d.point((4, 3), "#e1f587")
    result["mochi_pair"] = plate
    return result
