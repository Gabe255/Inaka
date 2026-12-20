"""Draw Hall B's courtyard on a half-size pixel grid. Run with Pillow from repo root."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path("assets/world3q")
ink, moss, turf, light = "#422f41", "#567249", "#8eaa55", "#bcc969"
sand, sun, clay = "#e6b67c", "#f4cb91", "#c08861"


def save(canvas, name):
    canvas.resize((canvas.width*2, canvas.height*2), Image.Resampling.NEAREST).save(ROOT / (name+".png"))


def stamp(d, x, y, rows, palette, flip=False):
    for j, row in enumerate(rows.split("/")):
        for i, ch in enumerate(row):
            if ch != ".":
                d.point((x-i if flip else x+i, y+j), palette[int(ch)])


def stone(d, x, y, w, h, variant):
    # Broken corners, pale lip and a recessed seam on the bottom edge.
    outline = [(0,3),(4,0),(w-5,0),(w,3),(w-1,h-3),(w-5,h),(5,h),(0,h-2)]
    if variant:
        outline[2:4] = [(w-9,0),(w-8,2),(w-3,2),(w,5)]
    for dy, color in [(2,"#97665a"),(0,"#765455")]:
        d.polygon([(x+a,y+b+dy) for a,b in outline],color)
    d.polygon([(x+a+(1 if a<5 else -1),y+b+(1 if b<4 else -1)) for a,b in outline],
              "#c6afa0" if variant else "#d2b9a2")
    d.line((x+4,y+1,x+w-10,y+1),"#ffe2bb")
    d.line((x+2,y+3,x+5,y+2),"#f3d5b4")
    d.line((x+w-9,y+h-2,x+w-5,y+h-3),"#aa8b81")


def ground():
    page = Image.new("RGB",(512,352),turf)
    d = ImageDraw.Draw(page)
    # The shortcut bends round the east bench. Keep the approach to the hall wide.
    trail = [(0,202),(55,192),(69,180),(112,175),(149,180),(177,169),
             (191,151),(313,145),(325,167),(352,179),(401,171),(422,174),
             (451,188),(512,182),(512,211),(462,211),(442,222),(411,221),
             (399,232),(361,217),(331,220),(303,239),(284,262),(278,288),
             (290,327),(303,352),(211,352),(224,308),(216,272),(205,254),
             (211,238),(189,223),(166,227),(132,234),(112,227),(94,211),
             (63,210),(24,221),(0,218)]
    for width, color in [(17,"#aebb5b"),(9,"#c2b865"),(4,"#ce9864")]:
        d.line(trail+[trail[0]],color,width,joint="curve")
    d.polygon(trail,sand)
    for x,y in [(15,205),(151,200),(211,186),(303,210),(400,188),(218,252),(242,316)]:
        d.polygon([(x,y),(x+15,y-3),(x+36,y-2),(x+31,y),(x+44,y+2),
                   (x+19,y+3),(x+11,y+1),(x+2,y+2)],"#edc187")
    for x,y in [(95,186),(182,213),(237,176),(354,198),(383,218),(279,231),
                (230,285),(260,327),(125,214),(328,188),(281,201),(170,188)]:
        stamp(d,x,y,"....11.....22/....00...11/.........00.....1/22..............0",[clay,sun,"#d79f70"])
    # Stone landing with staggered joints and two shallow steps.
    for row in range(3):
        for i in range(6):
            x,y = 173+28*i,133+row*13
            d.rectangle((x,y,x+27,y+12),"#957464")
            d.rectangle((x+1,y+1,x+27,y+11),["#d3b292","#c7a88d","#d9b99a"][(row+i*2)%3])
            d.line((x+2,y+1,x+24,y+1),"#f3d4aa")
    for i in range(2):
        d.rectangle((215-i*4,142+i*5,297+i*4,146+i*5),"#956352",ink)
        d.line((216-i*4,143+i*5,296+i*4,143+i*5),"#ffddab",2)
    for i, (x,y,w,h) in enumerate([(243,178,29,12),(231,198,26,11),(254,215,28,13),
        (236,237,33,14),(249,261,24,11),(232,282,31,14),(246,307,26,12),
        (242,330,34,14),(222,350,30,12),(380,229,20,10),(134,235,19,9)]):
        stone(d,x,y,w,h,i%2)
    for x,y,w,h in [(45,152,54,16),(91,112,45,13),(455,151,54,18),(430,109,47,16),
                    (57,337,70,20),(451,335,62,22),(125,252,36,7),(395,252,35,7),
                    (125,169,40,5),(396,168,35,5),(180,164,12,3),(332,164,11,3)]:
        d.ellipse((x-w,y-h,x+w,y+h),moss if h>8 else "#8b794e")
    for x,y in [(31,182),(78,175),(146,171),(159,175),(182,161),(88,213),(103,228),
                (145,237),(186,230),(208,257),(213,273),(215,315),(299,250),
                (284,289),(291,314),(325,225),(364,221),(422,226),(447,177),
                (458,216),(72,280),(351,279),(385,316),(88,320),(494,272)]:
        stamp(d,x,y,"..3...2/..23.22..3/3.12.1..23...2/231211.22..32/011111111111...3/...00011...00",
              [moss,"#759446",light,"#dee081"],x%2)
    save(page,"quad_path")


def azalea():
    page = Image.new("RGBA",(62,34))
    d = ImageDraw.Draw(page)
    greens = ["#334039","#396048","#5c8549","#90ac4b","#c1ca60"]
    for x,y,r in [(11,22,10),(48,20,11),(32,14,13),(20,18,12),(39,21,11),(27,23,10)]:
        d.ellipse((x-r,y-r+1,x+r,y+r),greens[0])
        d.ellipse((x-r+1,y-r+2,x+r-1,y+r-2),greens[1])
        d.ellipse((x-r+1,y-r+2,x+r-2,y+r-6),greens[2])
        for a,b in [(-7,0),(1,-4),(4,4),(-5,6)]:
            stamp(d,x+a-3,y+b-4,"...33..4/...443.43/44.33333/333.232..33/.32222..32/..2112222/...11211",greens)
    for x,y in [(7,18),(16,10),(24,15),(33,6),(43,15),(51,21),(28,25),(37,18),(14,23)]:
        stamp(d,x,y,".22.1/21221/.13122/21110/.10.0",["#a14651","#ee787a","#ffd6b3","#ffdd60"])
    save(page,"quad_azalea")


def bicycle():
    page = Image.new("RGBA",(68,43))
    d = ImageDraw.Draw(page)
    for x in (15,52):
        d.ellipse((x-12,17,x+12,41),None,ink,2)
        d.ellipse((x-10,19,x+10,39),None,"#d5cdb2")
        for dx,dy in [(7,7),(0,9),(9,0),(-7,7)]:
            d.line((x-dx,29-dy,x+dx,29+dy),"#ac9786")
        d.arc((x-13,16,x+13,42),196,338,ink,2)
    for points in [[(15,29),(26,14),(31,30),(15,29)],[(27,17),(47,15),(31,30)],[(52,29),(45,6),(40,6)]]:
        d.line(points,ink,3)
        d.line(points,"#54ac99")
    d.ellipse((27,26,35,34),ink)
    d.ellipse((29,28,33,32),"#e6c296")
    d.line((31,30,35,35,40,35),ink,2)
    d.rounded_rectangle((19,11,30,14),2,"#9e5041",ink)
    d.line((9,15,21,15),ink,2)
    d.line((9,16,15,29),ink)
    d.line((40,5,44,5),ink,2)
    # The three twigs in Hana's sketch.
    for x,y in [(50,1),(57,2),(64,0)]:
        d.line((55,10,x,y),"#704239")
    stamp(d,48,7,"000000000000000/033333333333330/.0212121212120./.0121212121210./..02121212120../..01212121210../...000000000...",[ink,"#b56f42","#f9bf66","#ffe0a2"])
    save(page,"quad_bike")


if __name__ == "__main__":
    ground()
    azalea()
    bicycle()
