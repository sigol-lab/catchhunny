"""Flowering plants. Each silhouette includes stems, leaf blades and calyxes."""
from mesh import *
from trees import leaf, petals, spray

def stalk(m,p,h,head,kind):
    axis = m.rng.uniform(0,tau)
    d = circle(axis)
    off = .103 if kind in ('iris','aster','poppy') else .056
    end = p + Y*h+d*off
    m.rod(p,end,.008+h*.013,SPRUCE,LEAF,n=6,lod=1,end=.007)
    for i in range(4):
        a = p.lerp(end,.086+i*.135)
        direct = circle(axis+i*2.34)
        b = a+direct*h*.259+Y*h*(.42 if kind in ('iris','tulip') else .182)
        leaf(m,a,b,h*.077,[MOSS,FERN,'89b23f','66a74f'][i],direct+Y,1)
    normal = (Y+d*.672).normalized()
    if kind=='tulip':
        m.egg(end,(.071,.105,.071),head,FLOWER,rz(.089),8,5,0,gradient=.3)
        for j in range(5):
            v = circle(axis+j*1.25664)
            leaf(m,end-Y*.062,end+Y*.125+v*.053,.061,tone(head,1.+.084*sin(j)),v,1,True,.221)
    elif kind in ('lupine','lavender'):
        for k in range(7):
            v = end-Y*(k*.036)
            m.egg(v,(.029+.003*k,.048,.034+.002*k),tone(head,1.168-k*.038),FLOWER,n=6,rings=3,lod=0 if k in (0,3,6) else 1)
            m.bead(v+circle(k*2.4)*.031,.027,'d8c2fc' if kind=='lavender' else 'ffb0ad',FLOWER,2,5)
    elif kind=='wheat':
        m.egg(end,(.037,.132,.031),head,FLOWER,rz(.23),7,4)
        for k in range(6):
            v = end-Y*.11+Y*(.036*k)
            leaf(m,v,v+Y*.104+d*((-1)**k)*.073,.024,'fcd36b',Z,1)
    elif kind=='iris':
        for k in range(3):
            v = circle(axis+k*2.094)
            leaf(m,end,end+v*.129-Y*.066,.058,head,Y,0,True,.53)
            leaf(m,end,end+v*.041+Y*.153,.054,tone(head,1.26),v,1,True,.182)
        m.bead(end,.043,HONEY,FLOWER,1)
    elif kind=='rose':
        m.egg(end,(.094,.099,.102),tone(head,.753),FLOWER,n=8,rings=4)
        for i in range(9):
            v = circle(axis+i*2.39996)
            leaf(m,end-Y*.064,end+v*(.108-i*.008)+Y*(.041+.011*i),.083,tone(head,1.229-i*.039),v+Y*.29,1,True,.212)
    elif kind=='sunflower':
        m.cyl(end,.176,.11,'8e492f',FLOWER,rx(pi/2),19,rim=.032)
        for k in range(21):
            v = rot(tau*k/21,'Z')@X
            leaf(m,end+v*.091,end+v*(.297+.025*sin(k)),.052,head,Z,0,True,.068)
        for i in range(32):
            v = rz(i*2.4)@X*.022*sqrt(i)
            m.bead(end+v+Z*.058,.015,'ad662d' if i%2 else '6f4126',FLOWER,2,5)
    else:
        r = .123 if kind=='poppy' else .086 if kind=='aster' else .084
        m.egg(end,(r*.8,r*.415,r*.774),head,FLOWER,n=6,rings=3)
        petals(m,end,r,head,normal,6 if kind=='poppy' else 9,1)
        m.bead(end+normal*r*.371,r*.277,JET if kind=='poppy' else HONEY,FLOWER,2,5)

def meadow(name,label,n,h,tints):
    m = Model(name,label,'garden')
    for j in range(n):
        pos = circle(2.4*j)*.132*sqrt(j)
        height = m.rng.uniform(.713,1.047)*h
        stalk(m,pos,height,m.rng.choice(tints),name)
        if j%2==0:
            spray(m,pos,Y,.174,MOSS,1)
    return m

def pot(m,r,h,tint):
    m.lathe(O,[(0,r*.664),(.074*h,r*.697),(.776*h,r*.925),
              (.809*h,r),(.963*h,r),(h,r*.96)],tint,PAINT,n=18)
    m.ring(Y*h*.856,r*.992,r*.041,CREAM,PAINT,lod=1)
    m.cyl(Y*h,r*.86,.031,'704e35',STONE,n=18)

def beds(key,label,kind):
    m = Model(key,label,'garden')
    if key=='copper_basket':
        m.lathe(O,[(0,.821),(.06,.89),(.29,.923),(.313,.96),(.398,.978),(.416,.921)],'dc9b65',STONE,n=28)
        m.ring(Y*.302,.946,.051,IVORY,STONE,n=28)
        m.cyl(Y*.416,.857,.031,'574437',STONE,n=26)
        places = [circle(j*tau/11)*.676 for j in range(11)]+[circle(j*tau/6)*.336 for j in range(6)]+[O]
    else:
        m.box((0,.23,0),(1.945,.382,.887),TIMBER,.039,WOOD)
        m.box((0,.423,0),(1.763,.079,.732),BARK,.021,STONE,lod=1)
        for side in (-1,1):
            for j in range(3):
                m.box((0,.099+j*.126,.442*side),(1.92,.113,.047),[TIMBER,OAK,'c28b5b'][j],.014,WOOD,lod=1)
            for v in (-1,1):
                m.box((side*.85,.226,v*.459),(.112,.389,.057),IRON,.013,STEEL,lod=1)
                for s in (-1,1):
                    m.bead((side*.85,.224+s*.117,v*.489),.027,GOLD,BRASS,2,6)
        places = [Vector((.213*(j-3.5),0,v*.158)) for v in (-1,1) for j in range(8)]
    for i,p in enumerate(places):
        head = ([BERRY,'ff9b49','ffbb3b','ff7566',IVORY] if kind=='tulip' else ['fff2b7','fffdf0','f68577'])[i% (5 if kind=='tulip' else 3)]
        stalk(m,p+Y*.42,.292+.113*abs(sin(i*2.472)),head,kind)
        for j in range(4):
            v = circle(i+j*1.57)
            leaf(m,p+Y*.42,p+Y*.658+v*.134,.067,SPRUCE,v+Y,0,bend=.236)
    return m

def bush(name,label,n,tint,flowers):
    m = Model(name,label,'garden')
    for i in range(n):
        p = Vector(((i-(n-1)*.5)*.391,.354+.102*cos(4*i),.119*sin(5*i)))
        m.egg(p,(.427,.436,.387),tone(tint,1.-.1*sin(i)),LEAF,n=9,rings=6,bumps=.152,gradient=.29)
        for k in range(24):
            theta = 2.4*k
            up = k*.045-.15
            d = circle(theta)*sqrt(1.-up**2)+Y*up
            here = p+d*.358
            spray(m,here,d,.176,tone(tint,1.227),1)
            if flowers and k%5==1:
                m.egg(here+d*.034,(.141,.126,.127),flowers,FLOWER,n=7,rings=4,lod=1,bumps=.216)
                for v in range(4):
                    petals(m,here+d*.142+circle(v*1.571)*.073,.073,tone(flowers,1.163),d,5)
    return m

def models():
    yield beds('rail_bed','세 줄 목재 튤립 상자','tulip')
    yield beds('copper_basket','테라코타 데이지 원형 화단','aster')
    yield meadow('lavender','라벤더',13,.62,['ac82d7','9871bb'])
    yield meadow('lupine','층층이 루핀',7,.79,['b55491','e4819e'])
    yield meadow('wheat','황금 이삭',15,.523,['dd9934','f0ac38'])
    yield meadow('aster','쑥부쟁이',8,.379,['8266ac','cd96da'])
    yield meadow('poppy','개양귀비',7,.533,['e24b31','fb8762'])
    yield meadow('iris','꽃창포',6,.608,['69459c','ae9ee6'])
    yield meadow('sunflower','해바라기',1,1.086,['ffb921'])
    yield meadow('rose','찔레 덤불',6,.51,['c52634','e83a54'])
    yield bush('hydrangea','수국',2,'387554','877ed4')
    yield bush('privet','쥐똥나무 생울타리',4,'558036',None)
    yield bush('azalea','철쭉 둔덕',3,'617534','f47391')
    m = Model('fern','고사리 군락','garden')
    for j in range(12):
        axis = circle(j*2.4)
        w = axis.cross(Y)
        t = .91+.24*sin(j*2.145)
        stem = [axis*.075*k*t+Y*(.43*sin(k*.302)+.047*k)*t for k in range(8)]
        m.tube(stem,.012,'4d853e',LEAF,5)
        for k in range(2,8):
            for s in (-1,1):
                a = stem[k]
                leaf(m,a,a+axis*.131+s*w*(.27-.023*k)+Y*.041,.046,lerp(MOSS,LIME,k/9),Y+axis,0)
    yield m
    m = Model('rush','갈대와 부들','garden')
    for i in range(13):
        d = circle(i*2.39996)
        p = d*sqrt(i)*.111
        top = p+Y*(.506+.314*abs(cos(i)))+d*.071
        m.rod(p,top,.014,FERN,LEAF,n=5)
        if i%2==0:
            m.egg(top,(.046,.18,.041),'925136',FLOWER,n=7,rings=5)
        for j in range(4):
            v = circle(i+j*1.569)
            leaf(m,p,p+Y*(.403+.131*j)+v*.24,.051,LIME if j%2 else FERN,v,1,bend=.196)
    yield m
    m = Model('morels','점박이 버섯','garden')
    for j in range(5):
        p = circle(2.4*j)*sqrt(j)*.235
        h = .331-.029*j
        with m.at(p,rz(sin(j)*.26)):
            m.cyl(Y*h*.45,h*.242,h,IVORY,PAINT,n=8,top=.052)
            m.egg(Y*h,(h*.695,h*.398,h*.695),RUST,PAINT,n=10,rings=5)
            for i in range(7):
                m.bead(Y*h*1.314+circle(i*.8976)*h*.398,.026,IVORY,lod=1,n=5)
    yield m
    m = Model('urn','쌍손잡이 장미 화병','garden')
    pot(m,.346,.461,'bd5f41')
    for s in (-1,1):
        m.ring((.35*s,.326,0),.084,.033,OAK,PAINT,rx(pi/2),14,1)
    for i in range(8):
        stalk(m,circle(i*2.4)*sqrt(i)*.093+Y*.467,.436+.144*cos(i),[BERRY,PINK,'ff866c'][i%3],'rose')
    yield m
    m = Model('topiary','월계수 화분','garden')
    pot(m,.288,.392,'477d82')
    m.cyl((0,.69,0),.044,.708,BARK,WOOD,n=8)
    for k in range(2):
        p = Y*(1.027+k*.46)
        r = .32-.071*k
        m.egg(p,(r,r,r),'537e37',LEAF,n=10,rings=6,bumps=.07,gradient=.25)
        for j in range(53):
            a = j/27.-.95
            d = circle(j*2.4)*sqrt(1.-a*a)+Y*a
            spray(m,p+d*r*.83,d,.105,'7aaa36',1)
    yield m
    m = Model('trailing_ivy','늘어지는 담쟁이 바구니','garden')
    pot(m,.325,.296,'9e5632')
    for j in range(3):
        m.rod(circle(j*2.094)*.3+Y*.248,Y*.927,.014,BRONZE,BRASS)
    m.ring(Y*.962,.059,.014,BRONZE,BRASS,rx(pi/2),12)
    for i in range(12):
        v = circle(i*2.4)
        p = Y*.328+v*.178
        stem = [p,p+v*.208+Y*.061,p+v*.266-Y*.086,p+v*.233-Y*(.282+.166*sin(i))]
        m.tube(stem,.014,SPRUCE,LEAF,5)
        for k in range(7):
            a = stem[1].lerp(stem[-1],k/7)
            leaf(m,a,a+v*.101+v.cross(Y)*.086*(-1)**k-Y*.121,.088,tone(FERN,.8+.05*k),v,0)
    yield m
    m = Model('lotus','수련과 연잎','garden')
    for j in range(5):
        p = circle(j*2.4)*.291*sqrt(j)
        m.egg(p,(.277,.019,.242),lerp(FERN,MOSS,j/6.),LEAF,n=13,rings=4)
        for k in range(5):
            leaf(m,p+Y*.016,p+circle(k*1.25664)*.24+Y*.014,.027,MOSS,Y,2,bend=.02)
        if j%2==0:
            petals(m,p+Y*.028,.188,'ff9fbd',count=10,lod=0)
            petals(m,p+Y*.058,.118,'ffe6df',count=8,lod=1)
    yield m
    yield verge('wood_sorrel','괭이밥과 데이지',True)
    yield verge('meadow_fescue','이삭이 핀 들풀',False)


def verge(key,label,flowers):
    """A soft, low ground cover. The town hides whole clumps under new
    paving and decks, including the leaves on the adjacent render tile."""
    from trees import blade, blossom
    m = Model(key,label,'garden')
    rng=m.rng
    for j in range(9):
        d=circle(j*2.39996)
        p=d*(.169*sqrt(j))-Y*.021
        for k in range(9):
            sprig=circle(k*2.274+j*.16)
            h=rng.uniform(.065,.194)*(.7 if flowers else 1.16)
            base=p+sprig*rng.uniform(.001,.092)
            v=sprig*(.041+.74*h)+Y*h
            hue=lerp('528043','b7cf60',rng.uniform(.04,.818))
            blade(m,base,v,sprig+Y*.73,.009+rng.random()*.019,hue,0 if k==0 else 1 if k%2 else 2)
        if flowers:
            for k in range(3):
                origin=p+Y*.127+circle(k*2.094)*.034
                for t in range(3):
                    axis=circle(k+2.094*t)
                    blade(m,origin,axis*.074+Y*.017,Y,.044,'74af50',2)
            if j%2==0 or j==3:
                pupil=p+Y*(.184+.078*cos(j*2.365))+d*.046
                m.rod(p,pupil,.006,MOSS,LEAF,n=4,lod=1)
                blossom(m,pupil,Y+d*.934,.067,CREAM if j%3 else HONEY,1)
        elif j%3!=1:
            mid=p+Y*(.191+.087*cos(j))+d*.021
            end=mid+d*.123+Y*.073
            m.tube([p,mid,end],[.006,.004,.002],FERN,LEAF,4,2)
            for i in range(6):
                off=(end-mid)*.277+Y*.019
                blade(m,mid.lerp(end,i/6),off+d.cross(Y)*(-1)**i*.029,Y+d,.012,
                      'c7b25a' if i%2 else 'f9d47f',2)
    return m
