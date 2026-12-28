"""Original tileable surface fields, generated from geometry and periodic noise.

Run using Blender's bundled Python (NumPy) or any local Python with NumPy.
RG holds a signed slope, B the local value, A a material-specific mask.
Linear data PNGs, including the fourth channel. No sRGB conversion or alpha
blending. All frequency bands and stamps wrap before downsampling.
"""
import argparse
import struct
import zlib
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parents[2] / 'assets' / 'village'
TAU = np.pi * 2


def write(path, pixels):
    def chunk(tag, data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    h,w,_ = pixels.shape
    scan = np.zeros((h,w*4+1), np.uint8)
    scan[:,1:] = pixels.reshape(h,-1)
    stream = b'\x89PNG\r\n\x1a\n'
    stream += chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))
    stream += chunk(b'IDAT',zlib.compress(scan.tobytes(),8))+chunk(b'IEND',b'')
    if not path.exists() or path.read_bytes()!=stream:
        path.write_bytes(stream)
    print(path.name, w, 'mean', pixels.mean((0,1)).round(2), 'std',pixels.std((0,1)).round(2),flush=True)


def saturate(t):
    return np.clip(t,0,1)


def mix(a,b,t):
    return a+(b-a)*t


def feather(x,a,b):
    f=saturate((x-a)/(b-a))
    return f*f*(3-2*f)


class Field:
    def __init__(self,n,seed):
        self.n=n
        self.rng=np.random.default_rng(seed)
        self.y,self.x=np.mgrid[:n,:n].astype('f')/n

    def noise(self,nx,ny=None,x=None,y=None):
        if ny is None: ny=nx
        u=(self.x if x is None else x)*nx
        v=(self.y if y is None else y)*ny
        i,j=np.floor(u).astype(int),np.floor(v).astype(int)
        a,b=feather(u-i,0,1),feather(v-j,0,1)
        p=self.rng.standard_normal((ny,nx)).astype('f')
        return mix(mix(p[j%ny,i%nx],p[j%ny,(i+1)%nx],a),
                   mix(p[(j+1)%ny,i%nx],p[(j+1)%ny,(i+1)%nx],a),b)

    def grit(self):
        return self.rng.standard_normal((self.n,self.n)).astype('f')

    def chip(self,k,warp=.0):
        """Distances to the two nearest aggregate centres on a torus."""
        x=self.x*k+warp*self.noise(25)
        y=self.y*k+warp*self.noise(24)
        i,j=np.floor(x).astype(int),np.floor(y).astype(int)
        a,b,c=self.rng.random((3,k,k)).astype('f')
        lo=np.full_like(x,9.)
        hi=lo.copy()
        hue=np.zeros_like(x)
        for dy in (-1,0,1):
            for dx in (-1,0,1):
                p=(j+dy)%k,(i+dx)%k
                d=(i+dx+.1+.8*a[p]-x)**2+(j+dy+.1+.8*b[p]-y)**2
                hue=np.where(d<lo,c[p],hue)
                hi=np.minimum(hi,np.maximum(lo,d))
                lo=np.minimum(lo,d)
        return np.sqrt(hi)-np.sqrt(lo),hue

    def pack(self,height,brightness,mask,strength=1.):
        du=(np.roll(height,1,1)-np.roll(height,-1,1))*.5
        dv=(np.roll(height,1,0)-np.roll(height,-1,0))*.5
        raw=np.stack((.5+du*strength,.5+dv*strength,brightness,mask),axis=2)
        assert np.isfinite(raw).all()
        return np.rint(255*saturate(raw)).astype(np.uint8)

    def macadam(self):
        # Irregular crushed stone, finer chips and pores in the bitumen.
        fissure,hue=self.chip(121,.099)
        pits,c=self.chip(246)
        micro=self.grit()
        salt=self.noise(380)
        coarse=self.noise(24)+self.noise(55)*.614
        hard=feather(fissure+micro*.029,.014,.184)
        small=feather(pits,.044,.148)*c
        shine=(hue-.315)*hard
        inclusions=feather(hue,.75,.94)*hard
        depth=.49*shine+.132*small+.145*hard+.067*salt+.055*micro
        base=.378+depth*.465+.112*inclusions+.041*coarse+.036*micro
        # Broken seams wander and taper; use the mask at a larger world scale.
        x=self.x+.014*self.noise(8)+.0037*self.noise(46)+.001*self.noise(148)
        y=self.y+.013*self.noise(9)+.0055*self.noise(37)+.0009*self.noise(127)
        a=self.noise(4,5,x,y)
        b=self.noise(8,11,x,y)
        f=feather(self.noise(5)+self.noise(15)*.42,-.834,.54)
        cracks=(1.-feather(abs(a),.005,.055))*f
        cracks=np.maximum(cracks,(1.-feather(abs(b),.004,.057))*feather(abs(a),.54,.04)*f)
        return self.pack(depth,base,cracks,1.05)

    def render(self):
        # Trowel marks, pitting, fine sand and tiny lime grains.
        sand=self.noise(147)*.121+self.grit()*.065
        dry=self.noise(25)*.34+self.noise(8)*.51+self.noise(49)*.196
        worn=self.noise(19,6,self.x,self.y+dry*.066)
        pores=feather(sand+.031*dry,.143,.273)
        depth=.07*dry+.036*worn+sand-.356*pores
        return self.pack(depth,.523+depth*.79+dry*.075, .51+dry*.27+pores*.18,.97)

    def timber(self):
        # Quarter-sawn grain with a few off-axis knots. X follows the grain.
        warp=.018*self.noise(3,6)+.011*self.noise(4,16)
        rings=self.y+warp+.0023*self.noise(11,24)
        knot=np.zeros_like(self.x)
        for _ in range(5):
            dx=(self.x-self.rng.random()+.5)%1.-.5
            dy=(self.y-self.rng.random()+.5)%1.-.5
            d=(dx/.068)**2+(dy/.034)**2
            rings-=dy*np.exp(-d*.37)*.894
            core=np.exp(-d*2.19)
            knot+=core*(.64+.36*np.sin(d*46))
        seams=np.sin(rings*TAU*38.+self.noise(5,48)*.69)*.5+.5
        summer=seams**7
        streak=self.noise(6,180,self.x,rings)
        light=self.noise(5,34,self.x,rings)
        grain=self.grit()*.032
        dark=.201*summer+.123*streak-.087*light+.393*knot+grain
        return self.pack(.36-dark*.81+grain*2.24,.538-dark,.532+light*.284-knot,.89)

    def trunk(self):
        u=self.x+.027*self.noise(8,3)+.007*self.noise(24,8)+.0017*self.noise(55,13)
        v=self.y+.037*self.noise(17,4)
        ridge=self.noise(43,7,u,v)
        d=.45*self.noise(21,4,u,v)+.165*ridge+.108*self.noise(96,18,u,v)
        gaps=feather(abs(d),.015,.16)
        split=feather(abs(ridge),.004,.086)*.26
        chip=self.noise(104,34,u,v)*.065+self.grit()*.031
        relief=.3*gaps+.2*np.abs(d)+split+chip
        moss=self.noise(7,4)+self.noise(27)*.64+chip*3
        return self.pack(relief,.485+(relief-.562)*.764+.068*ridge,feather(moss,.44,1.62),1.12)

    def botanical(self,grass=False):
        # Overlaid, creased lanceolate leaves, local fold normals and
        # canopy occlusion. Wrap every stamp around all four texture edges.
        n=self.n
        rng=self.rng
        lum=.21+self.noise(14)*.041
        high=lum*.16
        detail=np.zeros_like(lum)
        for i in range(12600 if grass else 3350):
            px,py=rng.integers(n,size=2)
            theta=rng.uniform(0,TAU)
            radius=rng.uniform(3,14) if grass else rng.uniform(5.5,17.3)
            width=radius*(rng.uniform(.061,.182) if grass else rng.uniform(.323,.701))
            sz=int(radius+2)
            y,x=np.ogrid[-sz:sz+1,-sz:sz+1]
            c,s=np.cos(theta),np.sin(theta)
            t=(c*x+s*y)/radius
            cross=(-s*x+c*y)/width+.283*t*t
            edge=(1-t*t)-np.abs(cross)*(1.06+.34*t)
            a=feather(edge,-.076,.184)
            fold=feather(edge,.0,.9)
            rib=(1.-feather(abs(cross),.025,.117))*.153
            depression=feather(edge,-.27,-.013)*(1.-a)
            tint=rng.uniform(.273,.832)+.12*t+.084*fold+rib
            ij=(py+y)%n,(px+x)%n
            elevation=rng.uniform(.28,.487)+fold*.207+.463*rib
            lum[ij]=mix(lum[ij]*(1.-.36*depression),tint,a)
            high[ij]=mix(high[ij]*(1.-.21*depression),elevation,a)
            detail[ij]=mix(detail[ij]*(1.-.29*depression),rng.uniform(.08,.92)+.13*t,a)
        grit=self.grit()*.019
        return self.pack(high+grit,lum+grit,detail,1.11 if grass else .97)


def main():
    cli=argparse.ArgumentParser()
    cli.add_argument('--out',type=Path,default=OUT)
    cli.add_argument('--only',nargs='+')
    args=cli.parse_args()
    args.out.mkdir(exist_ok=True,parents=True)
    for i,key in enumerate(('macadam','render','timber','trunk','crown','meadow')):
        if args.only and key not in args.only: continue
        field=Field(1024 if not i else 512,63021+i)
        image=field.botanical(key=='meadow') if key in ('crown','meadow') else getattr(field,key)()
        write(args.out/(key+'.png'), image)

if __name__=='__main__':
    main()
