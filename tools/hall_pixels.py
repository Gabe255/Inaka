"""Hall B. Original two-pixel masonry, woodwork and patinated copper on a blank canvas."""
from PIL import Image, ImageDraw
from quad_pixels import save, stamp

wall = Image.new("RGBA", (280,142))
glow = Image.new("RGBA", wall.size)
d = ImageDraw.Draw(wall)
g = ImageDraw.Draw(glow)
ink, dark, oak, terra = "#332338", "#603642", "#945044", "#bc6950"
buff, cream, gold = "#d39b73", "#ffe0a8", "#e3a35e"
slate, teal, jade, mint = "#263342", "#34505a", "#488080", "#7caaa0"


def box(x,y,w,h,c,edge=None):
    d.rectangle((x,y,x+w-1,y+h-1), c, edge)


def arch(x,y,w,h,r,c,edge=None):
    d.rounded_rectangle((x,y,x+w-1,y+h-1), min(r,w//2-2), c, edge,
                        corners=(True, True, False, False))


def ledge(x,y,w):
    box(x,y,w,5,dark,ink)
    box(x+1,y+1,w-2,1,cream)
    box(x+2,y+2,w-4,1,buff)


def studio(x,side,lit):
    arch(x-3,53,39,68,18,buff,ink)
    arch(x-2,54,37,65,18,cream)
    arch(x,56,33,63,16,oak,ink)
    arch(x+2,58,29,60,14,slate,ink)
    arch(x+3,60,27,36,13,"#77999c")
    box(x+3,86,27,24,teal)
    box(x+3,110,27,7,slate)
    # Reflected strip of sky, then the hem of a gathered curtain.
    for a,b in [(6,79),(17,88),(9,85)]:
        d.line((x+a,b,x+a+6,b-6),"#b0c7b4",2)
    for j in range(40):
        w = 3+abs(j-24)//4
        u = x+3 if side else x+30-w
        box(u,77+j,w,1,"#cd855e")
        box(u+w-2 if side else u,77+j,2,1,cream)
        if j in (24,25):
            box(u-1,77+j,w+2,1,oak)
    for a in (11,21):
        box(x+a,61,2,57,ink)
        box(x+a,62,1,54,dark)
    for y in (74,94):
        box(x+1,y,31,3,ink)
        box(x+2,y,29,1,oak)
    box(x+13,52,7,7,buff,ink)
    box(x+14,53,5,2,cream)
    ledge(x-4,118,41)
    if lit:
        for a in (3,13,23):
            for b in (77,97):
                g.rectangle((x+a,b,x+a+6,b+16),"#9e4b21" if b==77 else "#74351c")


def vine(x,y,n,flip):
    for i in range(n):
        a = x + [0,2,1,-1,-3,-1][i%6]
        stamp(d,a,y+4*i,"..00/01110..0/02321012/.2321123/..11122/...012/....0",
              ["#303b36","#40583f","#758a42","#b4bc58"],flip != (i%2==0))


def flowerbox(x,y):
    box(x,y,35,9,oak,ink)
    box(x+1,y+2,33,2,terra)
    box(x-1,y,37,3,buff,ink)
    for a,b in [(0,4),(6,6),(14,4),(20,7),(26,5)]:
        stamp(d,x+a,y-b,"..23..1/1.33212/21.22121/1211122/.01111/..00",
              ["#334338","#436642","#95ad54","#d0d56c"])
    for a,b in [(4,4),(12,6),(18,3),(25,6),(30,3)]:
        stamp(d,x+a,y-b,".21/2321/.110",["#b14950","#ed7872","#ffe4b5","#ffb655"])


def wings():
    box(7,35,266,103,oak,ink)
    for j,y in enumerate(range(39,134,5)):
        for i,x in enumerate(range(8+(j%2)*6,264,12)):
            box(x,y,11,4,["#af5b49",terra,"#c57555",terra,terra][(i+2*j)%5])
    box(8,40,264,9,dark)
    ledge(5,132,270)
    for x in (11,56,217,262):
        box(x,43,7,90,dark,ink)
        box(x+1,44,3,86,terra)
        box(x+1,54,1,74,buff)
        ledge(x-1,126,9)
    for x,side,lit in [(21,True,False),(66,False,True),(181,False,False),(226,True,True)]:
        studio(x,side,lit)
    flowerbox(19,117)
    flowerbox(65,117)
    # Folded copper seams, deep overhang and square rafter ends.
    d.polygon([(0,41),(15,11),(264,11),(279,41)],teal,ink)
    for y in (15,22,30,38):
        margin = (42-y)//2+2
        box(margin,y,280-margin*2,2,slate)
        box(margin,y,280-margin*2,1,jade)
    for i in range(17):
        x = 20+i*15
        u = x+(i-8)*2
        d.line((x,12,u,40),slate,2)
        d.line((x+1,12,u+1,40),jade)
    for x,y,w in [(14,10,252),(0,39,280)]:
        box(x,y,w,5,teal,ink)
        box(x+1,y+1,w-2,1,mint)
    for x in range(8,273,10):
        box(x,44,5,4,oak,ink)
        box(x+1,44,3,1,buff)
    for x in [8,265]:
        box(x,43,5,89,teal,ink)
        box(x+1,44,1,86,jade)
        for y in (48,87,126):
            box(x-1,y,7,3,jade,ink)
    for x,n in [(7,15),(13,11),(18,7),(24,9),(30,4),(36,2),(58,6),(65,3),
                (230,3),(237,5),(244,2),(250,4),(257,8),(263,16),(270,12)]:
        vine(x,41,n,x>140)


def entry():
    # Projecting gable, pale stone coping and recessed oak double doors.
    box(100,44,80,94,dark,ink)
    d.polygon([(99,39),(140,4),(181,39),(181,60),(99,60)],terra,ink)
    for x in range(103,181,6):
        y = 10+abs(140-x)*4//5
        box(x,y,2,57-y,oak)
    for y,c,width in [(9,ink,7),(6,buff,5),(4,cream,3),(2,slate,4),(1,jade,2)]:
        d.line([(92,y+38),(140,y+1),(188,y+38)],c,width)
    for r,c in [(16,ink),(15,oak),(14,gold),(13,ink),(11,cream)]:
        d.ellipse((140-r,33-r,140+r,33+r),c)
    for dx,dy in [(0,9),(9,0),(0,-9),(-9,0),(6,6),(6,-6),(-6,6),(-6,-6)]:
        box(140+dx,33+dy,1,1,dark)
    for x in (101,169):
        box(x,57,11,77,buff,ink)
        box(x+2,59,3,71,cream)
        box(x+8,60,2,72,oak)
        ledge(x-2,62,15)
        ledge(x-2,128,15)
    arch(112,59,56,76,26,ink)
    arch(114,61,52,73,25,oak)
    arch(116,63,48,70,23,slate,ink)
    for x in (118,140):
        box(x,81,22,53,oak,ink)
        box(x+2,83,18,33,teal,ink)
        for a in (3,11):
            box(x+a,84,7,14,"#72908c")
            box(x+a,99,7,15,teal)
            g.rectangle((x+a,84,x+a+6,97),"#904524")
            g.rectangle((x+a,99,x+a+6,113),"#5f301c")
        box(x+3,117,16,14,dark,ink)
        box(x+4,118,14,1,terra)
        box(x+17 if x==118 else x+2,104,3,9,gold,ink)
    for x in (128,139,150):
        box(x,67,2,14,dark)
    for j in range(10):
        box(101-j,50+j,78+2*j,1,jade if j%4==0 else teal)
    for x in range(107,181,11):
        d.line((x,50,x+(x-140)//6,59),slate)
    box(90,60,100,5,slate,ink)
    box(91,60,98,1,mint)
    box(131,57,18,19,ink)
    box(132,58,16,17,teal,gold)
    stamp(d,136,61,"111111./11...11/11...11/11..11./111111./11...11/11...11/11...11/111111.",[ink,cream])
    for x in (105,169):
        box(x,82,6,12,oak,ink)
        box(x+1,83,4,6,cream)
        g.rectangle((x+1,83,x+4,88),"#ff9933")
    for j in range(2):
        ledge(107-j*5,133+j*4,66+j*10)


if __name__ == "__main__":
    wings()
    entry()
    save(wall,"hall_facade")
    save(glow,"hall_facade_lit")
