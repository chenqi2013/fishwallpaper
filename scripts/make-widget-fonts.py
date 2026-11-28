#!/usr/bin/env python3
"""Bake Watch textures and the Watch's 16-section swimming mesh into widget fonts.

Development dependencies: fonttools, Pillow. Normal app builds use checked-in fonts.
Playback: https://github.com/brycebostwick/WidgetAnimation (bundled MIT notice).
Only bundled fonts are used; SpringBoard cannot reliably read generated App Group fonts.
"""
import argparse
import base64
import gzip
import hashlib
import io
import json
import math
import plistlib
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
FPS, FRAMES, LANES = 8, 240, 16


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


def trajectory(info,compact):
    """Periodic steering; spine following and travelling-wave geometry ported from WatchPond.swift."""
    salt=int(hashlib.sha256(info['id'].encode()).hexdigest()[:8],16)
    # The view spaces fish evenly in time. Keep their courses aligned so species
    # offsets and opposite directions do not cancel that spacing into a pile-up.
    offset=((salt%17)/16-.5)*.16
    direction=1
    rx,ry,length=(.24,.24,.24) if compact else (.30,.12,.145)
    scale=1024*length/96
    spine=None;result=[]
    sample_ticks={round(i*60/FPS):i for i in range(FRAMES)}
    # Two warmup cycles make the head-led spine settle before the exported loop.
    for tick in range(-3600,1800):
        time=tick/60;theta=direction*2*math.pi*time/30+offset
        x=512+1024*(rx*math.cos(theta)+.022*math.sin(2*theta+offset))
        y=512+1024*(ry*math.sin(theta)+(.022 if compact else .012)*math.sin(3*theta-offset))
        vx=-rx*math.sin(theta)+.044*math.cos(2*theta+offset)
        vy=ry*math.cos(theta)+(.066 if compact else .036)*math.cos(3*theta-offset)
        angle=math.atan2(direction*vy,direction*vx)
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
    name=f'PondWatch_{"s" if compact else "m"}_{key}_{lane}'
    frames=list(range(lane,FRAMES,LANES));glyphs={g:empty() for g in BASE}
    glyphs.update({f'f{i:03d}':empty() for i in frames})
    font=setup(name,glyphs)
    rules=[f'sub {DIGITS[s//10]} {DIGITS[s%10]} by f{(s//2%15)*16+lane:03d};' for s in range(60)]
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
    table=table_S_V_G_();table.docList=[(gzip.compress(document.encode(),mtime=0),13,27)];font.font['SVG ']=table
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
        if old.stem not in names and old.stem.startswith(('PondSwim','PondFrames','PondShutter')):old.unlink()
    p=ROOT/'native/apple/Widget/Info.plist';info=plistlib.loads(p.read_bytes());info['UIAppFonts']=['WidgetAnimation/'+n+'.ttf' for n in names];p.write_bytes(plistlib.dumps(info,sort_keys=False))
    (OUTPUT/'catalog.json').write_text(json.dumps(dict(version=2,fps=FPS,duration=30,fonts=names,art='assets/watch-fish',species={s['id']:s['base'] for s in art['species']}),indent=2)+'\n')
    print(f'Built {len(names)} Watch texture fonts')

if __name__=='__main__':main()
