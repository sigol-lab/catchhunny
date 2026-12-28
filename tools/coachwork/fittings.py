"""Hardware for joints that exist only at runtime. Mesh coordinates are
the very same joint frames used by jobs/workshop_art.gd and attachment.gd."""
from shapes import *
from equipment import pin,handrail,worklamp,stamp,locker,reel

def hardware():
    meshes={}
    def part(key):
        m=Part(key,key,'fittings')
        meshes[key]=m
        return m

    # The unit length ram profile is symmetric about its local Y axis.
    # scale.x and .z give the real radius, .y follows the two live hardpoints.
    m=part('cylinder')
    profile=[(-.5,.71,GUN),(-.478,.96,ASH),(-.463,1.03,POLISH),
        (-.413,1.03,GUN),(-.408,1.04,INK),(-.393,1.04,INK),(-.379,.978,'7a8389'),
        (-.361,1.,'566375'),(-.32,1.,'414f5e'),(-.29,1.03,TOFFEE),
        (-.259,1.03,TOFFEE),(-.246,1.,'4f6270'),(.304,1.,'4f6270'),
        (.322,1.076,'768087'),(.343,1.076,INK),(.366,1.076,INK),(.37,1.117,'b4c1c9'),
        (.414,1.117,POLISH),(.43,1.094,GUN),(.461,1.094,ASH),(.469,1.,ASH),
        (.488,.99,GUN),(.489,.86,INK),(.495,.786,'211e20'),(.497,.665,TOFFEE)]
    m.lathe(O,profile,'7c8890',ALLOY,n=26)
    # A protected steel hydraulic line, flare nuts, and hose retaining clamps.
    for s in S:
        m.cyl((1.195*s,-.028,0),.101,.701,ASH,ALLOY,n=10)
        for h in (-.36,.269):
            m.cyl((1.132*s,h,0),.175,.454,'5c6a77',ALLOY,SIDE,n=8)
            m.cyl((1.195*s,h,0),.178,.047,TOFFEE,ALLOY,n=6)
    m=part('rod')
    m.lathe(O,[(-.5,.936),(-.472,1.),(.398,1.),(.401,1.073),(.416,1.073),
              (.421,1.022),(.481,1.022),(.5,.919)],'d6dfe3',ALLOY,n=26)
    m=part('jack')
    m.cyl((0,-.197,0),.155,.328,'48515a',ALLOY,n=18,rim=.021)
    m.cyl((0,-.362,0),.143,.075,ASH,ALLOY,n=18,rim=.009)
    m.cyl((0,-.477,0),.285,.102,INK,SEAM,n=20,rim=.029)
    for j in range(8):
        a=tau*j/8
        bolt(m,(.226*cos(a),-.409,.226*sin(a)),.032,I)
    m=part('loaderLinks')
    for s in S:
        x=.857*s
        hose(m,[(x,.11,-.036),(x,.253,-.46),(x,.235,-1.671),
                (x,.186,-3.582),(x,.112,-3.883)],.034)
        m.rail((s*.985,0.,-.353),(s*.985,0.,-3.614),.067,.139,ASH,SHEET)
        for j in range(4):
            z=-.68-j*.817
            m.box((x,.173,z),(.102,.134,.085),ASH,.012,ALLOY)
            bolt(m,(s*1.019,0,z),.053,SIDE)
        for z in (0.,-3.842):pin(m,(s*1.019,0,z),s,.146)
        stamp(m,(s*1.024,.0,-2.721),'L-15',.543,pi*s/2)
    for z in (-.911,-3.437):
        m.cyl((0,.0,z),.088,1.703,GUN,ALLOY,SIDE,n=12)
    m=part('tailboard')
    for s in S:
        m.box((s*1.181,-.627,.138),(.097,1.249,.095),'7c8283',.018,ALLOY)
        for j in range(4):
            bolt(m,(s*1.181,-.179-j*.294,.196),.034,AB)
        m.cyl((s*1.147,-.019,.027),.091,.32,GUN,ALLOY,SIDE,n=16,rim=.016)
    m.box((0,-1.199,.12),(2.414,.133,.054),INK,.013,SEAM)
    chevrons(m,(0,-1.2,.154),2.295,.105,20,colors=(SIGNAL,WARM))
    stamp(m,(0,-.614,.208),'HD-16',.67)
    m=part('chute')
    m.box((0,.081,1.11),(.637,.039,2.171),'988e83',.016,PATINA)
    for s in S:
        m.box((s*.353,.25,1.11),(.091,.04,2.256),POLISH,.015,SHEET)
        for j in range(4):
            m.box((s*.411,.143,.237+j*.51),(.041,.221,.078),GUN,.012,ALLOY)
            bolt(m,(s*.439,.159,.237+j*.51),.024)
    m=part('loggerBase')
    for s in S:
        hose(m,[(.165*s,.137,.022),(.171*s,.363,.344),(.171*s,.344,2.648),
                (.171*s,.402,2.982),(.171*s,.237,3.214)],.027)
        for j in range(4):
            m.box((.17*s,.286,.536+j*.643),(.085,.191,.105),ASH,.016,ALLOY)
            bolt(m,(.246*s,.153,.536+j*.643),.033)
        for z in (.044,3.143):pin(m,(s*.269,.0,z),s,.203)
        stamp(m,(s*.244,.0,1.42),'HUNNY',.836,pi*s/2)
        chevrons(m,(s*.236,-.053,2.517),.654,.244,8,pi*s/2,(SUNSET,INK))
    m=part('loggerTip')
    for s in S:
        handrail(m,[(s*.157,.167,.106),(s*.157,.297,.277),
                    (s*.157,.301,2.453),(s*.157,.143,2.678)],.031)
        m.box((s*.216,0,1.458),(.043,.105,2.121),ASH,.016,SHEET)
        pin(m,(s*.224,.0,2.777),s,.139)
    m=part('powerpack')
    # The diesel service module on the rotating drill carrier. Insulated
    # covers leave room for the mast to slide along the extension rails.
    m.box((0,1.472,.482),(1.432,.132,1.329),GUN,.063,ALLOY)
    m.box((0,1.529,.487),(1.247,.062,1.088),'828e92',.025,STEP)
    for s in S:
        with m.at((s*.735,.918,.471),s*pi/2):
            plaque(m,O,1.221,.989,.065,.107,ASH,ALLOY)
            plaque(m,(0,0,.039),1.173,.946,.049,.087,SEAL,SEAM)
            fins(m,(0,.132,.069),.996,.511,7)
            stamp(m,(0,-.261,.073),'HD-23',.771)
            for j in S:
                bolt(m,(j*.497,-.358,.084),.041,AB)
                bolt(m,(j*.497,.389,.084),.041,AB)
        x=.629*s
        handrail(m,[(x,1.454,.024),(x,1.629,.126),(x,1.629,.911),(x,1.453,1.035)],.027)
        m.cyl((s*.524,1.683,.816),.077,.391,GUN,ALLOY,n=14,rim=.012)
        m.cyl((s*.524,1.86,.816),.081,.06,POLISH,ALLOY,n=14,rim=.008)
        m.cyl((s*.524,1.895,.816),.059,.027,SEAL,SEAM,n=14)
        hose(m,[(s*.561,.744,1.185),(s*.653,.68,1.34),(s*.674,.257,1.37),
                (s*.599,.134,1.024),(s*.473,.193,.875)],.041)
        worklamp(m,(s*.461,1.321,1.192),0)
    locker(m,(0,1.027,1.202),1.063,.348)
    m.box((0,.765,1.204),(1.157,.12,.041),GUN,.011,ALLOY)
    chevrons(m,(0,.767,1.229),1.062,.082,16,colors=(INK,SUNSET))
    m=part('borerGuide')
    for s in S:
        m.box((s*.427,1.703,-.176),(.085,4.339,.053),POLISH,.017,SHEET)
        m.box((s*.528,1.69,-.331),(.048,4.21,.078),GUN,.017,ALLOY)
        for j in range(17):
            m.box((s*.551,-.257+j*.238,-.319),(.025,.064,.176),ASH,.011,ALLOY)
        pin(m,(s*.55,3.93,-.349),s,.123)
    worklamp(m,(.0,3.98,-.136),0)
    m=part('borerHead')
    m.cyl((0,1.98,0),.295,.111,'222931',ALLOY,n=20,rim=.021)
    for s in S:
        hose(m,[(.192*s,1.986,.079),(.354*s,1.861,.294),(.492*s,1.968,.511),
                (.492*s,2.346,.561),(.359*s,2.366,.438)],.036)
        pin(m,(s*.598,2.312,.101),s,.187)
    m.box((0,2.54,.527),(.907,.166,.035),SEAL,.013,SEAM)
    chevrons(m,(0,2.543,.548),.802,.128,10,colors=(SUNSET,INK))
    m=part('craneBase')
    m.box((0,.709,.698),(1.914,.117,1.108),ASH,.053,ALLOY)
    for s in S:
        with m.at((s*1.017,.371,.589),s*pi/2):
            plaque(m,O,1.168,.558,.104,.103,GUN,ALLOY)
            gasket(m,(0,0,.061),1.061,.46,.071,.014,ASH,ALLOY)
            fins(m,(0,.089,.069),.923,.23,4)
            stamp(m,(0,-.127,.085),'HC-50',.657)
        handrail(m,[(s*.863,.726,.213),(s*.863,.869,.317),(s*.863,.869,.989),
                    (s*.863,.741,1.092)],.027)
        hose(m,[(s*.748,.658,-.026),(s*.594,.816,-.094),(s*.454,.795,-.146),
                (s*.377,.676,-.169),(s*.386,.536,-.188)],.031)
        worklamp(m,(s*.731,.597,-.104),pi)
        reel(m,(s*.667,.818,.517),.172,.26,SIDE,GUN)
    plaque(m,(0,.324,1.322),1.714,.196,.052,.056,SEAL,SEAM)
    chevrons(m,(0,.325,1.354),1.63,.132,18,colors=(INK,SUNSET))
    m=part('sheave')
    # Carrier plate around the existing hoist and cable socket.
    m.box((0,.174,2.067),(.093,.036,4.166),ASH,.012,SHEET)
    for s in S:
        m.box((s*.17,.017,2.111),(.028,.112,4.042),ASH,.011,SHEET)
        m.box((s*.197,0.,.079),(.123,.438,.152),GUN,.022,ALLOY)
        pin(m,(s*.238,.006,-.124),s,.176)
        bolt(m,(s*.267,.123,.079),.044)
    m.cyl((0,.194,-.129),.14,.353,GUN,ALLOY,SIDE,22,rim=.021)
    lip(m,(0,.194,-.129),.14,.022,ASH,ALLOY,SIDE,20)
    m=part('pulley')
    # Forged hook and sprung latch, with a pair of cheek plates.
    m.cyl((0,.224,0),.208,.211,GUN,ALLOY,AB,22,rim=.018)
    for s in S:
        with m.at((0,.222,s*.116),0 if s>0 else pi):
            plaque(m,O,.413,.39,.059,.119,'de9226',ALLOY)
            chevrons(m,(0,-.119,.036),.262,.074,6,colors=(INK,SUNSET))
            m.cyl((0,.028,.041),.089,.06,SEAL,SEAM,AB,14,rim=.008)
            bolt(m,(0,.029,.073),.066,AB)
            for j in S:bolt(m,(j*.148,.011,.04),.025,AB)
    m.cyl((0,.019,0),.094,.13,ASH,ALLOY,n=16,rim=.014)
    m.tube([(0,-.025,0),(0,-.088,0),(-.108,-.177,0),(-.123,-.249,0),
            (-.096,-.312,0),(-.022,-.341,0),(.064,-.331,0),(.117,-.279,0),(.139,-.213,0)],
           .041,GUN,ALLOY,10)
    m.rod((.139,-.213,0),(.139,-.154,0),.041,ASH,ALLOY,n=10,end=.009)
    m.rail((0,-.088,0),(.135,-.201,0),.027,.038,ASH,ALLOY,r=.009)
    m=part('magnetHousing')
    m.cyl((0,.056,0),.409,.092,GUN,ALLOY,n=26,rim=.038)
    for i in range(12):
        with m.at(O,i*tau/12):
            m.box((0,-.07,.512),(.084,.293,.036),GUN,.017,ALLOY)
            bolt(m,(0,.078,.44),.039,I)
    lip(m,(0,-.182,0),.512,.023,SUNSET,STRIP,I,28)
    m=part('hopper')
    m.box((0,.008,0),(1.523,.037,1.541),'989792',.017,PATINA)
    for j in range(5):
        m.box(((j-2)*.311,.029,0),(.043,.017,1.476),GUN,.006,ALLOY)
    m.box((0,-.084,.782),(1.832,.189,.062),SEAL,.018,SEAM)
    chevrons(m,(0,-.079,.817),1.748,.131,16,colors=(SIGNAL,WARM))
    for s in S:
        m.box((s*.83,.594,.0),(.173,.064,1.579),GUN,.016,ALLOY)
        pin(m,(s*.918,.037,.081),s,.108)
        with m.at((s*.914,.336,0),s*pi/2):
            plaque(m,O,1.286,.384,.063,.092,'b78039',ALLOY)
            gasket(m,(0,0,.034),1.181,.274,.046,.012,'dda63c',ALLOY)
            chevrons(m,(0,0,.042),1.022,.183,10,colors=(INK,SUNSET))
        for j in (-1,0,1):
            bolt(m,(s*.928,.053,j*.55),.031)
    # The binding still activates the amber centre by material_override.
    m=part('beaconBase')
    m.lathe(O,[(-.108,.121),(-.101,.166),(-.067,.161),(-.045,.137),(-.026,.136)],INK,SEAM,n=22)
    for y in (-.056,.014,.066,.124):
        lip(m,(0,y,0),.135-(y+.04)*.084,.008,ASH if y<0 else 'd19334',ALLOY,I,20)
    m.cyl((0,.137,0),.114,.021,'d88932',ALLOY,n=18,rim=.01)
    for j in range(4):
        with m.at(O,pi/2*j):
            m.rod((0,-.051,.141),(0,.13,.115),.008,ASH,ALLOY,6)
    m=part('beaconLens')
    m.lathe(O,[(-.048,.134),(-.029,.137),(.103,.117),(.123,.11),(.144,.08),(.15,.028)],
            SUNSET,STRIP,n=24)
    return meshes
