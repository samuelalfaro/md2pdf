# Experimento: contorno exterior de FT_Glyph_StrokeBorder frente a la dilatación exacta (distancia euclídea).
# Uso: python3 ftstroke.py RADIO_PX   (requiere freetype-py, scipy, numpy, Pillow; solo laboratorio)
# Ojo: al medir, PIL rellena cada contorno con par-impar, así que un contorno que se corta a sí mismo
# (M, w) sale peor de lo que es; la comparación es orientativa.
import freetype as ft, ctypes, numpy as np
from PIL import Image, ImageDraw
F="/usr/share/fonts/truetype/google-fonts/ofl/firasans/FiraSans-Medium.ttf"
face=ft.Face(F); face.set_pixel_sizes(0,300)
import sys
R=int(sys.argv[1]) if len(sys.argv)>1 else 6
KEEP=[]
class OG(ctypes.Structure):
    _fields_=[('root',ft.FT_GlyphRec),('outline',ft.FT_Outline)]
def contours(ch, stroke):
    face.load_char(ch, ft.FT_LOAD_NO_BITMAP|ft.FT_LOAD_NO_HINTING)
    gl=ft.FT_Glyph()
    assert ft.FT_Get_Glyph(face.glyph._FT_GlyphSlot, ctypes.byref(gl))==0
    if stroke:
        st=ft.Stroker(); st.set(64*R, ft.FT_STROKER_LINECAP_ROUND, ft.FT_STROKER_LINEJOIN_ROUND, 0)
        assert ft.FT_Glyph_StrokeBorder(ctypes.byref(gl), st._FT_Stroker, 0, 1)==0
        KEEP.append(st)
    class _G: pass
    g=_G(); g._FT_Glyph=gl
    og=ctypes.cast(g._FT_Glyph, ctypes.POINTER(OG)).contents
    o=og.outline
    pts=[(o.points[i].x,o.points[i].y) for i in range(o.n_points)]
    tags=[o.tags[i] for i in range(o.n_points)]
    ends=[o.contours[i] for i in range(o.n_contours)]
    res=[];s0=0
    for e in ends:
        res.append(([(x/64,y/64) for x,y in pts[s0:e+1]],tags[s0:e+1])); s0=e+1
    return res
def flat(c):
    # pts+tags -> polygon (quadratic only, 6 steps)
    pts,tags=c; n=len(pts); out=[]
    P=[(p,(t&1)) for p,t in zip(pts,tags)]
    # rotate to start at on-point
    i0=next((i for i,(p,on) in enumerate(P) if on),None)
    if i0 is None: return [p for p,_ in P]
    P=P[i0:]+P[:i0]; P.append(P[0])
    cur=P[0][0]; out=[cur]; q=None
    def quad(a,b,c):
        for k in range(1,7):
            t=k/6;u=1-t
            out.append((u*u*a[0]+2*u*t*b[0]+t*t*c[0],u*u*a[1]+2*u*t*b[1]+t*t*c[1]))
    for p,on in P[1:]:
        if on:
            if q: quad(cur,q,p); q=None
            else: out.append(p)
            cur=p
        else:
            if q:
                m=((q[0]+p[0])/2,(q[1]+p[1])/2); quad(cur,q,m); cur=m
            q=p
    return out
def area(poly): return sum(poly[i][0]*poly[(i+1)%len(poly)][1]-poly[(i+1)%len(poly)][0]*poly[i][1] for i in range(len(poly)))/2
W,H=420,520
def raster(polys, rule):
    # nonzero via winding count per contour sum; even-odd via XOR
    acc=np.zeros((H,W),dtype=np.int32)
    for pl in polys:
        im=Image.new('1',(W,H),0); ImageDraw.Draw(im).polygon([(x+60,H-100-y) for x,y in pl],fill=1)
        a=np.array(im,dtype=np.int32)
        acc+= a*(1 if area(pl)>0 else -1) if rule=='nz' else a
    return (acc!=0) if rule=='nz' else (acc%2==1)
from scipy import ndimage
for ch in "gaeB&@kwsMxy%":
    base=[flat(c) for c in contours(ch,False)]
    out=[flat(c) for c in contours(ch,True)]
    ink=raster(base,'nz')
    truth=ndimage.distance_transform_edt(~ink)<=R
    nz=raster(out,'nz'); eo=raster(out,'eo')
    iou=lambda a,b:(a&b).sum()/max(1,(a|b).sum())
    print(ch,"contours base/out",len(base),len(out),"areas",[round(area(p)) for p in out],"IoU nonzero %.3f evenodd %.3f"%(iou(nz,truth),iou(eo,truth)), "union-with-ink nz %.3f"%iou(nz|ink,truth))
import os,sys; sys.stdout.flush(); os._exit(0)
