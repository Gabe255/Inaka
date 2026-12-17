"""Draw original Sakura Heights sprites on a two-world-pixel grid. Run from repo root."""
from PIL import Image, ImageDraw, ImageFont
from random import Random
from pathlib import Path

out = Path("assets/world3q")
rng = Random(102)
ink, shade, cream, sun = "38343e", "69515a", "eed6ac", "fff1cb"
wood, oak, teal = "905443", "c58056", "426361"


def start(w, h):
    global art, mask, d, glow
    art = Image.new("RGBA", (w, h))
    mask = Image.new("RGBA", art.size)
    d, glow = ImageDraw.Draw(art), ImageDraw.Draw(mask)
    d.fontmode = "1"


def save(name, lit=True):
    for suffix, im in [("", art), ("_lit", mask)][:1 + lit]:
        im.resize((2*im.width, 2*im.height), Image.Resampling.NEAREST).save(out / (name+suffix+".png"))


def box(x, y, w, h, c, edge=None):
    d.rectangle((x,y,x+w-1,y+h-1), "#"+c, "#"+edge if edge else None)


def line(coords, color, width=1):
    d.line(coords, "#"+color, width)


def poly(coords, color, edge=None):
    d.polygon(coords, "#"+color, "#"+edge if edge else None)


def label(x, y, text, size=10):
    d.text((x,y), text, "#"+sun, font=ImageFont.load_default(size), anchor="mm")


def leaves(x, y, radius, colors):
    for j, col in enumerate(colors):
        r = radius-j
        for _ in range(12):
            a = rng.randint(-r,r)
            b = rng.randint(-r, r)//2-j
            w = rng.randint(2, 2+r//2)
            d.ellipse((x+a-w,y+b-w,x+a+w,y+b+w//2), "#"+col)


def pot(x,y):
    box(x-5,y-8,10,9,wood,ink)
    box(x-4,y-7,5,6,oak)
    box(x-6,y-9,12,3,"e39d73",shade)
    leaves(x,y-12,5,["304748","4e7253","81a259","b8bf68"])
    for a,b in [(-4,-15),(1,-13),(4,-17)]:
        box(x+a,y+b,2,2,"ffada1")


def glass(x,y,w,h,lit=True):
    box(x-2,y-2,w+4,h+5,wood,ink)
    box(x,y,w,h,"45606a",ink)
    box(x+1,y+1,w-2,h//3,"324554")
    for a in range(3,w-8,17):
        line((x+a,y+10,x+a+6,y+4),"708a8a",2)
    box(x-3,y+h+1,w+6,1,cream)
    if lit:
        glow.rectangle((x+1,y+1,x+w-2,y+h-2),(255,164,72,132))


def window(x,y,w,h,on):
    glass(x,y,w,h,on)
    for side in [-1,1]:
        a = x+1 if side==1 else x+w-2
        for i,c in enumerate(["bd8980","f2c99f","ffe4bb"]):
            b = a+side*i*2
            poly([b,y+1,b+side*(w//3-i*3),y+1,b+side*3,y+h*2//3,b+side*6,y+h-2,b,y+h-2],c)
    box(x+w//2,y,2,h,shade)
    box(x,y+8,w,1,shade)
    box(x-3,y-4,w+6,3,oak,ink)


def roof(w,y,h):
    for j in range(h):
        x = 3*(h-j)
        k = y+j*5
        box(x,k,w-2*x,7,"414457",ink)
        box(x+1,k+1,w-2*x-2,3,"62697c")
        for a in range(x+2,w-x-3,7):
            box(a,k+1,2,4,"494c5e")
            box(a+2,k+1,1,3,"8a91a0")
            box(a+2,k+4,4,1,"757789")
    box(0,y+5*h,w,5,wood,ink)
    box(1,y+5*h,w-2,1,"ada09a")


def wall(w,y,h):
    box(4,y,w-8,h-y,"dfb78e",ink)
    box(6,y,w-14,h-y-8,"f0d1a4")
    box(5,y,w-10,12,"b98e79")
    box(5,h-7,w-10,6,"98827b",shade)
    for x in [6,w-10]:
        box(x,y,4,h-y-4,wood,ink)
        box(x+1,y,1,h-y-4,oak)


def door(x,h,color):
    box(x-17,h-70,34,68,"614747",ink)
    box(x-15,h-68,30,65,color,ink)
    box(x-13,h-67,1,62,"d2996c")
    glass(x-10,h-63,20,23)
    for i in [-5,0,5]:
        box(x+i,h-63,1,23,shade)
    box(x-10,h-55,20,1,shade)
    box(x-10,h-31,20,23,color,shade)
    box(x+10,h-35,3,10,"ffcf80",ink)
    box(x-20,h-4,40,4,"928581",ink)
    box(x-19,h-4,38,1,cream)


def apartment():
    start(240,180)
    wall(240,30,180)
    roof(240,2,6)
    for i,x in enumerate([31,101,171]):
        window(x-8,47,46,43,i!=1)
        door(x,180,[wood,teal,"79464a"][i])
        window(x+22,120,21,25,i==1)
        box(x+21,153,24,17,"cbc1ae",shade)
        box(x+23,155,13,13,"8b8482",shade)
        for j in range(156,168,2):
            box(x+24,j,11,1,"ded2bc")
        box(x+39,157,3,1,shade)
        box(x-20,111,4,9,"ffda85",ink)
        box(x+20,108,21,8,shade)
        label(x+30,112,str(101+i),8)
        if i==1:
            line((x-14,49,x+12,53,x+42,49),ink)
            for a,c in [(0,"fff4d8"),(18,"81adb4")]:
                poly([x+a-3,54,x+a+4,51,x+a+13,54,x+a+15,60,x+a+10,61,x+a+10,70,x+a,70,x+a,60,x+a-4,59],c,shade)
        else:
            pot(x+30 if i==0 else x-6,94)
        box(x-18,95,64,12,"ad8069")
        for j in range(x-18,x+47,4):
            box(j,77,2,20,teal,ink)
            box(j,78,1,18,"8d9287")
        for j in [76,81,95]:
            box(x-19,j,66,3,"826354",ink)
        box(x-20,97,68,5,oak,ink)
        box(x-19,97,66,1,sun)
    box(222,38,5,136,"857876",ink)
    box(223,39,1,134,cream)
    for y in [48,87,129,164]:
        box(221,y,7,3,shade,ink)
    box(82,30,76,13,teal,ink)
    label(120,36,"SAKURA HEIGHTS",8)
    pot(78,178)
    pot(211,176)
    save("heights_flats")


def shop(cafe, name=None, sign=None, sign_color=None, awning=None):
    w = 168 if cafe else 200
    start(w,144)
    wall(w,28,144)
    roof(w,2,5)
    for x in range(11,w-12,5):
        box(x,36,4,102,wood)
        box(x,37,1,101,oak)
    box(9,35,w-18,20,sign_color or (teal if cafe else "973f40"),ink)
    box(11,37,w-22,1,cream)
    label(w//2,45,sign or ("K O M O R E B I" if cafe else "D A N - B I N I"),13)
    door(w-34,144,wood if cafe else teal)
    glass(15,73,w-73,49)
    if cafe:
        for x in [30,65,92]:
            line((x,73,x,83),ink)
            poly([x-2,82,x+2,82,x+6,88,x-6,88],"ffd68b",wood)
            glow.rectangle((x-5,88,x+5,89),"#ffde80")
        for x in [25,73]:
            for a in [x-5,x+22]:
                box(a,106,4,15,wood,ink)
                box(a,114,9,3,oak,ink)
            box(x,109,23,4,oak,ink)
            box(x+10,113,3,8,wood)
            box(x+5,104,6,5,sun,shade)
            box(x+10,105,3,3,cream)
            box(x+14,107,7,2,"ed9863")
    else:
        for y in [94,106,118]:
            for x in range(19,w-62,6):
                box(x,y-7,5,7,rng.choice([cream,oak,"cc5854","82aba0"]),shade)
                box(x+1,y-5,3,2,sun)
            box(16,y,w-75,2,cream)
    for x in range(14,w-57,26):
        box(x,73,3,49,oak,ink)
    for x in range(4,w-10,10):
        c = (awning or ("537d6a" if cafe else "ce5742")) if x%20==4 else "fae1b2"
        poly([x+4,55,x+13,55,x+9,69,x,69],c)
        box(x,69,10,5,c,shade)
        box(x+1,73,8,2,c)
    for x in [14,w-62]:
        pot(x,142)
    save(name or ("heights_tea" if cafe else "heights_mart"))


def cherry():
    start(100,118)
    for col,n in [(ink,9),("714d4c",7),("976758",3)]:
        line((49,114,51,93,46,76,48,39),col,n)
        line((48,83,29,68,24,50),col,n-2)
        line((48,77,68,65,75,41),col,n-2)
    for x,y,r in [(20,59,12),(71,60,13),(43,55,18),(82,45,10),(26,35,15),(57,34,18),(47,20,12)]:
        leaves(x,y,r,["754859","a2536b","ce7184","e8929d"])
        for a,b in [(-6,-4),(3,-8),(7,0),(-4,4)]:
            leaves(x+a,y+b,7,["d9788b","ed9aa8","f8b3b3","ffdbbf"])
    save("heights_cherry",False)


apartment()
shop(True)
shop(False)
cherry()


def cottage():
    start(150,148)
    wall(150,45,148)
    roof(150,2,9)
    for x in range(10,140,4):
        box(x,116,4,25,wood,shade)
        box(x,116,1,24,oak)
    for x in [17,100]:
        window(x,73,33,36,x==17)
        box(x-4,64,42,6,teal,ink)
        box(x-4,65,42,1,"96a993")
    door(75,148,wood)
    box(54,70,42,7,teal,ink)
    box(56,71,38,1,cream)
    for x in [21,33,121]:
        pot(x,145)
    save("heights_mori")


def garden():
    start(88,122)
    for x,y in [(20,45),(55,29),(72,47),(39,63),(11,76),(68,79)]:
        leaves(x,y,16,["3c5351","4c705a","68905f","89a966"])
    for y in range(90,120,7):
        box(0,y,88,7,"82797a")
        for x in range(-(y%2)*9,88,18):
            box(x,y,17,6,"b6a695")
            box(x,y,17,1,"d6c7ac")
    box(0,87,88,5,shade,ink)
    box(0,87,88,2,"dfcca8")
    for x in [5,19,74,83]:
        leaves(x,110,9,["354e46","547758","7d9859","acb665"])
    save("heights_garden",False)


cottage()
garden()
# District shopfronts in the same style (bakery on Shopping Lane, record shop in the Neon district).
shop(True, "heights_bakery", "B A K E R Y", "8a5a3c", "c98a4b")
shop(False, "heights_records", "R E C O R D S", "4d4468", "7a6aa8")
