# Scene sample in the style of INAKA's reference paintings: muted lavender dusk, soft blue-grey ink,
# low-contrast 3-4 value shading, chunky clusters, realistic proportions. Native 192x128, shown at 5x.
from PIL import Image
import random
random.seed(3)
W,H=192,128
im=Image.new('RGB',(W,H)); px=im.load()
INK=(50,54,71); INK2=(67,76,104)
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
def rect(x0,y0,x1,y1,c):
    for y in range(max(0,y0),min(H,y1)):
        for x in range(max(0,x0),min(W,x1)): px[x,y]=c
def poly(pts,c):
    ys=[p[1] for p in pts]
    for y in range(int(min(ys)),int(max(ys))+1):
        xs=[]
        for i in range(len(pts)):
            (x1,y1),(x2,y2)=pts[i],pts[(i+1)%len(pts)]
            if (y1<=y+.5<y2) or (y2<=y+.5<y1): xs.append(x1+(y+.5-y1)*(x2-x1)/(y2-y1))
        xs.sort()
        for a,b in zip(xs[::2],xs[1::2]):
            for x in range(int(round(a)),int(round(b))):
                if 0<=x<W and 0<=y<H: px[x,y]=c
def line(x0,y0,x1,y1,c):
    n=max(abs(x1-x0),abs(y1-y0),1)
    for i in range(n+1):
        x=round(x0+(x1-x0)*i/n); y=round(y0+(y1-y0)*i/n)
        if 0<=x<W and 0<=y<H: px[x,y]=c
# ---- sky: lavender to peach, banded with ordered dither (like the paintings)
top=(132,138,196); mid=(176,160,200); low=(228,184,180)
B=[[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]
for y in range(70):
    t=y/69
    a,b,tt=(top,mid,t*2) if t<.5 else (mid,low,(t-.5)*2)
    band=int(tt*4)/4; nxt=min(1,band+.25)
    for x in range(W):
        f=(tt-band)*4
        px[x,y]=lerp(a,b,nxt if B[y%4][x%4]/16<f else band)
# clouds: soft pink streaks with lit undersides
for cx,cy,w in((40,14,46),(120,22,60),(170,9,30)):
    for i in range(w):
        h=2+int(2*(1-abs(i-w/2)/(w/2)))
        rect(cx-w//2+i,cy-h,cx-w//2+i+1,cy,(196,170,204)); px[cx-w//2+i,cy]=(232,196,196)
# sun
for y in range(52,64):
    for x in range(150,166):
        if (x-158)**2+(y-60)**2<36: px[x,y]=(250,222,190)
# ---- distant town silhouettes (two layers of value)
for x0,w,h in((0,26,22),(24,20,30),(46,30,18),(120,24,26),(146,22,20),(166,26,28)):
    rect(x0,70-h,x0+w,72,(150,140,182))
    poly([(x0-2,70-h),(x0+w//2,70-h-6),(x0+w+2,70-h)],(136,128,170))
    for wy in range(70-h+4,68,6):
        for wx in range(x0+4,x0+w-3,7): rect(wx,wy,wx+3,wy+2,(170,160,196))
for x0,w,h in((0,40,14),(100,46,12),(150,42,16)):
    rect(x0,72-h,x0+w,74,(116,112,150))
    poly([(x0-3,72-h),(x0+w//2,72-h-7),(x0+w+3,72-h)],(98,96,134))
rect(0,68,W,75,(126,120,158))
# ---- ground: asphalt street + sidewalk with curb
rect(0,96,W,H,(98,100,128))
for y in range(96,H):
    for x in range(W):
        if random.random()<.05: px[x,y]=(88,90,118)
rect(0,94,W,97,(150,148,176)); rect(0,96,W,97,INK2)       # curb lip
rect(0,74,W,94,(166,160,186))
for x in range(0,W,16): line(x,74,x-6,94,(150,146,174))  # paving joints
for y in(80,87): rect(0,y,W,y+1,(150,146,174))
rect(30,96,62,98,(176,180,200))                            # drain grate glint
for x in range(31,61,3): px[x,97]=INK2
# ---- concrete block wall (behind, left)
WALL=(158,154,176); WALLL=(176,172,192); WALLD=(132,130,156)
rect(0,50,84,76,WALL)
for y in range(50,76,6):
    rect(0,y,84,y+1,WALLD)
    off=0 if (y//6)%2 else 7
    for x in range(off,84,14): rect(x,y,x+1,y+6,WALLD)
rect(0,48,86,51,WALLL); rect(0,51,86,52,WALLD)            # cap
for i in range(40): 
    x=random.randrange(84); y=random.randrange(52,76); px[x,y]=WALLD if random.random()<.5 else WALLL
rect(0,75,84,76,INK2)
# moss + weeds at the base
for x in range(0,84,2):
    if random.random()<.5: px[x,74]=(116,140,120); px[x,73]=(132,156,132) if random.random()<.4 else px[x,73]
# ---- utility pole + transformer + wires
rect(96,0,102,92,(124,122,146)); rect(96,0,97,92,(146,144,168)); rect(101,0,102,92,(98,98,124))
for y in range(10,90,9): rect(96,y,102,y+1,(110,110,136))
rect(88,8,110,10,INK2); rect(91,18,107,20,INK2)          # crossarms
rect(102,24,110,36,(110,114,140)); rect(102,24,103,36,(132,136,160)); rect(102,36,110,37,INK)  # transformer
for base in(9,13,19):
    for x in range(W):
        d=abs(x-99)/99
        y=int(base+d*d*10+d*2)
        px[x,y]=INK
rect(94,88,104,93,(110,110,136)); rect(94,92,104,93,INK)
# ---- vending machine (red, like the reference) at the wall
VX,VY=48,46
rect(VX,VY,VX+26,VY+44,(186,72,78))
rect(VX,VY,VX+1,VY+44,(214,104,104)); rect(VX+25,VY,VX+26,VY+44,(142,50,62))
rect(VX+3,VY+3,VX+23,VY+22,(206,220,232))                # lit display
for r,row in enumerate(range(VY+5,VY+21,5)):
    for i,x in enumerate(range(VX+5,VX+22,4)):
        col=[(120,150,200),(236,186,100),(220,110,110),(130,180,150),(240,230,220)][(r*2+i)%5]
        rect(x,row,x+2,row+3,col); px[x,row]=lerp(col,(255,255,255),.5)
        rect(x,row+3,x+3,row+4,(150,160,190))
rect(VX+3,VY+24,VX+23,VY+26,(240,236,214))               # price strip
for x in range(VX+5,VX+22,4): px[x,VY+25]=(220,110,110)
rect(VX+16,VY+28,VX+22,VY+36,(150,56,66)); rect(VX+17,VY+29,VX+21,VY+31,(230,226,214))  # coin slot
rect(VX+3,VY+38,VX+15,VY+42,(60,40,56)); rect(VX+3,VY+38,VX+15,VY+39,(120,60,70))       # pickup bay
rect(VX-1,VY-1,VX+27,VY,INK); rect(VX-1,VY+44,VX+27,VY+45,INK)
rect(VX-1,VY,VX,VY+44,INK); rect(VX+26,VY,VX+27,VY+44,INK)
for y in range(VY+3,VY+22): px[VX+2,y]=lerp((206,220,232),(255,255,255),.6)  # glass glint
# light spill on the sidewalk
for y in range(91,96):
    for x in range(VX-4,VX+30):
        if (x+y)%2==0: px[x,y]=lerp(px[x,y],(206,200,220),.4)
# ---- recycling bin
rect(78,80,86,92,(120,140,170)); rect(78,80,86,82,(150,170,196)); rect(80,80,84,81,INK)
rect(77,92,87,93,INK); rect(77,80,78,92,INK); rect(86,80,87,92,INK)
# ---- shadow under things
for x0,x1 in((VX,VX+26),(78,86),(126,138)):
    for x in range(x0,x1): px[x,93]=lerp(px[x,93],(110,108,140),.6)
# ---- person: young woman, slate coat, long pale-blue scarf, tote (adult proportions ~5 heads)
SK=(236,200,180); SKD=(208,164,152)
HAIR=(150,150,170); HAIRL=(186,186,204); HAIRD=(112,112,136)
COAT=(118,136,168); COATL=(146,164,192); COATD=(92,106,140)
SCARF=(176,206,226); SCARFD=(140,170,200)
SKIRT=(70,70,96); LEG=(84,80,104); SHOE=(60,54,70)
X=128
# legs & shoes
rect(X+2,82,X+4,91,LEG); rect(X+7,82,X+9,91,LEG)
rect(X+1,90,X+5,92,SHOE); rect(X+6,90,X+10,92,SHOE)
# skirt
poly([(X+1,77),(X+10,77),(X+11,83),(X,83)],SKIRT); rect(X+8,77,X+11,83,(58,58,84))
# coat (long, A-line)
poly([(X+1,60),(X+10,60),(X+12,80),(X-1,80)],COAT)
for y in range(60,80): px[X+1+(y-60)//12,y]=COATL
for y in range(62,80): px[X+10+(y-60)//8,y]=COATD
rect(X+5,62,X+6,80,COATD)
# arms + hands
poly([(X-1,61),(X+1,61),(X+1,74),(X-2,74)],COATD); rect(X-2,74,X,76,SK)
poly([(X+10,61),(X+12,61),(X+13,73),(X+11,73)],COAT); rect(X+11,73,X+13,75,SK)
# tote on her right shoulder
line(X+11,61,X+14,72,(200,186,160)); rect(X+12,71,X+18,79,(214,198,170)); rect(X+12,71,X+18,72,(232,220,196)); rect(X+17,71,X+18,79,(180,164,140))
# scarf: wrapped at the neck, long tail down the front
rect(X+1,57,X+11,61,SCARF); rect(X+1,60,X+11,61,SCARFD)
rect(X+7,61,X+9,72,SCARF); rect(X+8,61,X+9,72,SCARFD); rect(X+7,72,X+9,73,(200,224,236))
# head (smaller head, readable face)
rect(X+3,48,X+9,57,SK); rect(X+8,49,X+9,57,SKD)
# bob hair with bangs
rect(X+2,46,X+10,50,HAIR); rect(X+2,50,X+3,57,HAIR); rect(X+9,50,X+10,57,HAIRD)
rect(X+3,45,X+9,46,HAIR); rect(X+3,46,X+7,47,HAIRL)
px[X+4,50]=HAIR; px[X+6,50]=HAIR; px[X+8,50]=HAIRD
# eyes, blush
px[X+4,52]=INK; px[X+7,52]=INK; px[X+4,54]=(230,170,170); px[X+8,54]=(230,170,170)
# figure outline (soft blue-grey ink, only on the outside)
fig=[(x,y) for y in range(44,93) for x in range(X-4,X+20)]
snap={p:px[p] for p in fig}
base=Image.open if False else None
# reconstruct mask by comparing to a plain re-render is heavy; instead outline known parts
def outline(x0,y0,x1,y1):
    pass
for y in range(44,93):
    row=[x for x in range(X-4,X+20) if snap[(x,y)] in (SK,SKD,HAIR,HAIRL,HAIRD,COAT,COATL,COATD,SCARF,SCARFD,SKIRT,(58,58,84),LEG,SHOE,(214,198,170),(232,220,196),(180,164,140),(200,224,236))]
    if row:
        if row[0]-1>=0: px[row[0]-1,y]=INK2
        px[row[-1]+1,y]=INK2
for x in range(X-4,X+20):
    col=[y for y in range(44,93) if snap[(x,y)] in (SK,SKD,HAIR,HAIRL,HAIRD,COAT,COATL,COATD,SCARF,SCARFD,SKIRT,(58,58,84),LEG,SHOE,(214,198,170),(232,220,196),(180,164,140),(200,224,236))]
    if col: px[x,col[0]-1]=INK2
for x in range(X-1,X+13): px[x,92]=lerp(px[x,92],(110,108,140),.7)
# ---- falling petals
for i in range(14):
    x=random.randrange(W); y=random.randrange(30,96); px[x,y]=(240,196,210)
# ---- final: very gentle warm grade on lower half
im.save('/tmp/claude-0/s/501492526652/scratchpad/style/ref_style_native.png')
im.resize((W*5,H*5),Image.NEAREST).save('/tmp/claude-0/s/501492526652/scratchpad/style/ref_style.png')
