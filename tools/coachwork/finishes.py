"""Small seamless PBR maps, baked into each self-contained vehicle.
No network, add-ons, source images, external paths or font files are needed.
"""
import struct
import zlib
from functools import lru_cache
import numpy as np
from shapes import (ALLOY,SEAM,TIRE,STRIP,BED,MESH,STEP,UPHOLSTERY,LENS,SHEET,
                    BONE,PATINA,PAINTED)

def png(values):
    h,w,c = values.shape
    def chunk(key,data):
        return struct.pack('>I',len(data))+key+data+struct.pack('>I',zlib.crc32(key+data))
    raw=b''.join(b'\0'+row.tobytes() for row in values.astype('u1'))
    header=struct.pack('>IIBBBBB',w,h,8,2 if c==3 else 0,0,0,0)
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',header)+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b'')

def u8(a):
    return np.clip(np.rint(a),0,255).astype('u1')

def grey(a):
    return np.atleast_3d(u8(a))

def grad(h):
    return (np.roll(h,1,axis=1)-np.roll(h,-1,axis=1),np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))

def relief(h):
    gx,gy=grad(h)
    v=np.stack([gx,gy,np.ones_like(gx)],axis=-1)
    return u8((v/np.linalg.norm(v,axis=2,keepdims=True)+1.)*127.5)

def fbm(x,y,seed=1):
    r=np.random.default_rng(seed)
    out=x*0.
    for n,k in ((4,.54),(8,.28),(16,.175),(32,.1),(64,.055)):
        grid=r.normal(0,1,(n,n))
        X,Y=(x%1.)*n,(y%1.)*n
        a,b=X.astype(int),Y.astype(int)
        t,u=X-a,Y-b
        t,u=t*t*(3-2*t),u*u*(3-2*u)
        c,d=(a+1)%n,(b+1)%n
        out+=k*((grid[b,a]*(1-t)+grid[b,c]*t)*(1-u)+(grid[d,a]*(1-t)+grid[d,c]*t)*u)
    return out

# (metalness, roughness, texture repetitions per metre)
MATERIALS={ALLOY:(.77,.257,0),SEAM:(.055,.61,0),TIRE:(.035,.76,2.6),
           STRIP:(.21,.215,0),BED:(.015,.68,1),MESH:(.48,.44,4.2),
           STEP:(.63,.39,2.78),UPHOLSTERY:(.023,.665,2.33),LENS:(.47,.148,0),
           SHEET:(.75,.3,1.8),BONE:(.175,.29,0),PATINA:(.65,.447,1.4)}

@lru_cache(None)
def maps(kind):
    # Masks for soft grain, elongated annual rings, planished metal and tool marks.
    n=256 if kind in (BED,PATINA) else 128 if kind in (MESH,STEP) else 64
    y,x=(np.mgrid[:n,:n]+.5)/n
    rng=np.random.default_rng(1327)
    tau=np.pi*2
    grain=rng.normal(size=(n,n))
    relief_map=rough=None
    if kind==BED:
        lines=fbm(x*4,y)+.2*fbm(x*8,y,5)
        ring=np.sin(tau*(x*19.+.79*fbm(x,y,19)+.13*lines))
        fiber=.72*lines+.21*ring+.21*grain
        color=grey(215.+27*fiber+13*fbm(x*2,y,3))
        relief_map=relief(fiber*.085)
    elif kind in (MESH,STEP):
        rows=8
        u=(x*rows+np.floor(y*rows)*.5)%1.-.5
        v=(y*rows)%1.-.5
        if kind==MESH:
            d=np.maximum(np.abs(v),.866*np.abs(u)+np.abs(v)*.5)
            mask=np.clip((d-.34)*23+.47,0,1)
            color=grey(45+189*mask+16*np.sin(tau*rows*y))
            relief_map=relief(mask*.84)
        else:
            d=(u+v)**2*3+(u-v)**2*22
            e=(np.abs(u)+np.abs(v)-.88)**2*22+(np.abs(u)-np.abs(v))**2*2.8
            mask=np.clip((1.-np.minimum(d,e))*2.7,0,1)
            color=grey(178+64*mask+grain*5)
            relief_map=relief(mask*.56)
    elif kind==PATINA:
        score=fbm(x*2,y,12)
        cuts=np.clip(3.4*fbm(x*3,y,14)-2.,0.,1.)
        striae=fbm(x*6,y,8)
        color=grey(196.+score*38+striae*15+grain*6+cuts*29)
        relief_map=relief(.095*striae+.175*cuts)
        rough=.59-.24*cuts-.092*score+.027*grain
    elif kind==SHEET:
        streaks=rng.normal(0,1,(n,1))+.28*grain
        color=grey(236.+streaks*7.3)
        rough=.337-.036*streaks
    elif kind==TIRE:
        rubber=.48*grain+.52*fbm(x,y,3)
        color=grey(230.+10*rubber)
        rough=.732+.051*rubber
    elif kind==UPHOLSTERY:
        thread=np.sin(x*tau*15)*np.cos(y*tau*16)+grain*.49
        color=grey(233+14*thread)
        relief_map=relief(thread*.091)
    else:
        return {}
    m={'baseColorTexture':png(color)}
    if relief_map is not None:
        m['normalTexture']=png(relief_map)
    if rough is not None:
        m['metallicRoughnessTexture']=png(np.stack([x*0+255,u8(rough*255),x*0+255],axis=2))
    return m

def setup(m, key):
    p=m.setdefault('pbrMetallicRoughness',{})
    def pbr(metal,rough):
        p.update(metallicFactor=metal,roughnessFactor=rough)
    if key in MATERIALS:
        pbr(*MATERIALS[key][:2])
    if key in ('paint_teal',PAINTED,'hub_paint','rim_cream','canopy_cream','vanilla',BONE):
        pbr(.285,.237)
        if key in ('canopy_cream','vanilla',BONE):
            pbr(.127,.314)
            if key!='porcelain': p['baseColorFactor']=[.823,.749,.611,1.]
        m.setdefault('extensions',{})['KHR_materials_clearcoat']={
            'clearcoatFactor':.82,'clearcoatRoughnessFactor':.158}
    if key in ('chrome','nickel','reflector'):pbr(.787,.204)
    if key in ('graphite','iron','silver'):pbr(.618,.337)
    if key in ('seal','rubber','tire_rubber','tread','dark_trim'):pbr(.018,.773)
    if key in ('leather','seat_leather'):pbr(.014,.624)
    if key=='brass':pbr(.67,.295)
    if key=='glass':
        p.update(baseColorFactor=[.116,.272,.315,.273])
        pbr(.18,.123)
        m.update(alphaMode='BLEND',doubleSided=True)
    if key=='amber':pbr(.138,.236)
    if key=='OrchardTrim':pbr(.37,.412)

def planar(xyz,normal,kind,faces):
    """Create local box projections and the corresponding tangent basis.
    Frames on the deck follow its long axis. Original UVs on carried-over
    parts and the shopping trolley graphic never pass through this function.
    """
    # A seam belongs at a change of projection plane, never inside a
    # triangle. Per-vertex projections can collapse the UV area of a bevel
    # or diagonally smear a scratch across a whole corner.
    a,b,c=np.asarray(faces,dtype=np.int64).T
    n=np.cross(xyz[b]-xyz[a],xyz[c]-xyz[a])
    main=np.argmax(np.abs(n),axis=1)
    # The single-colour inserts (seals, lens surrounds and polished bolts)
    # have no image maps. Only split them at unusable projections. Preserve
    # full planar islands for the enamel and all textured surfaces.
    src=np.asarray(faces,dtype=np.int64)
    codes=src*3+main[:,None]
    if kind in (SEAM,ALLOY,LENS,STRIP,BONE):
        preferred=np.abs(normal).argmax(axis=1)
        v=xyz
        u1=np.where(preferred==0,v[:,2],v[:,0])
        v1=np.where(preferred==1,v[:,2],-v[:,1])
        good=np.abs((u1[b]-u1[a])*(v1[c]-v1[a])-(u1[c]-u1[a])*(v1[b]-v1[a]))>1.e-8
        codes[good]=src[good]*3+preferred[src[good]]
    unique,ids=np.unique(codes.ravel(),return_inverse=True)
    vert,axis=unique//3,unique%3
    xyz,normal=xyz[vert],normal[vert]
    a=np.array([[0.,0.,1.],[1.,0.,0.],[1.,0.,0.]])[axis]
    b=np.array([[0.,-1.,0.],[0.,0.,1.],[0.,-1.,0.]])[axis]
    def dot(a,b): return np.sum(a*b,axis=1)
    uv=np.column_stack((dot(xyz,a),dot(xyz,b)))
    scale=MATERIALS.get(kind,(0.,0.,0.))[2]
    if kind==BED:uv*=np.array([1.23,.389])
    else:uv*=scale or .583
    tangent=None
    if scale and 'normalTexture' in maps(kind):
        t=a-normal*dot(a,normal)[:,None]
        singular=np.linalg.norm(t,axis=1)<1e-6
        t[singular]=np.cross(b[singular],normal[singular])
        t/=np.linalg.norm(t,axis=1)[:,None]
        tangent=np.column_stack([t,np.where(dot(np.cross(normal,t),b)<0,-1.,1.)])
    return vert,ids.reshape(-1,3),uv,tangent
