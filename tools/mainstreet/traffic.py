"""Six civilian silhouettes. +Z noses, cab opening, tires, turn signals
and brake lights match village/passers.gd exactly. A shared hub rotates
around the original wheel node on each side.
"""
from mesh import *

MODELS = (
    ('pollen','옹달샘 경차',1.67,1.56,'df8157'),
    ('cab','별밤 택시',1.91,1.53,'f4b823'),
    ('florist','생화 배송차',1.92,1.96,'6b9f77'),
    ('bus','노선 마을버스',2.22,2.255,'657ca3'),
    ('estate','바캉스 왜건',1.97,1.72,'a86850'),
    ('caravan','지붕 텐트 캠퍼',2.12,2.06,'668e91'),
)
RUB = '31343c'
PANE = '436a81'


def fascia(m,nose,style,c):
    tall = style in ('florist','bus','caravan')
    # Shape the two-tone belt line and lower valance independently.
    m.box((0,.366,0),(1.574,.247,nose*1.845),RUB,.112,RUBBER)
    m.box((0,.664,0),(1.807,.702,nose*2.),c,.187,BODY)
    m.box((0,.799,0),(1.815,.261,nose*2.004),c,.117,BODY)
    m.box((0,.951,0),(1.748,.091,nose*2-.119),IVORY,.043)
    for side in (-1,1):
        with m.at(O,pi if side<0 else 0):
            m.box((0,.431,nose),(1.742,.172,.15),SILVER,.067,STEEL)
            m.box((0,.429,nose+.082),(.478,.169,.05),NAVY,.022,STEEL)
            m.box((0,.429,nose+.117),(.406,.138,.022),CREAM,.01,lod=1)
            for j in range(4):
                m.box(((j-1.5)*.081,.43,nose+.133),(.029,.066,.017),IRON,.003,lod=2)
            for k in (-1,1):
                m.box((k*.654,.428,nose+.067),(.082,.203,.085),RUB,.036,RUBBER,lod=1)
                m.box((k*.791,.75,nose-.059),(.116,.127,.147),HONEY,.046)
    m.box((0,.659,nose+.013),(.778,.243,.069),JET,.031,RUBBER)
    bars=6 if style in ('florist','bus','caravan') else 3
    for i in range(bars):
        y=.662+(i-(bars-1)*.5)*.217/bars
        m.box((0,y,nose+.056),(.709-.056*abs(i-(bars-1)*.5),.087/bars,.035),SILVER,.007,STEEL,lod=1)
    m.cyl((0,.82,nose+.035),.081,.041,BRONZE,BRASS,rx(pi/2),n=6,lod=1)
    m.cyl((0,.82,nose+.059),.053,.017,CREAM,PAINT,rx(pi/2),n=6,lod=2)
    if not tall:
        m.box((0,1.013,nose-.419),(1.407,.061,.649),c,.026,BODY)
        for s in (-1,1):
            for j in range(5):
                m.box((s*.435,1.046,nose-.496-.046*j),(.299,.017,.019),IRON,.008,STEEL,lod=2)
    for s in (-1,1):
        m.cyl((s*.598,.763,nose-.01),.193,.121,IRON,STEEL,rx(pi/2),n=16,rim=.019)
        m.ring((s*.598,.763,nose+.068),.163,.021,SILVER,STEEL,rx(pi/2),n=20,lod=1)
        m.box((s*.641,.77,-nose-.005),(.334,.263,.113),'822837',.049)
        m.box((s*.641,.878,-nose-.058),(.239,.043,.051),IVORY,.012,lod=1)
        m.box((s*.641,.653,-nose-.048),(.244,.023,.047),IRON,.009,STEEL,lod=2)
    m.box((0,.808,-nose-.007),(.446,.061,.061),SILVER,.019,STEEL,lod=1)
    m.box((0,.745,-nose-.003),(.268,.051,.049),JET,.009,RUBBER,lod=2)


def running_gear(m,nose,c):
    for s in (-1,1):
        for j in (-1,1):
            with m.at((.861*s,.345,(nose-.537)*j)):
                m.cyl(O,.346,.239,RUB,RUBBER,rz(pi/2),n=20,rim=.036)
                m.cyl((s*.128,0,0),.242,.026,SILVER,STEEL,rz(pi/2),n=16,rim=.008)
                m.cyl((s*.144,0,0),.199,.023,IRON,STEEL,rz(pi/2),n=16,lod=1)
                m.cyl((s*.156,0,0),.079,.047,IVORY,STEEL,rz(pi/2),n=12,lod=1,rim=.012)
                m.ring((s*.112,0,0),.289,.011,'4f5357',RUBBER,rz(pi/2),n=24,lod=2)
                path=[(.011*s,.392*sin(k*pi/14),.392*cos(k*pi/14)) for k in range(15)]
                m.tube(path,.073,c,BODY,n=8)
                m.tube([(.073*s,.386*sin(k*pi/14),.386*cos(k*pi/14)) for k in range(15)],
                    .019,IVORY,PAINT,n=6,lod=1)
                for k in range(18):
                    a=tau*k/18
                    m.box((s*.102,.306*cos(a),.306*sin(a)),(.026,.032,.063),'505457',0,RUBBER,rx(a+.19),2)
        m.box((s*.915,.501,0),(.071,.102,2*nose-1.836),'516066',.026,STEEL,lod=1)
        m.box((s*.927,.561,0),(.059,.036,2*nose-1.866),SILVER,.014,STEEL,lod=1)


def cabin(m,nose,h,front,back,style,c):
    h0 = h-1.
    mid = (front+back)*.5
    long = front-back
    roof = IVORY if style!='estate' else c
    # The first .91 m of the cab is open for the existing little driver.
    m.box((0,1.+h0*.461,mid-.456),(1.683,h0+.138,long-.912),roof,.105)
    rolled_roof(m,h,mid,long,roof,style)
    m.box((0,h-.041,mid),(1.772,.032,long+.041),SILVER,.014,STEEL,lod=1)
    panes = 3 if style=='bus' else 2 if style in ('caravan','estate') else 1
    if style not in ('florist','caravan'):
        m.box((0,1.+h0*.462,back),(1.434,h0*.811,.051),PANE,.022,DARK_GLASS)
        m.rod((-.313,1.047,back-.036),(.328,1.124,back-.062),.016,IRON,STEEL,lod=2)
        m.box((0,h-.123,back-.015),(.424,.046,.085),'ba3b34',.017,lod=1)
    else:
        for s in (-1,1):
            m.box((s*.391,1.0+h0*.477,back),(.74,h0*.85,.043),CREAM,.016,STEEL)
            m.box((s*.391,1.0+h0*.579,back-.022),(.637,h0*.486,.039),PANE,.016,DARK_GLASS)
            m.box((s*.096,1.0+h0*.217,back-.053),(.108,.043,.061),IRON,.007,STEEL,lod=1)
    for s in (-1,1):
        x = .825*s
        m.rail((x,.944,front+.033),(x,h+.036,front-.123),.111,.133,roof,PAINT,r=.029)
        m.box((.827*s,1.+h0*.469,front-.911),(.122,h0+.126,.083),c,.024,BODY)
        m.box((.848*s,.989,front-.486),(.09,.085,.896),CREAM,.016)
        m.box((.916*s,.856,front-.726),(.048,.074,.22),IRON,.019,STEEL,lod=1)
        m.box((.948*s,.876,front-.725),(.038,.035,.183),SILVER,.012,STEEL,lod=1)
        m.rod((x,1.049,front-.223),(1.016*s,1.176,front-.258),.027,IRON,STEEL)
        m.box((1.013*s,1.177,front-.22),(.198,.169,.141),c,.063,BODY)
        m.box((1.014*s,1.176,front-.294),(.164,.13,.036),SILVER,.014,STEEL,lod=1)
        for j in range(panes):
            step=(long-.981)/panes
            z=back+.087+step*(j+.5)
            m.box((s*.854,1.+h0*.457,z),(.055,h0*.794,step-.088),PANE,.023,DARK_GLASS)
            m.box((s*.863,1.047,z),(.059,.039,step-.064),SILVER,.012,STEEL,lod=1)
        for z in (front-.864,front-.087):
            m.box((s*.906,.782,z),(.019,.336,.019),IRON,.007,STEEL,lod=2)
        m.rod((s*.368,1.044,front+.051),(s*.368+.121,1.112,front+.042),.014,JET,RUBBER,lod=2)
        m.rod((s*.368-.116,1.094,front+.042),(s*.368+.354,1.129,front+.036),.012,JET,RUBBER,lod=2)

def trim(m,nose,h,front,back,style,c):
    mid = (front+back)*.5
    span = front-back
    if style=='cab':
        m.box((0,h+.16,-.13),(.719,.126,.31),IRON,.041,STEEL)
        m.box((0,h+.269,-.13),(.632,.2,.226),GOLD,.064,LAMP)
        for side in (-1,1):
            for j in range(-2,3):
                m.box((j*.092,h+.274,-.13+side*.114),(.053,.074,.012),JET,.004,lod=1)
            for j in range(13):
                m.box((side*.912,.72 if j%2 else .808,(j-6)*.113),(.029,.088,.109),JET,.007,lod=1)
        m.box((0,1.024,back-.235),(1.371,.072,.493),c,.031,BODY)
    elif style=='florist':
        for side in (-1,1):
            with m.at((.884*side,1.419,mid-.466),side*pi/2):
                m.box(O,(span-1.,1.134,.133),CREAM,.057)
                m.box((0,-.418,.062),(span-1.244,.108,.044),c,.019,BODY)
                for j in range(7):
                    a=tau*j/7
                    m.egg((.237*cos(a),.075+.237*sin(a),.092),(.102,.144,.048),
                          c,BODY,rz(a+pi/2),n=8,rings=4,lod=1)
                m.cyl((0,.075,.124),.154,.074,GOLD,BRASS,rx(pi/2),n=14,lod=1,rim=.031)
                for s in (-1,1):
                    m.egg((s*.397,-.161,.093),(.151,.068,.043),MOSS,PAINT,rz(s*.418),n=7,rings=3,lod=1)
    elif style=='bus':
        m.box((0,h-.224,front), (1.33,.3,.135),NAVY,.047)
        m.box((0,h-.228,front+.072),(.964,.19,.022),JET,.009)
        for j in range(8):
            m.cyl(((j-3.5)*.109,h-.226,front+.086),.043,.027,GOLD,LAMP,rx(pi/2),n=8,lod=1)
        m.box((0,h+.189,0),(1.115,.166,1.597),'b5c7c4',.071,STEEL)
        for i in range(9):
            m.box((0,h+.273,(i-4)*.142),(.911,.035,.049),IRON,.016,STEEL,lod=1)
        for s in (-1,1):
            m.box((s*.87,h-.135,mid),(.059,.073,span-.32),HONEY,.014)
            m.box((s*.919,.993,front-1.691),(.099,1.211,.827),CREAM,.042)
            for j in (-1,1):
                m.box((s*.967,1.148,front-1.691+.186*j),(.067,1.289,.329),PANE,.026,DARK_GLASS)
                m.box((s*.992,.744,front-1.691+.185*j),(.038,.091,.296),GOLD,.016,lod=1)
            m.box((s*.925,.392,front-1.691),(.116,.082,.839),SILVER,.018,STEEL,lod=1)
    elif style=='estate':
        for s in (-1,1):
            m.box((s*.576,h+.136,mid),(.082,.127,span*.856),IRON,.035,STEEL)
            m.box((0,h+.167,mid+s*.649),(1.307,.074,.089),IRON,.026,STEEL,lod=1)
        m.box((0,h+.342,mid),(1.166,.313,1.811),IVORY,.134)
        m.box((0,h+.326,mid),(1.178,.071,1.834),JET,.036,RUBBER)
        for s in (-1,1):
            m.box((s*.591,h+.396,mid),(.029,.048,.737),TEAL,.009,lod=1)
            m.box((s*.907,.788,back+.821),(.057,.061,.216),SILVER,.019,STEEL,lod=1)
    elif style=='caravan':
        for s in (-1,1):
            with m.at((.932*s,1.395,-.79),s*pi/2):
                m.box(O,(1.792,1.209,.134),CREAM,.057)
                m.box((0,.169,.065),(1.133,.586,.091),OAK,.038,WOOD)
                m.box((0,.172,.116),(1.021,.456,.047),PANE,.022,DARK_GLASS)
                m.box((0,-.31,.074),(1.646,.123,.063),c,.029,BODY)
                for dx in (-.387,.387):
                    m.box((dx,.164,.147),(.183,.431,.038),'ffd28e',.013,FABRIC,lod=1)
                m.cyl((0,.565,.131),.078,1.896,TEAL,FABRIC,rz(pi/2),n=10,lod=1,rim=.028)
            m.box((s*.716,h+.211,-.273),(.055,.056,2.148),IRON,.017,STEEL)
        m.box((0,h+.23,-.264),(1.262,.272,1.706),TIMBER,.085,FABRIC)
        for j in (-.787,.293):
            m.box((0,h+.243,j),(1.288,.289,.114),WALNUT,.039,FABRIC)
        for j in range(3):
            m.cyl(((j-1)*.319,h+.228,.797),.136,.121,IRON,STEEL,rx(pi/2),n=14,rim=.016,lod=1)
            m.cyl(((j-1)*.319,h+.228,.861),.102,.027,GOLD,LAMP,rx(pi/2),n=12,lod=2)
    else:
        # Separate hatch lip, chrome side vanes and a radio aerial.
        m.box((0,h+.064,back-.063),(1.331,.077,.249),IVORY,.029)
        m.rod((-.481,h+.087,back+.32),(-.524,h+.442,back+.087),.015,IRON,STEEL,n=6,lod=1)
        for s in (-1,1):
            for i in range(3):
                m.box((s*.918,.817,back+.246+.091*i),(.025,.111,.034),SILVER,.011,STEEL,rx(-.33),1)


def rolled_roof(m,h,mid,span,roof,style):
    # Cross sections continue into the drip rail. Keep the same footprint
    # for the roof tent, route sign, roof box and taxi lamp.
    material = BODY if style=='estate' else PAINT
    prev=[]
    for dy,inset,rad,ny in ((-.055,.059,.084,-.8),(-.027,0.,.13,0.),(.018,-.006,.145,.15),
                             (.074,.038,.18,.69),(.111,.156,.214,.96),(.128,.288,.227,1.)):
        ring=[]
        for i,(sx,sz) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
            for j in range(4):
                a=(i+j/3)*pi/2
                x=sx*(.879-inset-rad)+rad*cos(a)
                z=sz*(span*.5+.023-inset-rad)+rad*sin(a)
                n=(cos(a)*(1.-abs(ny)),ny,sin(a)*(1.-abs(ny)))
                ring.append(m.vert((x,h+dy,mid+z),n,roof,material))
        if prev:
            for i in range(len(ring)):m.face((prev[i-1],prev[i],ring[i],ring[i-1]))
        else:m.face(ring)
        prev=ring
    m.face(ring)


def details(m,nose,h,front,back,style,c):
    # The passing vehicles share one draw surface. Only the near tier
    # carries the lamp bezels, wheel studs, panel seals and cargo fittings.
    mid=(front+back)*.5
    span=front-back
    tall=style in ('florist','bus','caravan')
    with m.at(O,lod=1):
        m.box((0,h-.064,front-.109),(1.589,.062,.078),JET,.019,RUBBER)
        m.box((0,1.017,front+.033),(1.593,.042,.053),JET,.017,RUBBER)
        for s in (-1,1):
            m.rail((s*.764,1.006,front+.043),(s*.764,h-.038,front-.115),.038,.052,JET,RUBBER,r=0.)
            m.box((s*.864,h-.083,front-.518),(.058,.065,.797),IRON,.014,STEEL)
            m.box((s*.897,1.018,front-.512),(.029,.029,.817),JET,0,RUBBER)
            m.box((s*.911,.597,0),(.026,.028,2*nose-1.901),IVORY,.009)
            m.box((s*.914,.884,front-.149),(.03,.038,.141),'ffa441',.009,PAINT)
            m.box((s*.83,1.016,back+.067),(.047,.045,.111),SILVER,.012,STEEL)
            m.box((s*.718,.54,-nose+.01),(.19,.047,.044),'b03334',.015)
    with m.at(O,lod=2):
        # A shallow chin, stop bar, heat shield and exhaust.
        m.box((0,.293,nose-.058),(1.37,.093,.128),JET,.033,RUBBER)
        m.box((0,.305,nose+.012),(.884,.029,.037),IRON,.011,STEEL)
        for j in range(-4,5):
            m.box((j*.088,.298,nose+.035),(.042,.028,.031),RUB,0,RUBBER)
        m.box((0,.743,-nose-.006),(.849,.216,.03),JET,.011,RUBBER)
        m.box((0,.745,-nose-.023),(.811,.181,.034),c,.012,BODY)
        m.box((0,.706,-nose-.044),(.39,.025,.029),IRON,0,STEEL)
        for side in (-1,1):
            m.cyl((side*.141,.447,-nose-.138),.013,.013,IRON,STEEL,rx(pi/2),n=6)
        m.cyl((-.55,.278,-nose+.134),.085,.343,IRON,STEEL,rx(pi/2),n=12)
        m.cyl((-.55,.278,-nose-.047),.069,.029,SILVER,STEEL,rx(pi/2),n=14,rim=.009)
        m.cyl((-.55,.278,-nose-.065),.052,.012,JET,RUBBER,rx(pi/2),n=14)
        for s in (-1,1):
            # Keep the centre of each lens free for the animated beams.
            m.ring((s*.598,.763,nose+.084),.137,.012,IRON,STEEL,rx(pi/2),n=18,wire=5)
            m.box((s*.477,.404,nose+.086),(.235,.119,.044),IRON,.018,STEEL)
            m.box((s*.477,.418,nose+.112),(.199,.071,.022),IVORY,.009)
            m.box((s*.97,1.169,front-.146),(.135,.022,.02),HONEY,.006)
            m.box((s*.903,1.039,front-.495),(.034,.028,.819),SILVER,0,STEEL)
            m.box((s*.873,h-.084,mid),(.019,.021,span-.181),JET,0,RUBBER)
            for j in (-1,1):
                m.box((s*.901,.368,(nose-.537)*j-.382),(.144,.263,.032),RUB,.014,RUBBER)
                for i in range(5):
                    a=tau*(i+.5)/5
                    m.cyl((s*1.024,.345+.058*cos(a),(nose-.537)*j+.058*sin(a)),
                          .014,.019,SILVER,STEEL,rz(pi/2),n=6)
        # Filler door on one side and separate rear quarter stampings.
        for r,x,colour,material in ((.091,.907,IRON,STEEL),(.079,.918,c,BODY)):
            m.cyl((x,.854,-nose+.512),r,.019,colour,material,rz(pi/2),n=16)
        if tall:
            for s in (-1,1):
                for j in range(3):
                    m.box((s*.901,.836,-nose+.426+j*.095),(.035,.131,.047),IRON,.011,STEEL,rx(-.232))
            m.box((0,1.028,nose-.089),(1.622,.095,.161),c,.043,BODY)
        if style=='bus':
            for s in (-1,1):
                m.box((s*.483,h+.277,0),(.078,.045,1.309),SILVER,.017,STEEL)
                m.rod((s*.965,1.079,front-.046),(s*.965,h-.293,front-.046),.023,IRON,STEEL,n=6)
                m.rail((s*.827,h-.244,front-.122),(s*1.019,h-.244,front+.142),.052,.071,IRON,STEEL)
                m.box((s*1.025,h-.413,front+.127),(.164,.311,.131),IRON,.045,STEEL)
                m.box((s*1.025,h-.413,front+.056),(.129,.284,.029),SILVER,.013,STEEL)
            for i in range(3):
                m.box(((i-1)*.292,h+.03,front+.031),(.13,.051,.078),HONEY,.019,PAINT)
        elif style in ('florist','caravan'):
            # Hinges and perimeter seals on the split delivery doors.
            for s in (-1,1):
                m.box((s*.026,1.+(h-1)*.477,back-.029),(.021,(h-1)*.837,.023),IRON,0,STEEL)
                for y in (1.189,h-.221):
                    m.box((s*.737,y,back-.049),(.117,.055,.057),IRON,.012,STEEL)
                    m.cyl((s*.768,y,back-.079),.022,.095,SILVER,STEEL,n=8)
            m.box((0,h-.063,back-.039),(.416,.051,.052),'c5392e',.015)
            if style=='florist':
                for j in range(-2,3):
                    m.box((j*.214,h+.129,mid-.329),(.058,.029,span*.504),SILVER,.013,STEEL)
            else:
                for s in (-1,1):
                    m.box((s*.672,h+.178,-.248),(.059,.041,1.933),IRON,.011,STEEL)
        elif style=='estate':
            for s in (-1,1):
                m.box((s*.613,h+.348,mid),(.069,.042,1.221),IRON,.012,STEEL)
                for j in (-1,1):
                    m.box((s*.609,h+.34,mid+j*.43),(.028,.114,.105),SILVER,.008,STEEL)
        else:
            for s in (-1,1):
                m.box((s*.853,.551,0),(.133,.087,1.127),c,.025,BODY)
                m.box((s*.488,1.043,nose-.42),(.024,.027,.582),SILVER,.01,STEEL)
            if style=='cab':
                m.rod((.529,h+.097,back+.467),(.543,h+.397,back+.262),.013,JET,RUBBER,n=6,end=.005)


def models():
    for style,label,nose,h,c in MODELS:
        m = Model(style,label,'traffic')
        front = nose-(.23 if style in ('bus','florist','caravan') else .76)
        back = -nose+(.694 if style=='cab' else .191)
        fascia(m,nose,style,c)
        running_gear(m,nose,c)
        cabin(m,nose,h,front,back,style,c)
        trim(m,nose,h,front,back,style,c)
        details(m,nose,h,front,back,style,c)
        yield m
