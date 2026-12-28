"""Daily life in the valley. Parent props on the same joints on both clients.
The high tier adds stitching, ribs and the small hardware on the work bags.
"""
from mesh import *


def canopy(index, tint, label, count, size):
    m = Model('rain_parasol_'+str(index),label,'neighbours')
    # Origin at the mitten, shade over the head, shaft on the outside.
    hub = Vector((.54,1.78,-.22))
    m.rod((.0,-.10,.0),hub,.018,IRON,STEEL)
    m.rod(hub,hub+(.03*X+.115*Y),.033,BRONZE,BRASS)
    m.egg(hub,(.092,.052,.092),GOLD,BRASS)
    m.tube([(.10*cos(t)-.10,-.105-.091*sin(t),.0) for t in [pi*i/12 for i in range(13)]],.035,WALNUT,WOOD,8,1)
    m.cyl((-.189,-.064,0),.035,.09,BRONZE,BRASS,n=8,lod=1)
    for j in range(count):
        def anchor(u,r):
            t = (j+u)*tau/count
            scallop = sin(u*pi)
            v = size*r*(1.-.019*scallop)
            y = -.365*r**1.94+.052*scallop*r-.022*r
            return hub+Vector((v*cos(t),y,v*sin(t)))
        paint = tint if j%2==0 else ('fff1d3' if index!=2 else '92dcd5')
        steps = (.024,.22,.51,.77,1.)
        for k in range(4):
            a,b = k/4,(k+1)/4
            for lo,hi in zip(steps,steps[1:]):
                m.sheet([anchor(a,lo),anchor(b,lo),anchor(b,hi),anchor(a,hi)],tone(paint,1.-lo*.092),FABRIC,normal=Y+circle((j+b)*tau/count)*lo*.8)
            m.rod(anchor(a,1),anchor(b,1),.010,CREAM,FABRIC,6,1)
            if not k:
                for lo,hi in zip(steps,steps[1:]):
                    m.rod(anchor(0,lo)-Y*.017,anchor(0,hi)-Y*.017,.009,BRONZE,STEEL,5,1)
                m.rod(anchor(0,.53)-Y*.01,hub*.75,.011,SILVER,STEEL,5,2)
                m.bead(anchor(0,1),.025,GOLD,BRASS,1)
            if k==1 and j%2==0:
                point = anchor(.5,.8)
                m.egg(point,(.056,.032,.055),CREAM,PAINT,lod=2)
    return m


def parcel(index, label):
    m = Model('day_bag_'+str(index),label,'neighbours')
    if index==0:  # leather work bag
        m.box((0,-.225,0),(.43,.32,.235),WALNUT,.041,WOOD)
        m.box((0,-.152,0),(.441,.157,.251),TIMBER,.035,FABRIC,0,0)
        for s in (-1,1):
            m.box((s*.143,-.205,.134),(.052,.227,.017),BARK,.005,FABRIC,0,1)
            m.box((s*.143,-.22,.149),(.067,.053,.016),GOLD,.005,BRASS,0,1)
            for j in range(11):
                m.box(((j-5)*.034,-.173,s*.127),(.021,.006,.005),'ffd698',.0,FABRIC,lod=2)
    elif index==1:  # shopping basket
        m.cyl((0,-.226,0),.173,.246,TIMBER,WOOD,n=16,rim=.014,top=.234)
        for j in range(6):
            m.ring((0,-.111-.039*j,0),.229-.0096*j,.012,CREAM if j in [1,4] else OAK,WOOD,n=16,lod=1)
        for i,c in enumerate([RUST,GOLD,BERRY]):
            p = circle(i*tau/3)*.123-Y*.09
            m.egg(p,(.091,.085,.091),c)
            m.rod(p+Y*.065,p+Y*.113,.007,BARK,WOOD,lod=2)
            m.egg(p+Y*.104+X*.026,(.047,.014,.019),LIME,LEAF,rz(.38),lod=1)
    else:
        m.box((0,-.201,0),(.498,.287,.22),'3c918e',.044,STEEL)
        m.box((0,-.112,0),(.517,.109,.234),IVORY,.041,PAINT)
        for s in [-1,1]:
            m.box((0,-.221,s*.114),(.142,.049,.015),GOLD,.007,BRASS,lod=1)
            m.box((s*.194,-.154,.121),(.036,.112,.018),SILVER,.007,STEEL,lod=2)
    m.tube([(.137*cos(t),-.088+.147*sin(t),0.) for t in [pi*i/10 for i in range(11)]],.023,BARK,WOOD,8)
    return m


def perch():
    m = Model('stone_perch','고양이 낮잠 담장','neighbours')
    m.box((0,-.092,0),(1.53,.151,.654),'897a6e',.054,STONE)
    for j in range(3):
        m.box(((j-1)*.498,-.031,0),(.49,.053,.707),['d4c3a9','dcc4a7','d6b99a'][j],.019,STONE)
    for s in (-1,1):
        m.rail((s*.504,-.158,.257),(s*.504,-.441,.046),.085,.096,TIMBER,WOOD,1)
        m.box((s*.515,-.267,0),(.101,.258,.154),BARK,.022,WOOD,0,1)
        m.bead((.53*s,-.11,.312),.038,SILVER,STEEL,2)
    return m


def textile(k,color,width,drop):
    m=Model('yard_linen_'+str(k),['연둣빛 빨래','목욕 수건','꽃무늬 보자기'][k],'neighbours')
    # Local y=0 is the peg line. Wind weight is carried by the second UV.
    for side in [1,-1]:
        bottom = -drop if side==1 else -.21
        for i in range(8):
            u = i/8
            for j in range(7):
                v = j/7
                shade = color if (j!=5 or k==2) else CREAM
                if k==2 and (i//2+j//2)%2==0: shade='f59780'
                face=[]
                for x,y in [(u,v),(u+.125,v),(u+.125,v+1/7),(u,v+1/7)]:
                    z = side*(.031+.062*y)+.026*sin(x*tau*2.5)*(.48+y)
                    p = ((x-.5)*width,bottom*y-.03*sin(x*pi),z)
                    face.append(m.vert(p,(-cos(x*tau*2.5)*.34*side,.018,side),shade,FABRIC,.101*y))
                m.face(face)
    for s in (-1,1):
        m.box((s*width*.377,.017,.007),(.042,.163,.047),OAK,.01,WOOD,rz(s*.081),1)
        m.rod((s*width*.377,.035,.027),(s*width*.377,.035,.044),.016,IRON,STEEL,6,2)
    return m


def bracket():
    m=Model('porch_bracket','가게 앞 점등 간판','neighbours')
    m.rail((0,0,-.38),(0,0,.127),.067,.056,IRON,STEEL)
    for x in [-.297,.297]:
        m.rod((x,-.034,0),(x,-.183,0),.016,IRON,STEEL)
        m.ring((x,-.081,.014),.035,.011,GOLD,BRASS,rx(pi*.5),12,2)
    m.box((0,0,0),(.967,.077,.094),BRONZE,.018,STEEL,0,1)
    m.box((0,-.376,0),(.939,.467,.131),BARK,.057,WOOD)
    m.box((0,-.376,.056),(.879,.402,.091),GOLD,.042,BRASS,0,1)
    m.box((0,-.376,.095),(.823,.347,.054),NAVY,.033,PAINT)
    for s in [-1,1]:
        for y in [-.22,-.51]:
            m.bead((s*.428,y,.106),.021,CREAM,BRASS,2)
    return m

def wings(index,c,label):
    # A paired surface pack. Materials tagged for wing beats flex about
    # the local spine and roll with the flight path.
    m = Model('sky_dancer_'+str(index),label,'neighbours')
    bird=index==0
    if bird:
        m.egg((0,0,0),(.089,.082,.243),NAVY,n=9,rings=4)
        m.egg((0,-.034,.061),(.08,.057,.152),IVORY,n=10,rings=4,lod=1)
        m.rod((0,.021,.198),(0,.042,.307),.041,OAK,PAINT,end=.006)
        for side in [-1,1]:
            m.sheet([(0,0,-.127),(side*.116,0,-.414),(side*.04,0,-.144)],NAVY)
            m.bead((.043*side,.054,.162),.012,JET,lod=1)
    else:
        m.egg(O,(.017,.016,.073),WALNUT,n=8,rings=4)
        for side in [-1,1]:
            m.rod((0,.007,.058),(.044*side,.059,.102),.003,WALNUT,n=5,lod=1)
    for s in [-1,1]:
        if bird:
            mesh=[(.042,.119),(.209,.178),(.444,.103),(.64,-.103),(.355,-.05),(.172,-.113),(.042,-.13)]
            mid=Vector((.197,.024,.046))
        else:
            mesh=[(.006,.046),(.081,.119),(.126,.104),(.12,.043),(.077,.01),(.109,-.062),(.074,-.1),(.022,-.081),(.009,-.036)]
            mid=Vector((.048,0,.009))
        def vertex(point,ink):
            u,v,w=point
            return m.vert((u*s,v,w),(.0,1.,-.045),ink,PAINT,-.048 if bird else -.067)
        for j,(x,z) in enumerate(mesh):
            a=Vector((x,.063*x,z))
            x2,z2=mesh[(j+1)%len(mesh)]
            b=Vector((x2,.063*x2,z2))
            ratio=.823 if bird else .81
            a1,b1=mid.lerp(a,ratio),mid.lerp(b,ratio)
            m.face([vertex(mid,c),vertex(a1,c),vertex(b1,c)])
            m.face([vertex(a1,NAVY),vertex(b1,NAVY),vertex(b,NAVY),vertex(a,NAVY)])
            if not bird and j in (1,2,5,6):
                q=(a1+b1+mid)/3
                m.face([vertex(q+v+Y*.001,CREAM) for v in [X*.009,-X*.006-Z*.01,-X*.006+Z*.01]],1)
    return m


def wreath():
    m=Model('ribbon_wreath','겨울 현관 리스','neighbours')
    m.ring(O,.338,.062,PINE,LEAF,rx(pi*.5),24,0,7)
    for j in range(22):
        r=tau*j/22
        p=Vector((cos(r)*.343,sin(r)*.343,.025))
        m.egg(p,(.069,.141,.076),SPRUCE if j%2 else FERN,LEAF,rz(r+.461),8,4,1)
        if not j%2: m.bead(p+Z*.084,.034,GOLD if j%4 else BERRY,BRASS,2)
    for s in [-1,1]:
        m.egg((.084*s,-.247,.107),(.129,.078,.05),BERRY,FABRIC,rz(.337*s))
        m.rail((0,-.24,.075),(s*.081,-.507,.071),.091,.039,BERRY,FABRIC)
    m.bead((0,-.246,.139),.062,GOLD,0)
    return m


def lantern():
    m=Model('paper_lantern','저녁 장터 등갓','neighbours')
    m.egg(O,(.185,.239,.185),'ffb45d',LAMP,n=14,rings=8)
    m.cyl((0,.229,0),.078,.094,BRONZE,BRASS,n=12)
    m.cyl((0,-.235,0),.076,.073,BARK,WOOD,n=10)
    for y in [-.169,-.093,0,.093,.169]:
        m.ring((0,y,0),.188*sqrt(1-(y/.24)**2),.009,BRONZE,STEEL,n=16,lod=1)
    for x in [-.024,0,.024]:
        m.rod((x*.39,-.21,.0),(x,-.405,.023),.012,BERRY,FABRIC,6,1)
    m.rod((0,.215,.0),(0,.474,.0),.013,BARK,STEEL,5,2)
    return m


def models():
    yield canopy(0,'e76355','딸기 줄무늬 우산',10,1.12)
    yield canopy(1,'4986b3','소나기 우산',12,1.19)
    yield canopy(2,'3c987d','나뭇잎 우산',8,1.14)
    for i,label in enumerate(['출근 서류 가방','과일 장바구니','보온 도시락']):
        yield parcel(i,label)
    yield perch()
    yield textile(0,'aace91',.68,.612)
    yield textile(1,'6ea7ca',.449,.76)
    yield textile(2,'efb592',.726,.698)
    yield bracket()
    yield wings(0,'475677','강변 제비')
    yield wings(1,'ffa43b','유채밭 나비')
    yield wreath()
    yield lantern()
