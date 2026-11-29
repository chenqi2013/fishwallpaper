"""Validate baked motion before generating the bundled WidgetKit fonts."""
import importlib.util
import json
import math
from pathlib import Path

root=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('widget_fonts',root/'scripts/make-widget-fonts.py')
fonts=importlib.util.module_from_spec(spec);spec.loader.exec_module(fonts)
art=json.loads((root/'assets/watch-fish/manifest.json').read_text())
max_turn=0
for compact in (True,False):
    signatures=set()
    for fish in art['species']:
        course=fonts.swim_course(fish['id'],compact)
        poses=[course(i/8) for i in range(fonts.FRAMES+1)]
        turns=[math.atan2(math.sin(b[2]-a[2]),math.cos(b[2]-a[2])) for a,b in zip(poses,poses[1:])]
        speed=[math.dist(a[:2],b[:2])*8 for a,b in zip(poses,poses[1:])]
        max_turn=max(max_turn,max(abs(t) for t in turns))
        assert math.dist(poses[0][:2],poses[-1][:2])<1e-6, 'Loop position must join without a jump'
        assert abs(math.atan2(math.sin(poses[0][2]-poses[-1][2]),math.cos(poses[0][2]-poses[-1][2])))<1e-6, 'Loop heading must join smoothly'
        assert min(speed)>1, 'Fish must not stop and flip direction'
        assert max(speed)/min(speed)>1.3, 'A glide and a faster stroke must be visible'
        assert any(t>.015 for t in turns) and any(t<-.015 for t in turns), 'Fish must steer both ways instead of circling'
        assert all(125<x<899 and (210<y<814 if compact else 378<y<646) for x,y,_ in poses), 'Keep the route inside the visible canvas'
        assert max(abs(t) for t in turns)<.65, f"Abrupt turn: {fish['id']} compact={compact}"
        signatures.add(tuple(round(v) for p in poses[::30] for v in p[:2]))
    assert len(signatures)==len(art['species']), 'Species must not follow identical courses'
print(f'PASS: 82 smooth courses, safe bounds, left/right steering, burst/glide speed and 60s position/heading continuity; max turn {math.degrees(max_turn):.1f}° per frame')

# Include the actual transparent fish artwork and the view's largest display scale.
# Centers alone cannot detect a clipped tail near the tank wall.
import base64
import io
from PIL import Image
for compact in (True,False):
    length=.24 if compact else .145
    glyph_scale=1024*length/96/2
    display_scale=1.1 if compact else 1.0
    ymin,ymax=(0,1024) if compact else (1024*(.5-170/360/2),1024*(.5+170/360/2))
    for info in art['species'][:7]:
        profile=art['profiles'][0] if info['id']=='koi' else info
        boxes=[]
        for uri in fonts.local_frames(info,profile):
            image=Image.open(io.BytesIO(base64.b64decode(uri.split(',')[1]))).convert('RGBA')
            box=image.getchannel('A').getbbox()
            boxes.append([((-128+x*224/144)*glyph_scale,(-56+y*112/72)*glyph_scale) for x in (box[0],box[2]) for y in (box[1],box[3])])
        course=fonts.swim_course(info['id'],compact)
        for frame in range(fonts.FRAMES):
            x,y,angle=course(frame/8);c,s=math.cos(angle),math.sin(angle)
            for dx,dy in boxes[frame%20]:
                px=512+(x+c*dx-s*dy-512)*display_scale
                py=512+(y+s*dx+c*dy-512)*display_scale
                assert -1<px<1025 and ymin-1<py<ymax+1, f"Fish artwork clipped: {info['id']}, compact={compact}, frame={frame}"
print('PASS: actual fish bodies, fins and tails stay inside both widget sizes at the display size caps')
