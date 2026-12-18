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


def ivy(x,y,w,length):
    pal=["304e47","426653","6f914c","94ad58","c1cb69"]
    for u in range(x,x+w,3):
        n=rng.choice([2,3,4,5,length])
        for i in range(n):
            a=u+rng.randrange(-2,3)
            b=y+i*2
            box(a,b,3,3,pal[0])
            box(a-1,b-1,3,2,rng.choice(pal[1:3] if i>3 else pal[2:4]))
            box(a-1,b-1,1,1,rng.choice(pal[3:]))
            if rng.randrange(11)==0: box(a+1,b,2,2,"f69d90")


def trim(w,y,h):
    # Limestone, a course of glazed bricks and an overhang shadow.
    for v in range(y,h-8,4):
        for u in range(9+v%8,w-13,10):
            if rng.random()<0.45:
                box(u,v,8,3,rng.choice(["e9c39b","f4d7ad","ebc79f"]))
                box(u,v,6,1,"f6dab5")
    for j,c in enumerate(["795254","a36e5e","c68d6d","d4a181"]):
        box(10,y+j*3,w-20,3,c)
    for v in range(h-24,h-8,5):
        for u in range(9+v%8,w-15,9):
            box(u,v,8,4,rng.choice(["bb8068","cd9775","ddaa7e"]))
            box(u,v,7,1,"f1bd93")


def lantern(x,y):
    box(x-3,y,7,2,ink)
    box(x-2,y+2,5,9,"ffba63",shade)
    box(x-1,y+3,2,6,sun)
    box(x-3,y+10,7,2,ink)
    glow.ellipse((x-4,y-1,x+4,y+13),(255,158,54,123))
    glow.rectangle((x-1,y+2,x+1,y+9),"#ffdd91")


def entrance(x,h,i):
    # Deep painted frame, raised panels and brass letter slot.
    box(x-16,h-67,32,4,"553d41")
    box(x-11,h-36,21,2,"ffc989")
    box(x-11,h-35,21,1,shade)
    for a in [x-11,x]:
        box(a,h-30,10,24,["70413c","29494c","58343e"][i],ink)
        box(a+1,h-29,1,22,["c58358","639389","b57163"][i])
        box(a+2,h-28,6,20,["995642","3e6461","81474b"][i])
    box(x-6,h-28,12,4,"ce8652",ink)
    box(x-5,h-27,10,1,sun)
    # Threshold and vestibule shadow
    box(x-18,h-6,36,2,shade)
    box(x-17,h-3,34,2,"c59f80")
    for u in range(x-13,x+15,5):
        box(u,h-3,1,2,shade)
    box(x-17,h-1,34,1,ink)
    box(x-19,h-72,38,5,teal,ink)
    box(x-18,h-71,36,1,"90b2a0")


def apartment():
    start(240,180)
    wall(240,30,180)
    roof(240,2,6)
    trim(240,101,180)
    for i,x in enumerate([31,101,171]):
        window(x-8,47,46,43,False)
        door(x,180,[wood,teal,"79464a"][i])
        entrance(x,180,i)
        window(x+22,120,21,25,False)
        box(x+21,153,24,17,"cbc1ae",shade)
        box(x+23,155,13,13,"8b8482",shade)
        for j in range(156,168,2):
            box(x+24,j,11,1,"ded2bc")
        box(x+39,157,3,1,shade)
        # Caged compressor fan and thin return pipe.
        d.ellipse((x+23,155,x+35,167),"#635962","#958776")
        for k in range(156,168,2): box(x+24,k,11,1,"b9aea0")
        for k in range(26,36,3): box(x+k,156,1,11,"998e87")
        box(x+28,160,3,3,"eee1bf",shade)
        line([x+44,161,x+46,161,x+46,134],shade)
        box(x+21,153,24,1,sun)
        lantern(x-20,113)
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
    for a,b in [(12,16),(65,19),(144,13),(199,20)]:
        box(a,90,b,7,wood,ink)
        box(a,91,b,1,"efaf7c")
        ivy(a+1,88,b-1,10)
    for a in [34,125,176]:
        box(a,77,12,14,"bb7366" if a!=125 else "89a7ac",shade)
        box(a+1,88,10,1,sun)
        box(a+2,78,2,9,"e19378" if a!=125 else "b2c6c4")
    ivy(9,99,13,20)
    ivy(210,99,11,14)
    pot(78,178)
    # Milk delivery crate and two bottles on the step
    for a in [52,57]:
        box(a,165,3,8,sun,shade)
        box(a-1,168,5,7,cream,ink)
        box(a,165,3,1,"ce5753")
    box(49,171,14,7,teal,ink)
    box(50,172,12,1,"9bb9a7")
    box(54,174,4,1,ink)
    pot(211,176)
    save("heights_flats")


def shop(cafe):
    w = 168 if cafe else 200
    start(w,144)
    wall(w,28,144)
    roof(w,2,5)
    for x in range(11,w-12,5):
        box(x,36,4,102,wood)
        box(x,37,1,101,oak)
    box(9,35,w-18,20,teal if cafe else "973f40",ink)
    box(11,37,w-22,1,cream)
    label(w//2,45,"K O M O R E B I" if cafe else "D A N - B I N I",13)
    door(w-34,144,wood if cafe else teal)
    entrance(w-34,144,0 if cafe else 1)
    glass(15,73,w-73,49)
    if cafe:
        for j,c in enumerate(["443344","573b46","744639","a3583f","c4794c"]):
            box(16,77+j*9,w-75,9,c)
        for j in range(18,w-63,6):
            box(j,88,5,6,rng.choice([teal,"ac7557","795040"]),ink)
            box(j+1,89,3,2,cream)
        box(15,94,w-73,3,wood,shade)
        for j in [22,58,99]: pot(j,115)
        for j in [29,65,92]:
            glow.ellipse((j-12,80,j+12,107),(255,159,45,103))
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
        c = ("537d6a" if cafe else "ce5742") if x%20==4 else "fae1b2"
        poly([x+4,55,x+13,55,x+9,69,x,69],c)
        box(x,69,10,5,c,shade)
        box(x+1,73,8,2,c)
    for x in [14,w-62]:
        pot(x,142)
    for a in [16,w-25]:
        lantern(a,34)
    for x in [5,w-12]:
        ivy(x,73,7,16)
    if cafe:
        for a in [24,60,92]:
            box(a-10,124,21,8,wood,ink)
            box(a-9,125,19,1,"fcb579")
            ivy(a-7,122,16,6)
        # Cup motif on the hanging blade sign
        line([7,42,0,42,0,62],ink,2)
        d.ellipse((0,54,23,77),"#864540","#352936")
        d.ellipse((2,56,21,75),"#38605f","#ffbe79")
        d.ellipse((12,64,18,69),None,"#fce3b9")
        box(6,64,9,6,sun)
        box(5,71,12,1,cream)
        for x in (8,12): line([x,62,x+1,61,x,59],cream)
    save("heights_tea" if cafe else "heights_mart")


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
    entrance(75,148,0)
    lantern(51,86)
    ivy(8,53,16,17)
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
