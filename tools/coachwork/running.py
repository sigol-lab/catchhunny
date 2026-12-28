"""Radial tyre lathe, individual tread blocks and machined rims."""
from shapes import *

def tread(m,r,w,tractor,compact):
    count=19 if tractor else 22 if compact else 36
    # Blocks are sections of the actual cylinder. On tractor tyres the
    # diagonally offset chevrons nearly meet on the centre line.
    step=tau/count
    for j in range(count):
        for s in S:
            t0=(j+(.44 if s>0 else 0.))*step
            width=step*(.549 if tractor else .764)
            inc=step*(.725 if tractor else .19)
            rows=[(.018,.33,.0)] if tractor or compact else [(.021,.153,0.),(.186,.392,.134)]
            for a,b,offset in rows:
                points=[]
                for rad,pad in ((.91 if tractor else .944,.012),(.998,.0)):
                    for h,t in ((a,0.),(b,inc),(b,inc+width),(a,width)):
                        theta=t0+t+step*offset
                        edge=.021 if h==b and not tractor else 0.
                        direction=circle(theta)
                        points.append(direction*(rad-edge)*r+Y*(h+pad)*s*w)
                # Top normal follows the arc, sides are flat.
                color='35373a' if j%3 else '383a3c'
                top=points[4:]
                ids=[m.vert(v,(v.x,0.,v.z),color,TIRE) for v in top]
                m.face(ids)
                for i in range(4):
                    aa=points[i]
                    bb=points[(i+1)%4]
                    cc=points[4+(i+1)%4]
                    dd=points[4+i]
                    normal=(bb-aa).cross(dd-aa).normalized()
                    if normal.dot((aa+bb+cc+dd)*.25-sum(points,O.copy())/8)<0:normal=-normal
                    m.sheet([aa,bb,cc,dd],'202329',TIRE,normal=normal)

def rim(m,k,w,r,compact,tractor):
    h=w*.516
    # Drive spindle, dark rotor and spun polished return. The hubs sit in
    # front of the rotor so the wheel has readable depth at a grazing angle.
    m.cyl((0,h-.102*r,0),.546*r,.16*r,'262b2f',ALLOY,n=32,rim=.017*r)
    m.cyl((0,h-.022*r,0),.417*r,.019*r,'646f71',ALLOY,n=32)
    m.cyl((0,h-.009*r,0),.312*r,.014*r,'323b45',ALLOY,n=32)
    rim_color='cbd2d2' if k not in (3,8,11,15,20) else 'c2b7a2'
    m.lathe((0,h,0),[(a*r,b*r,c) for a,b,c in [
        (-.27,.523,GUN),(-.11,.598,ASH),(.016,.598,rim_color),
        (.055,.579,'f4f1de'),(.057,.535,POLISH),(.032,.505,ASH),(-.012,.49,GUN),(-.048,.489,'394147')]],
        ASH,ALLOY,n=28 if compact else 44,caps=False)
    spokes=5 if k in (0,7,9,10) else 6 if k in (1,3,8,11,15,20,25) else 8
    # Deep cast faces on trucks, swept pairs on the smaller road cars.
    for j in range(spokes):
        with m.at(O,j*tau/spokes):
            if k in (0,1,7):
                for s in S:
                    a=(.169*r,h+.03*r,s*.042*r)
                    b=(.516*r,h+.007*r,s*.116*r)
                    m.rail(a,b,.064*r,.058*r,'d6d9d8',ALLOY,r=.012*r)
            else:
                m.box((.34*r,h,.0),(.358*r,.069*r,.126*r),rim_color,.013*r,ALLOY)
                m.box((.383*r,h+.036*r,.0),(.151*r,.018*r,.069*r),ASH,0,ALLOY)
            if not compact:
                m.cyl((.216*r,h+.046*r,0),.052*r,.039*r,INK,ALLOY,n=10)
                m.cyl((.216*r,h+.074*r,0),.034*r,.046*r,POLISH,ALLOY,n=6)
    m.lathe((0,h,0),[(a*r,b*r,c) for a,b,c in [
        (-.061,.274,GUN),(.02,.285,rim_color),(.051,.263,rim_color),(.062,.169,ASH),
        (.101,.149,'e7e0d4'),(.128,.123,POLISH)]],ASH,ALLOY,n=22)
    m.cyl((0,h+.125*r,0),.111*r,.032*r,SEAL,ALLOY,n=22,rim=.012*r)
    m.cyl((0,h+.147*r,0),.079*r,.022*r,TOFFEE,ALLOY,n=6)
    if not compact:
        m.cyl((.35*r,h+.048*r,.398*r),.018*r,.068*r,SEAL,TIRE,n=7)
        m.cyl((.35*r,h+.082*r,.398*r),.022*r,.028*r,ASH,ALLOY,n=7)

def wheel(m,k,r,w,side):
    compact=r<.26
    tractor=k in (3,8,11,15,20) and not compact
    half=w*.5
    with m.at(O,SIDE if side>=0 else rz(pi/2)):
        crown=.923 if tractor else .967
        profile=[(-1.021,.532),(-1.033,.679),(-1,.798),(-.922,.885),(-.734,.952),
                 (-.58,crown),(.58,crown),(.734,.952),(.922,.885),(.998,.798),
                 (1.033,.721),(1.029,.61),(1.018,.54)]
        m.lathe(O,[(a*half,b*r) for a,b in profile],'292d30',TIRE,n=32 if compact else 48)
        tread(m,r,w,tractor,compact)
        if side:
            m.cyl((0,-half*.97,0),r*.441,w*.175,GUN,ALLOY,n=18)
        for face in ((1,) if side else S):
            with m.at(O,rx(pi) if face==-1 else I):
                rim(m,k,w,r,compact,tractor)
                if compact:continue
                for ra,ht,rad in ((.831,.979,.009),(.643,1.033,.011)):
                    lip(m,(0,half*ht,0),ra*r,rad*r,'45474a',TIRE,I,42)
                for j in range(32):
                    if j%16 in (0,1,2,13,14,15):continue
                    with m.at(O,j*tau/32.):
                        m.box((0,1.027*half,.739*r),(.025*r,.023*r,.113*r),'383b3f',0,TIRE,rot(.184))
                for a,text in ((0.,'HUNNY'),(pi,'A/T' if tractor or k==1 else 'ROAD')):
                    for j,letter in enumerate(text):
                        with m.at(O,a-(j-(len(text)-1)*.5)*.149):
                            lettering(m,(0,half*1.044,.73*r),letter,.099*r,'646364',TIRE,rx(-pi*.5),weight=.154)
