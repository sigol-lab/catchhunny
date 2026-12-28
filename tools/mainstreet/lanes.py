"""Street furniture. The road inserts sit inside the original paving and
the larger pieces are replacements for the existing rails and pump islands.
"""
from mesh import *


def forecourt(m):
    # The lowest strakes tuck between the existing ceiling lights. No
    # change to the five-metre approach, hanging signs or pump islands.
    m.box((0,.104,0),(12.432,.043,9.932),'e3e2ce',.019,STEEL,lod=1)
    for i in range(-12,13):
        m.box((i*.485,.081,0),(.019,.021,9.887),'938779',0,STEEL,lod=2)
    for side in (-1,1):
        m.box((6.274*side,.095,0),(.132,.068,9.889),BRONZE,.009,STEEL,lod=1)
        m.box((0,.095,side*5.008),(12.538,.052,.129),BRONZE,.009,STEEL,lod=1)
        m.box((0,.211,side*5.201),(12.74,.072,.043),'a17d61',.009,STEEL,lod=1)
        m.box((side*6.439,.211,0),(.043,.072,10.253),'a17d61',.009,STEEL,lod=1)
        m.box((0,1.112,side*5.246),(12.85,.049,.06),'f4b85b',.011,BRASS,lod=1)
        m.box((side*6.548,1.109,0),(.062,.051,10.357),'f4b85b',.011,BRASS,lod=1)
        # Folded returns between adjacent painted panels.
        for j in range(-4,5):
            m.box((6.554*side,.874,j*1.087),(.021,.385,.019),'853d34',0,STEEL,lod=2)
            x=j*1.298
            if abs(x)>1.94:
                m.box((x,.881,side*5.256),(.019,.398,.019),'8a3f33',0,STEEL,lod=2)
        for j in range(7):
            m.box((6.556*side,.853,(j-3)*.601),(.051,.302,.257),GOLD,.018,BRASS,
                  rx(-side*.323),1)
        for end in (-1,1):
            # Power feed bends round to the edge of the light tray.
            z=side*3.13
            m.tube([(0,.061,z),(end*1.874,.061,z),(end*1.938,.061,z-.032*side),
                    (end*2.017,.061,z-.117*side),(end*2.137,.061,z-.16*side),
                    (end*2.894,.061,z-.16*side)],.028,'6a7479',STEEL,7,1)
            m.box((end*1.143,.046,z),(.284,.099,.208),'70767a',.018,ZINC,lod=1)
            for i in (-1,1):
                m.cyl((end*1.143+i*.079,-.006,z),.023,.017,IRON,STEEL,n=6,lod=2)
        # Rain hoods and louvres, visible from above a boom or from the hill.
        with m.at((side*3.841,1.197,side*2.679),0 if side>0 else pi):
            m.box((0,.107,0),(1.679,.172,1.318),'7a8682',.048,STEEL,lod=1)
            m.box((0,.255,0),(1.478,.254,1.111),'ddd6bf',.029,ZINC,lod=1)
            m.box((0,.404,0),(1.628,.091,1.241),'bdc6bd',.032,ZINC,lod=1)
            for s in (-1,1):
                m.box((0,.274,s*.558),(1.203,.136,.016),'4e605c',0,STEEL,lod=1)
                for j in range(9):
                    m.box(((j-4)*.129,.286,s*.575),(.031,.156,.061),'9ba7a3',0,STEEL,lod=2)
    for i in range(-6,7):
        m.box((i*.936,1.208,0),(.041,.057,10.114),'999482',0,STEEL,lod=2)


def models():
    m = Model('iron_cover','벌집 무늬 맨홀','lanes')
    m.cyl((0,.002,0),.413,.012,'4a4945',STEEL,n=28,rim=.003)
    m.cyl((0,.009,0),.344,.006,'615950',STEEL,n=28,lod=1)
    m.ring((0,.01,0),.367,.006,'282d30',RUBBER,n=28,lod=1)
    for n in range(6):
        with m.at(O,tau*n/6,2):
            m.cyl((0,.014,.316),.018,.007,BRONZE,BRASS,n=6)
            m.box((0,.013,.228),(.224,.008,.015),'9a8875',0,STEEL)
            m.box((0,.014,.121),(.128,.009,.012),'ac9071',0,STEEL)
            m.box((.085,.014,.151),(.014,.009,.084),'ac9071',0,STEEL,-pi/6)
    m.cyl((0,.013,0),.064,.009,BRONZE,BRASS,n=6,lod=1)
    yield m

    m = Model('storm_drain','주철 빗물받이','lanes')
    m.box((0,.003,0),(.362,.012,.86),IRON,.004,STEEL)
    m.box((0,.01,0),(.296,.005,.792),JET,0,RUBBER,lod=1)
    for i in range(12):
        m.box((0,.013,(i-5.5)*.066),(.302,.006,.025),'778384',0,STEEL,lod=2)
    m.box((0,.014,0),(.017,.006,.797),'8a8c85',0,STEEL,lod=1)
    yield m

    m = Model('attention','횡단보도 점자블록','lanes')
    m.box((0,.003,0),(.371,.015,1.792),'d99f47',.006,STONE)
    for i in range(5):
        m.box((0,.011,(i-2)*.358),(.346,.009,.34),'ebba53',0,STONE,lod=1)
        for x,z in product(range(-1,2),repeat=2):
            m.cyl((x*.103,.018,(i-2)*.358+z*.103),.026,.01,'ffd36b',STONE,n=7,lod=2,top=.021)
    yield m

    m = Model('reflector','양면 표지병','lanes')
    m.box((0,.008,0),(.208,.026,.12),'a58960',.01,STEEL)
    m.box((0,.016,0),(.152,.025,.13),GOLD,.007,LAMP,lod=1)
    m.box((0,.024,0),(.177,.013,.094),CREAM,.004,STEEL,lod=2)
    yield m

    m = Model('finger_joint','교대 신축 이음','lanes')
    m.box((0,.002,0),(.35,.016,9.988),JET,0,RUBBER)
    for s in (-1,1):
        m.box((s*.137,.012,0),(.082,.01,9.985),'657376',0,STEEL,lod=1)
        for i in range(28):
            z=(i-13.5)*.35
            m.cyl((s*.125,.018,z),.025,.006,IRON,STEEL,n=6,lod=2)
            m.box((s*.04,.011,z+s*.087),(.149,.01,.147),'7d8582',0,STEEL,lod=2)
    yield m

    m = Model('bridge_plank','낙엽송 교량 상판','lanes')
    m.box((0,.002,0),(.844,.022,10.36),'bd885c',.009,UPRIGHT)
    for s in (-1,1):
        for row in range(3):
            z=s*(.862+row*1.722)
            m.box((0,.013,z),(.837,.011,1.709),tone('c19568',m.rng.uniform(.91,1.033)),.003,UPRIGHT,lod=1)
            for x in (-.328,.328):
                m.cyl((x,.02,z+s*.704),.023,.007,'846043',STEEL,n=7,lod=2)
            if row==2:
                m.box((0,.021,s*4.579),(.806,.007,.112),'f5daac',0,PAINT,lod=1)
        m.box((0,.024,s*4.947),(.842,.018,.197),'435560',.006,STEEL,lod=1)
        for x in (-.29,.29):
            m.cyl((x,.037,s*4.947),.044,.016,BRONZE,BRASS,n=8,lod=2)
        m.box((0,.022,s*4.383),(.831,.008,.037),'866448',0,WOOD,lod=2)
    yield m

    m = Model('bridge_post','석재 교량 기둥','lanes')
    m.box((0,.592,0),(.254,1.188,.254),RUST,.019,WOOD)
    m.box((0,.141,0),(.303,.28,.303),'806e62',.026,STONE)
    m.box((0,1.164,0),(.316,.091,.316),'502f2c',.02,WOOD)
    m.egg((0,1.285,0),(.116,.107,.116),HONEY,BRASS,n=12)
    for h in (.275,1.076):
        m.box((0,h,0),(.27,.047,.27),BRONZE,.008,BRASS,lod=1)
    for s in (-1,1):
        for h in (.43,.875):
            m.cyl((0,h,.131*s),.052,.024,IRON,STEEL,rx(pi/2),8,1)
            m.cyl((0,h,.148*s),.021,.021,GOLD,BRASS,rx(pi/2),6,2)
    yield m

    m = Model('bridge_rail','교량 꽃살 난간','lanes')
    for h,w,d,c in [(.435,.157,.105,CREAM),(.874,.17,.132,RUST),(.968,.046,.186,'8f3b2d')]:
        m.box((0,h,0),(1.886,w,d),c,.019,WOOD)
    for x in (-.45,.45):
        for s in (-1,1):
            m.rail((x-s*.34,.49,0),(x+s*.34,.82,0),.058,.062,'aa543a',WOOD,1)
        m.cyl((x,.655,0),.068,.098,HONEY,BRASS,rx(pi/2),6,2)
    m.box((0,.661,0),(.079,.371,.089),RUST,.011,WOOD,lod=1)
    m.box((0,.992,0),(1.889,.023,.139),'9d5947',.009,ZINC,lod=1)
    for s in (-1,1):
        m.box((s*.833,.872,0),(.115,.186,.151),'763d34',.012,STEEL,lod=1)
        m.box((s*.836,.425,0),(.123,.178,.121),IRON,.006,STEEL,lod=1)
        for h,d in ((.871,.081),(.431,.066)):
            for f in (-1,1):
                m.cyl((s*.833,h,f*d),.026,.027,GOLD,BRASS,rx(pi/2),6,2)
        m.box((0,.805,.067*s),(1.857,.033,.016),'944d32',0,WOOD,lod=2)
    yield m

    m = Model('pump','복고풍 양면 주유기','lanes')
    m.box((0,.62,0),(1.317,1.24,.91),RUST,.073)
    m.box((0,.068,0),(1.369,.136,.954),IRON,.039,STEEL)
    m.box((0,1.45,0),(1.447,1.09,.954),CREAM,.091)
    m.box((0,2.022,0),(1.512,.187,1.035),RUST,.044)
    m.box((0,1.954,0),(1.472,.051,.994),GOLD,.014,BRASS,lod=1)
    for s in (-1,1):
        with m.at(O,0 if s==1 else pi):
            m.box((0,1.48,.488),(1.133,.601,.084),JET,.038,RUBBER)
            m.box((0,1.531,.532),(.972,.342,.035),'92d4c6',.014,DARK_GLASS)
            for i,col in enumerate([TEAL,HONEY,RUST]):
                x=(i-1)*.259
                m.box((x,1.071,.485),(.205,.123,.062),col,.018,lod=1)
                m.cyl((x,1.082,.517),.023,.011,IVORY,LAMP,rx(pi/2),9,2)
            for u in range(3):
                for v in range(4):
                    m.box((.283+u*.067,1.422+v*.071,.562),(.048,.055,.025),IVORY if v else RUST,.007,lod=2)
            for x in [-.392,-.243,-.044,.106]:
                for y in (1.415,1.633):
                    m.box((x,y,.555),(.094,.023,.015),PINE,0,lod=2)
                for dx in (-.048,.048):
                    m.box((x+dx,1.522,.555),(.019,.223,.015),PINE,0,lod=2)
            m.cyl((-.136,1.411,.552),.016,.018,JET,RUBBER,rx(pi/2),6,2)
            m.cyl((0,.538,.464),.206,.032,IVORY,PAINT,rx(pi/2),20,1)
            m.ring((0,.538,.477),.209,.016,GOLD,BRASS,rx(pi/2),22,2)
            m.box((0,.833,.457),(1.19,.048,.029),'ffcb72',.007,BRASS,lod=1)
            m.box((.511,1.065,.478),(.219,.123,.041),IRON,.014,STEEL,lod=1)
            m.box((.511,1.066,.504),(.148,.03,.018),JET,0,RUBBER,lod=2)
            m.box((0,1.834,.476),(1.026,.039,.021),'a47756',0,STEEL,lod=2)
            for x in (-.594,.594):
                for h in (.221,.776,1.848):
                    m.cyl((x,h,.466 if h<.88 else .479),.019,.029,SILVER,STEEL,rx(pi/2),6,2)
            m.egg((0,.506,.492),(.093,.096,.024),RUST,lod=1)
            m.cyl((0,.593,.492),.094,.17,RUST,top=.008,n=10,lod=1)
            for x in (-.444,.444):
                for i in range(5):
                    m.box((x,.31+i*.042,.456),(.213,.019,.028),'76382e',.007,STEEL,lod=2)
            m.tube([(-.58,1.842,.45),(-.645,1.79,.684),(-.712,1.35,.761),(-.716,.588,.782),
                    (-.686,.286,.788),(-.603,.21,.79),(-.494,.198,.783),(-.383,.234,.763),
                    (-.339,.311,.728),(-.342,.521,.679),(-.435,.917,.602)],.041,JET,RUBBER,n=9)
            m.box((-.468,1.049,.568),(.14,.346,.153),TEAL,.036,angle=rz(.203))
            m.rod((-.466,1.137,.584),(-.582,1.263,.492),.039,SILVER,STEEL,lod=1)
            m.rod((-.457,.882,.612),(-.439,.973,.616),.052,IRON,STEEL,lod=1)
            m.tube([(-.399,1.161,.574),(-.321,1.126,.574),(-.307,.995,.58),(-.39,.948,.594)],.018,IRON,STEEL,lod=2)
    yield m

    m = Model('crash_post','안전 볼라드','lanes')
    m.cyl((0,.058,0),.154,.116,IRON,STEEL,n=12,rim=.012)
    m.cyl((0,.495,0),.089,.815,HONEY,n=14,rim=.021)
    for i in range(2):
        m.cyl((0,.544+i*.196,0),.093,.092,JET,RUBBER,n=14)
        m.cyl((0,.46+i*.196,0),.092,.057,WHITE,LAMP,n=14,lod=1)
    m.egg((0,.874,0),(.091,.072,.091),GOLD,BRASS,n=12,lod=1)
    for i in range(4):
        m.cyl(circle(i*pi/2)*.117+Y*.119,.019,.026,SILVER,STEEL,n=6,lod=2)
    yield m

    m = Model('extinguisher','압력계 소화기','lanes')
    m.box((0,.042,0),(.39,.084,.39),RUST,.015)
    m.cyl((0,.373,0),.145,.621,'cc3532',n=16,rim=.046)
    m.cyl((0,.7,0),.061,.126,BRONZE,BRASS,n=12)
    m.cyl((0,.633,0),.116,.131,'cc3532',n=16,top=.05)
    m.cyl((0,.407,0),.148,.24,IVORY,n=16,lod=1)
    m.cyl((0,.354,0),.149,.076,TEAL,n=16,lod=1)
    m.cyl((0,.746,.065),.057,.085,IRON,STEEL,rx(pi/2),12,1)
    m.cyl((0,.746,.11),.048,.013,WHITE,PAINT,rx(pi/2),12,1)
    m.rod((0,.746,.12),(.031,.77,.12),.006,RUST,lod=2)
    for s in (-1,1):
        m.box((-.094,.789+s*.042,0),(.249,.035,.061),JET,.012,angle=rz(-s*.232))
    m.tube([(.03,.737,0),(.107,.749,0),(.146,.732,0),(.18,.681,0),(.183,.584,0),(.179,.534,0)],.022,JET,RUBBER,n=7,lod=1)
    m.cyl((.179,.441,0),.052,.21,IRON,STEEL,n=9,top=.023,lod=1)
    yield m

    m = Model('service_strut','주유소 비상 호출기둥','lanes')
    m.box((0,2.772,0),(.676,5.54,.686),IVORY,.048)
    m.box((0,.687,0),(.763,1.031,.749),RUST,.053)
    for h in (.372,1.223,4.092,4.351):
        m.box((0,h,0),(.724,.112,.728),GOLD if h==4.351 else RUST,.017)
    m.box((0,5.133,0),(.775,.213,.771),IRON,.027,STEEL,lod=1)
    # Load-spreading shoes above each call point, against the ceiling.
    m.box((0,5.089,0),(1.339,.118,1.104),'596366',.019,STEEL,lod=1)
    for s in (-1,1):
        for t in (-1,1):
            m.cyl((s*.535,5.018,t*.446),.041,.047,BRONZE,BRASS,n=6,lod=2)
            m.rail((s*.313,4.582,t*.282),(s*.612,5.072,t*.282),.097,.085,IRON,STEEL,1)
    for s in (-1,1):
        m.box((0,2.563,s*.341),(.429,1.947,.025),'c9c6af',0,STEEL,lod=1)
        m.box((0,2.563,s*.36),(.376,1.873,.025),'e5e6d7',0,STEEL,lod=1)
        for k in range(6):
            m.box((0,2.884+k*.076,s*.373),(.288,.024,.047),'8f9c91',0,STEEL,lod=2)
    for s in (-1,1):
        m.box((s*.36,1.638,0),(.13,.466,.313),IRON,.029,STEEL,lod=1)
        m.box((s*.421,1.643,0),(.042,.351,.262),HONEY,.019,lod=1)
        m.cyl((s*.449,1.681,0),.074,.059,BERRY,PAINT,rz(pi/2),n=14,lod=1,rim=.014)
        m.box((s*.421,1.931,0),(.127,.151,.111),'ff7648',.041,LAMP,lod=2)
        m.box((s*.351,3.114,0),(.049,.736,.553),TEAL,.021)
        m.cyl((s*.375,3.064,0),.119,.045,IVORY,PAINT,rz(pi/2),n=18,lod=1)
        m.box((s*.379,3.175,0),(.037,.166,.166),IVORY,.016,angle=rx(pi*.25),lod=1)
        for dz in (-.241,.241):
            m.rod((s*.34,.749,dz),(s*.34,4.651,dz),.018,SILVER,STEEL,lod=2)
    yield m

    m = Model('island_canopy','주유소 조명 캐노피','lanes')
    forecourt(m)
    m.box((0,.327,0),(12.891,.442,10.412),CREAM,.093)
    m.box((0,.769,0),(13.112,.739,10.514),RUST,.107)
    m.box((0,.588,0),(13.155,.133,10.553),IVORY,.034)
    m.box((0,1.135,0),(12.764,.146,10.162),'cebc99',.064)
    for i in (-1,1):
        for j in (-1,1):
            m.box((i*3.37,.064,j*1.875),(1.036,.116,3.222),'94735b',.046,STEEL,lod=1)
            m.box((i*3.37,.015,j*1.875),(.901,.084,3.107),'fff8e1',.041,LAMP)
            for k in range(5):
                m.box((i*3.37,-.026,j*1.875+(k-2)*.549),(.928,.053,.042),IRON,.01,STEEL,lod=2)
        m.box((0,.786,i*5.301),(3.781,.87,.215),NAVY,.081)
        m.box((0,.743,i*5.415),(3.502,.649,.032),'22333e',.014,lod=1)
        for k in range(5):
            m.box((i*(2.419+k*.765),.851,i*5.244),(.41,.349,.07),GOLD,.031,angle=rz(i*.324),lod=1)
        m.box((i*6.367,1.214,0),(.127,.103,10.22),CREAM,.019,STEEL,lod=1)
    for j in range(8):
        m.box((0,1.212,(j-3.5)*1.323),(12.787,.11,.121),IVORY,.021,STEEL,lod=1)
    yield m

    m = Model('whale_tail','다리 반사 안내판','lanes')
    m.box((0,0,0),(.19,.521,.036),HONEY,.015)
    m.box((0,0,.018),(.156,.482,.017),JET,.006)
    for i in range(3):
        m.box((0,(i-1)*.158,.036),(.159,.072,.017),GOLD,.005,LAMP,rz(-.506),1)
    for y in (-.205,.205):
        m.cyl((0,y,.028),.015,.029,SILVER,STEEL,rx(pi/2),6,2)
    yield m

    # The address and contract title are still live 3D labels. Keep the
    # centre of each sign behind z=.131 and the control post at the origin.
    m = Model('plot_board','마을 번지 안내판','lanes')
    m.cyl(Y*1.053,.108,2.118,'855a3f',UPRIGHT,n=10)
    m.cyl(Y*.166,.127,.337,IRON,STEEL,n=10,lod=1,rim=.021)
    for y in (.341,1.488):
        m.cyl(Y*y,.123,.071,BRONZE,BRASS,n=10,lod=1,rim=.011)
    m.box((0,2.174,0),(3.542,1.066,.177),'864e3e',.056,WOOD)
    m.box((0,2.177,.091),(3.364,.922,.047),'c06a48',.019)
    m.box((0,2.759,0),(3.706,.171,.421),CREAM,.041,STEEL)
    m.box((0,2.853,0),(3.752,.059,.458),'5b7774',.023,ZINC,lod=1)
    m.box((0,2.687,.171),(3.361,.034,.065),'ffdc93',.013,LAMP,lod=1)
    for s in (-1,1):
        m.rail((0,1.229,0),(s*.682,1.722,0),.084,.096,'9b704a',WOOD,1)
        m.box((s*1.495,2.151,-.124),(.106,1.083,.154),WALNUT,.012,UPRIGHT,lod=1)
        m.box((0,2.178+s*.421,.122),(3.269,.019,.014),'ffd98c',0,BRASS,lod=1)
        for h in (1.823,2.531):
            m.cyl((s*1.591,h,.119),.029,.024,GOLD,BRASS,rx(pi/2),8,lod=2)
    yield m

    m = Model('gate_pier','유백 유리 현관등 기둥','lanes')
    m.box((0,1.962,0),(.465,3.918,.472),'b35b3e',.039,UPRIGHT)
    m.box((0,.37,0),(.538,.741,.539),'a98e75',.034,STONE)
    m.box((0,.097,0),(.564,.186,.562),'766962',.018,STONE,lod=1)
    m.box((0,3.929,0),(.706,.211,.703),CREAM,.042,STEEL)
    m.box((0,4.042,0),(.624,.057,.624),IRON,.013,ZINC,lod=1)
    for y,w,h,c,tag in ((.71,.57,.131,CREAM,STONE),(.825,.498,.07,BRONZE,BRASS),
                        (3.414,.481,.08,BRONZE,BRASS),(3.683,.508,.07,IVORY,STEEL),
                        (3.794,.581,.106,WALNUT,WOOD)):
        m.box(Y*y,(w,h,w),c,.017,tag,lod=1)
    for k in range(4):
        with m.at(O,k*pi/2,lod=1):
            m.box((0,2.113,.235),(.324,2.364,.023),'8a4733',.01,UPRIGHT)
            m.box((0,2.113,.248),(.22,2.238,.017),'cc7655',.007,UPRIGHT)
            if k%2==0:
                m.box((0,2.741,.263),(.194,.194,.023),CREAM,.014,STEEL,rz(.7854),1)
                m.cyl((0,2.741,.281),.067,.033,GOLD,BRASS,rx(pi/2),6,2)
                for h in (1.25,1.39,1.53):
                    m.box((0,h,.267),(.171,.043,.036),IVORY,.007,lod=2)
    m.lathe(O,[(4.056,.191),(4.126,.247),(4.211,.19)],IRON,STEEL,n=12)
    m.egg(Y*4.413,(.31,.327,.31),'ffe4a1',LAMP,n=14,rings=8)
    for j in range(6):
        d=circle(tau*j/6)
        m.tube([Y*4.141+d*.189,Y*4.259+d*.291,Y*4.413+d*.323,
                Y*4.549+d*.295,Y*4.669+d*.216],.016,IRON,STEEL,n=5,lod=1)
    m.lathe(O,[(4.646,.259),(4.702,.269),(4.774,.128),(4.821,.061)],'3a6968',ZINC,n=12,lod=1)
    m.bead(Y*4.836,.056,GOLD,BRASS,lod=1)
    yield m

    # Four-metre split-rail sections. In the game a complete number of
    # sections spans each lot edge, and the post is at the start of a run.
    m = Model('paddock','한 칸짜리 울타리','lanes')
    m.box((-2,.661,0),(.263,1.322,.266),'a76a40',.023,UPRIGHT)
    m.box((-2,1.314,0),(.288,.119,.29),'74493d',.017,WOOD,lod=1)
    m.box((-2,.079,0),(.284,.158,.286),IRON,.011,STEEL,lod=1)
    m.box((-2,1.387,0),(.245,.04,.245),'b68c57',.012,ZINC,lod=2)
    for i in range(2):
        y=.49+.575*i
        m.box((0,y,0),(3.856,.187,.144),CREAM if i else 'deb987',.011,WOOD)
        m.box((0,y-.079,.073),(3.832,.032,.009),'bf956b',0,WOOD,lod=2)
        for s in (-1,1):
            m.box((-2,y,s*.132),(.189,.113,.023),IRON,.009,STEEL,lod=1)
            m.cyl((-2,y,s*.155),.033,.048,BRONZE,BRASS,rx(pi/2),n=6,lod=2)
    yield m
