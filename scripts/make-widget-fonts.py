#!/usr/bin/env python3
"""Bake Watch textures and the Watch's 16-section swimming mesh into widget fonts.

Development dependencies: fonttools, Pillow. Normal app builds use checked-in fonts.
Playback: https://github.com/brycebostwick/WidgetAnimation (bundled MIT notice).
Only bundled fonts are used; SpringBoard cannot reliably read generated App Group fonts.
"""
import argparse
import bisect
import base64
import gzip
import hashlib
import io
import json
import math
import plistlib
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops, ImageFilter
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.ttLib.tables.S_V_G_ import table_S_V_G_

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / 'native/apple/WidgetAnimation'
ART = ROOT / 'assets/watch-fish'
DIGITS = ['zero','one','two','three','four','five','six','seven','eight','nine']
BASE = ['.notdef','space'] + DIGITS + ['colon']
FPS, DURATION, LANES = 8, 60, 16
FRAMES = FPS * DURATION


def empty():
    return TTGlyphPen(None).glyph()


def setup(name, glyphs):
    f = FontBuilder(1024, isTTF=True)
    f.setupGlyphOrder(list(glyphs))
    f.setupCharacterMap({32:'space',160:'space',58:'colon',**{48+i:g for i,g in enumerate(DIGITS)}})
    f.setupGlyf(glyphs)
    f.setupHorizontalMetrics({g:(1024,0) for g in glyphs})
    f.setupHorizontalHeader(ascent=1024,descent=0,lineGap=0)
    f.setupNameTable(dict(familyName=name,styleName='Regular',psName=name,fullName=name,uniqueFontIdentifier=name,version='1.0'))
    f.setupOS2(sTypoAscender=1024,sTypoDescender=0,sTypoLineGap=0,usWinAscent=1024,usWinDescent=0)
    f.setupPost(isFixedPitch=1)
    f.font['head'].created=f.font['head'].modified=3800000000
    f.font.recalcTimestamp=False
    return f


def png_uri(path, fin=None):
    im=Image.open(path).convert('RGBA')
    if fin:
        alpha=im.getchannel('A').point(lambda a:round(a*.85))
        im=Image.new('RGBA',im.size,fin);im.putalpha(alpha)
    else:
        im=im.resize((192,56),Image.Resampling.LANCZOS)
    data=io.BytesIO();im.save(data,format='PNG',optimize=True)
    return 'data:image/png;base64,'+base64.b64encode(data.getvalue()).decode()


def normal(points,i):
    a,b=points[max(0,i-1)],points[min(16,i+1)]
    dx,dy=a[0]-b[0],a[1]-b[1]
    length=max(.0001,math.hypot(dx,dy))
    return -dy/length,dx/length


def swim_course(species, compact):
    """A smooth, periodic meander, with independent steering and burst/glide timing.

    Arc-length sampling separates swimming speed from the spline's knot spacing.
    Both position and heading wrap continuously at the 60-second boundary.
    """
    salt=int(hashlib.sha256(species.encode()).hexdigest()[:8],16)
    rng=random.Random(salt)
    knots=[(-.8,-.5),(-.15,-.7),(.6,-.45),(.15,.05),(-.65,.25),
           (-.3,.65),(.6,.55),(.8,.0),(.3,-.05),(-.4,-.3)]
    flip_x,flip_y=rng.choice((-1,1)),rng.choice((-1,1))
    knots=[((x+rng.uniform(-.09,.09))*flip_x,(y+rng.uniform(-.09,.09))*flip_y) for x,y in knots]
    def spline(u):
        t=(u%1)*len(knots);i=math.floor(t);t-=i
        weights=((1-t)**3,3*t**3-6*t*t+4,-3*t**3+3*t*t+3*t+1,t**3)
        return tuple(sum(knots[(i+j-1)%len(knots)][axis]*w/6 for j,w in enumerate(weights)) for axis in (0,1))
    samples=[spline(i/2048) for i in range(2049)]
    bounds=[(min(p[a] for p in samples),max(p[a] for p in samples)) for a in (0,1)]
    extents=(.29,.29) if compact else (.37,.13)
    def position(u):
        p=spline(u)
        return tuple(512+1024*extents[a]*((p[a]-bounds[a][0])/(bounds[a][1]-bounds[a][0])*2-1) for a in (0,1))
    samples=[position(i/2048) for i in range(2049)]
    distances=[0.0]
    headings=[math.atan2(b[1]-a[1],b[0]-a[0]) for a,b in zip(samples,samples[1:])]
    for i,(a,b) in enumerate(zip(samples,samples[1:])):
        turn=math.atan2(math.sin(headings[i]-headings[i-1]),math.cos(headings[i]-headings[i-1]))
        # Spend more time steering, especially in the shallow medium widget.
        # This avoids fast hairpin spins while keeping longer glides relaxed.
        distances.append(distances[-1]+math.dist(a,b)+80*abs(turn))
    phase=rng.uniform(0,2*math.pi);phase2=rng.uniform(0,2*math.pi)
    def at(time):
        u=time/DURATION
        progress=(u+.065*math.sin(2*math.pi*u+phase)+.018*math.sin(4*math.pi*u+phase2))%1
        target=progress*distances[-1]
        i=min(2047,max(0,bisect.bisect_right(distances,target)-1))
        fraction=(target-distances[i])/(distances[i+1]-distances[i])
        return position((i+fraction)/2048)
    def pose(time):
        x,y=at(time);before,after=at(time-.001),at(time+.001)
        return x,y,math.atan2(after[1]-before[1],after[0]-before[0])
    return pose


def trajectory(info,compact):
    """Periodic steering; spine following and travelling-wave geometry ported from WatchPond.swift."""
    salt=int(hashlib.sha256(info['id'].encode()).hexdigest()[:8],16)
    offset=((salt%17)/16-.5)*.16
    length=.24 if compact else .145
    scale=1024*length/96
    course=swim_course(info['id'],compact)
    course_frames=[course(tick/60) for tick in range(DURATION*60)]
    spine=None;result=[]
    sample_ticks={round(i*60/FPS):i for i in range(FRAMES)}
    # Two warmup cycles make the head-led spine settle before the exported loop.
    for tick in range(-2*DURATION*60,DURATION*60):
        time=tick/60
        x,y,angle=course_frames[tick%(DURATION*60)]
        c,s=math.cos(angle),math.sin(angle)
        head=(x+34*scale*c,y+34*scale*s);segment=92/16*scale
        if spine is None:spine=[(head[0]-c*i*segment,head[1]-s*i*segment) for i in range(17)]
        for i in range(6):spine[i]=(head[0]-c*i*segment,head[1]-s*i*segment)
        previous=angle
        for i in range(6,17):
            p=spine[i-1];delta=math.atan2(p[1]-spine[i][1],p[0]-spine[i][0])-previous
            delta=math.atan2(math.sin(delta),math.cos(delta));limit=.1+.16*i/16
            a=previous+max(-limit,min(limit,delta))
            spine[i]=(p[0]-math.cos(a)*segment,p[1]-math.sin(a)*segment);previous=a
        if tick not in sample_ticks:continue
        thrust=(.5+.5*math.sin(time*2*math.pi/10+offset))**2
        amplitude=.20+.65*thrust
        phase=time*2*math.pi*1.2+.18*math.sin(time*2*math.pi/5)+offset
        points=[]
        for i,p in enumerate(spine):
            n=normal(spine,i);u=i/16
            envelope=.05+.95*max(0,(u-.2)/.8)**1.5
            lateral=amplitude*6.4*scale*envelope*math.sin(phase-u*5.4)
            points.append((p[0]+n[0]*lateral,p[1]+n[1]*lateral))
        rows=[]
        for side in (-1,1):
            row=[]
            for column in range(17):
                source_x=-60+column*6;t=(34-source_x)/92*16
                i=min(15,max(0,math.floor(t)));u=t-i
                p=(points[i][0]+(points[i+1][0]-points[i][0])*u,points[i][1]+(points[i+1][1]-points[i][1])*u)
                n=normal(points,min(16,max(0,round(t))))
                row.append((p[0]+n[0]*side*14*scale,p[1]+n[1]*side*14*scale))
            rows.append(row)
        fins=[]
        for j,i in enumerate((4,8)):
            n=normal(points,i);heading=math.atan2(-n[0],n[1])
            for side in (-1,1):
                spread=(.95-.4*thrust)*(.95 if j==0 else .55)
                p=(points[i][0]+n[0]*info['widths'][i]*scale*.8*side,points[i][1]+n[1]*info['widths'][i]*scale*.8*side)
                fins.append((p,heading+side*(math.pi-spread),scale*.85*(1 if j==0 else .58),side))
        result.append((rows,fins,points,scale))
    assert len(result)==FRAMES
    return result


def number(n):return f'{n:.3f}'
def polygon(points):return 'M'+' L'.join(number(x)+','+number(y) for x,y in points)+' Z'


def affine_inverse(src,dst):
    # Map output coordinates back into the source image for Pillow's affine sampler.
    x0,y0=dst[0];x1,y1=dst[1];x2,y2=dst[2]
    det=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
    def solve(v):
        a=((v[1]-v[0])*(y2-y0)-(v[2]-v[0])*(y1-y0))/det
        b=((x1-x0)*(v[2]-v[0])-(x2-x0)*(v[1]-v[0]))/det
        return a,b,v[0]-a*x0-b*y0
    return solve([p[0] for p in src])+solve([p[1] for p in src])


def local_frames(info,profile):
    """The Watch's textures, travelling-wave envelope, 16 body sections and four fins."""
    body=Image.open(ART/profile['texture']).convert('RGBA').resize((192,56),Image.Resampling.LANCZOS)
    fin_source=Image.open(ART/'fin.png').convert('RGBA')
    fin=Image.new('RGBA',fin_source.size,profile['finColor'])
    fin.putalpha(fin_source.getchannel('A').point(lambda a:round(a*.85)))
    result=[]
    for frame in range(20):
        phase=frame*2*math.pi*3/20;slow=frame*2*math.pi/20
        amplitude=.55+.25*math.sin(slow)
        points=[]
        for i in range(17):
            u=i/16;x=34-i*92/16
            envelope=.05+.95*max(0,(u-.2)/.8)**1.5
            y=amplitude*6.4*envelope*math.sin(phase-u*5.4)
            # A gentle head-led rear bend, independent of the faster tail wave.
            y+=max(0,i-5)**2*.018*math.sin(slow)
            points.append((128+x*2,56+y*2))
        rows=[]
        for side in (-1,1):
            row=[]
            for col in range(17):
                t=(34-(-60+col*6))/92*16;i=min(15,max(0,math.floor(t)));u=t-i
                pos=(points[i][0]+(points[i+1][0]-points[i][0])*u,points[i][1]+(points[i+1][1]-points[i][1])*u)
                n=normal(points,min(16,max(0,round(t))))
                row.append((pos[0]+n[0]*side*28,pos[1]+n[1]*side*28))
            rows.append(row)
        canvas=Image.new('RGBA',(224,112))
        for j,i in enumerate((4,8)):
            n=normal(points,i);heading=math.atan2(-n[0],n[1])
            for side in (-1,1):
                spread=(.78+.12*math.sin(slow))*(.95 if j==0 else .55)
                angle=heading+side*(math.pi-spread);scale=2*.85*(1 if j==0 else .58)
                c,ss=math.cos(angle),math.sin(angle)
                center=(points[i][0]+n[0]*info['widths'][i]*2*.8*side,points[i][1]+n[1]*info['widths'][i]*2*.8*side)
                def target(x,y):
                    x=(x/fin.width*21-1)*scale;y=(y/fin.height*14-7)*scale*side
                    return center[0]+c*x-ss*y,center[1]+ss*x+c*y
                src=[(0,0),(fin.width,0),(0,fin.height)]
                coeff=affine_inverse(src,[target(*v) for v in src])
                canvas.alpha_composite(fin.transform(canvas.size,Image.Transform.AFFINE,coeff,Image.Resampling.BICUBIC))
        for col in range(16):
            srcs=[[(col*12,0),((col+1)*12,0),((col+1)*12,56)],[(col*12,0),((col+1)*12,56),(col*12,56)]]
            dsts=[(rows[0][col],rows[0][col+1],rows[1][col+1]),(rows[0][col],rows[1][col+1],rows[1][col])]
            for src,dst in zip(srcs,dsts):
                a,b,c,d,e,f=affine_inverse(src,dst)
                left=max(0,math.floor(min(v[0] for v in dst))-1);top=max(0,math.floor(min(v[1] for v in dst))-1)
                right=min(224,math.ceil(max(v[0] for v in dst))+1);bottom=min(112,math.ceil(max(v[1] for v in dst))+1)
                tile=body.transform((right-left,bottom-top),Image.Transform.AFFINE,(a,b,c+a*left+b*top,d,e,f+d*left+e*top),Image.Resampling.BICUBIC)
                mask=Image.new('L',tile.size);ImageDraw.Draw(mask).polygon([(x-left,y-top) for x,y in dst],fill=255)
                tile.putalpha(ImageChops.multiply(tile.getchannel('A'),mask));canvas.alpha_composite(tile,(left,top))
        buffer=io.BytesIO()
        sprite=canvas.resize((144,72),Image.Resampling.LANCZOS).quantize(colors=96,method=Image.Quantize.FASTOCTREE)
        sprite.save(buffer,format='PNG',optimize=True)
        result.append('data:image/png;base64,'+base64.b64encode(buffer.getvalue()).decode())
    return result


def make_font(info,compact,palette,lane,poses,images):
    key='koi'+str(palette) if info['id']=='koi' else info['id']
    name=f'PondWatch4_{"s" if compact else "m"}_{key}_{lane}'
    frames=list(range(lane,FRAMES,LANES));glyphs={g:empty() for g in BASE}
    glyphs.update({f'f{i:03d}':empty() for i in frames})
    font=setup(name,glyphs)
    rules=[f'sub {DIGITS[s//10]} {DIGITS[s%10]} by f{(s//2)*16+lane:03d};' for s in range(60)]
    addOpenTypeFeaturesFromString(font.font,'feature rlig {'+'\n'.join(rules)+'} rlig;')
    groups=[]
    for i,frame in enumerate(frames):
        rows,fins,points,scale=poses[frame]
        dx,dy=points[0][0]-points[1][0],points[0][1]-points[1][1]
        angle=math.atan2(dy,dx);c,ss=math.cos(angle),math.sin(angle)
        center=(points[0][0]-c*34*scale,points[0][1]-ss*34*scale)
        # Inline PNGs are intentional: Core Text's SVG subset does not render referenced images in <use>.
        image=images[frame%20]
        groups.append(f'<g id="glyph{13+i}" transform="translate(0 -1024)"><g transform="translate({number(center[0])} {number(center[1])}) rotate({number(angle*180/math.pi)}) scale({number(scale/2)})"><image x="-128" y="-56" width="224" height="112" xlink:href="{image}"/></g></g>')
    document='<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1024" height="1024">'+''.join(groups)+'</svg>'
    table=table_S_V_G_();table.docList=[(gzip.compress(document.encode(),mtime=0),13,13+len(frames)-1)];font.font['SVG ']=table
    font.save(OUTPUT/(name+'.ttf'))
    return name


def shutter():
    name='PondWatchShutter';glyphs={g:empty() for g in BASE+['empty','full']}
    p=TTGlyphPen(None);p.moveTo((0,0));p.lineTo((1024,0));p.lineTo((1024,1024));p.lineTo((0,1024));p.closePath();glyphs['full']=p.glyph()
    f=setup(name,glyphs)
    rules=[f'sub {DIGITS[s//10]} {DIGITS[s%10]} by '+('full' if s%2==0 else 'empty')+';' for s in range(60)]
    addOpenTypeFeaturesFromString(f.font,'feature rlig {'+'\n'.join(rules)+'} rlig;');f.save(OUTPUT/(name+'.ttf'))
    return name


def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--sample',action='store_true');args=parser.parse_args()
    art=json.loads((ART/'manifest.json').read_text());names=[]
    for compact in ((True,) if args.sample else (True,False)):
        for info in (art['species'][:1] if args.sample else art['species']):
            poses=trajectory(info,compact)
            for palette in range(1 if args.sample else (7 if info['id']=='koi' else 1)):
                profile=art['profiles'][palette] if info['id']=='koi' else info
                images=local_frames(info,profile)
                for lane in range(16):names.append(make_font(info,compact,palette,lane,poses,images))
    if args.sample:print('Generated Watch texture sample');return
    names.append(shutter())
    for old in OUTPUT.glob('*.ttf'):
        if old.stem not in names and old.stem.startswith(('PondSwim','PondFrames','PondShutter','PondWatch_s_','PondWatch_m_','PondWatch3_')):old.unlink()
    p=ROOT/'native/apple/Widget/Info.plist';info=plistlib.loads(p.read_bytes());info['UIAppFonts']=['WidgetAnimation/'+n+'.ttf' for n in names];p.write_bytes(plistlib.dumps(info,sort_keys=False))
    (OUTPUT/'catalog.json').write_text(json.dumps(dict(version=4,fps=FPS,duration=DURATION,motion='meandering-spline',fonts=names,art='assets/watch-fish',species={s['id']:s['base'] for s in art['species']}),indent=2)+'\n')
    print(f'Built {len(names)} Watch texture fonts')

if __name__=='__main__':main()
