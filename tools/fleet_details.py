"""Secondary features on articulated meshes, executed from build_fleet.py."""

def wheel_details(x,z,r,w):
    if r<.18:return
    # Shallow grooves, twin shoulders and rim ventilation. No extra moving objects.
    axis=(1,0,0)
    for s in ([-1,1] if not x else [1 if x>0 else -1]):
        a=x+w*.504*s
        ring(a,r,z,.846*r,.012*r,'tread',axis,32)
        ring(a+.008*s,r,z,.658*r,.011*r,G,axis,32)
        for j in range(5):
            t=(j+.5)*tau/5
            cyl(x+s*(w*.52+.027),r+.323*r*cos(t),z+.323*r*sin(t),.069*r,.014,H,axis,9)
        cyl(x+s*(w*.52+.061),r,z,.119*r,.024,G,axis,14)
    if k not in [8,11,15,20] or r<=.3:
        for j in range(28):
            t=j*tau/28
            for s in [-1,1]:
                theta=t+.03*s
                # Fine tread broken across the middle siping groove.
                box(x+w*s*.171,r+r*.993*cos(theta),z+r*.993*sin(theta),w*.302,r*.044,r*.108,'tread',0,theta)



def fender(x,y,z,r,w,m,dual=False,lip=True):
    # Form the wheel opening with a rolled flange on its outside edge.
    offset=1.014 if dual else 0
    def arc(q,rev):
        path=[]
        for j in range(17):
            a=.133+(pi-.266)*j/16
            path.append((y+q*sin(a),z+q*cos(a)-(offset if j>8 else 0)))
            if j==8 and dual:path.append((y+q,z-offset))
        return path[::-1] if rev else path
    inner=r+.036
    outer=r+.127
    cheek(x,arc(outer,False)+arc(inner,True),w,m,.018)
    s=1 if x>0 else -1
    if lip:cheek(x+s*(w/2+.004),arc(inner+.02,False)+arc(inner-.014,True),.027,G,.008)
    if k!=1 and r>.38:
        box(x,y*.664,z+r+.086,w*.827,y*.81,.049,'tread',.019,.04)
        stripe(x,y*.39,z+r+.111,w*.697,.042,.014,'iron')

def work_latch(x,y,z,s):
    box(x,y,z,.05,.182,.091,'iron',.02)
    box(x+.031*s,y+.014,z,.031,.116,.053,M,.013)
    bolt(x+.043*s,y-.044,z,s,.019)

def dash_cluster(x,y,z):
    box(x,y,z,.606,.207,.161,H,.073)
    for j in [-1,1]:
        xx=x+j*.117
        ring(xx,y,z+.085,.076,.01,M,AZ,18)
        cyl(xx,y,z+.086,.071,.012,'seal',AZ,14)
        pipe((xx,y,z+.099),(xx+.054*j,y+.029,z+.099),.007,A,6)
    for j in [-1,1]:stripe(x+.223*j,y,z+.086,.037,.023,.018,'aqua' if j==1 else R)

def grille_badge(x,y,z,size=.09):
    # Hexagonal bonnet medallion and twin silver wings.
    cyl(x,y,z,size,.041,H,AZ,6)
    cyl(x,y,z-.025,size*.849,.031,'brass',AZ,6)
    cyl(x,y,z-.044,size*.443,.019,P,AZ,6)
    for s in [-1,1]:
        box(x+.135*s,y+.019,z,.118,.031,.037,C,.013,-.19*s,'Y')

def road_finish():
    w=Wd;z=seat;y=height;l=length;front=-l/2
    small=k in (0,7)
    d=1.34 if k==25 else 1.515 if small else 1.785
    wind=z-.5*d;rear=z+d*.5
    q=w*.973
    group('coach')
    # Headlight brows, recessed intake, rubber bumperettes and the plate.
    face=front-.205
    box(0,y+.127,face+.101,w*.437,.058,.047,H,.021)
    grille_badge(0,y+.235,face+.006,.091 if not small else .071)
    box(0,y-.045,face,.493,.159,.041,'seal',.018)
    box(0,y-.045,face-.026,.439,.119,.016,A,.007)
    for j in range(5):
        stripe((j-2)*.065,y-.047,face-.036,.034,.047,.008,H)
    if not small:
        box(0,y-.231,front-.111,w*.677,.196,.209,G,.076)
        box(0,y-.227,front-.222,w*.409,.101,.037,H,.016)
        for i in range(11):box((i-5)*.082,y-.226,front-.245,.021,.086,.026,'iron',.009)
        box(0,y-.213,l/2+.012,w*.737,.24,.102,H,.045)
        box(0,y-.189,l/2+.084,.492,.134,.043,A,.019)
        for i in range(4):stripe((i-1.5)*.078,y-.19,l/2+.109,.043,.056,.009,H)
    for s in [-1,1]:
        x=w*.436*s
        cyl(x,y+.296,front-.082,.071,.081,'iron',AZ,16)
        cyl(x,y+.296,front-.137,.054,.047,A,AZ,16)
        box(w*.286*s,y-.061,face-.002,.124,.197,.081,'tread',.031)
        xx=s*(w*.5+.011)
        for j in range(8):box(xx,y*.732,z+.042+.103*j,.121,.021,.043,H,.007)
        box(s*w*.459,y+.439,front+.303,.111,.094,.227,'iron',.039)
        box(s*w*.474,y+.436,front+.303,.046,.065,.174,A,.018)
        # Cab grab rail and latch, carried by the real swinging door.
        if k!=7:
            group('door'+str(int(s>0)))
            dx=s*(q*.5+.036)
            box(dx,y+.421,z+.263,.024,.125,.323,G,.011)
            box(dx+.028*s,y+.443,z+.263,.046,.058,.217,M,.021)
            for a in [rear-.099,wind+.079]:
                box(dx,y+.313,a,.021,.471,.019,H,.006)
            for h in [.106,.437]:
                cyl(dx+.016*s,y+h,wind+.119,.033,.114,M,n=10)
            box(dx,y+.281,z,.016,.088,d*.603,'brass' if k in (5,6,25) else C,.007)
            group('coach')
        # Side rub strip and marker lamps.
        for i in range(2):
            if not small:
                zz=(.294 if not i else l*.5-.275)
                box(.49*w*s,y*.808,zz,.074,.106,.202,H,.021)
                box((.49*w+.04)*s,y*.81,zz,.027,.072,.146,A,.012)
        if not small:
            box(w*.347*s,y*.615-.071,l/2+.057,.289,.071,.027,R,.013)
            cyl(.409*w*s,y*.59,l/2+.045,.084,.092,'iron',AZ,18)
            cyl(.409*w*s,y*.59,l/2+.093,.057,.021,H,AZ,16)
    if k==7:
        for s in [-1,1]:
            line([(s*.86,y+.211,rear),(s*.873,y+.717,rear-.11),(s*.874,y+.736,rear-.54),(s*.869,y+.292,rear-.673)],.046,'iron')
            box(s*.872,y+.745,rear-.318,.122,.097,.452,D,.043)
        return
    # Roof seam, rain gutters and a raked windscreen gasket.
    for end in [wind,rear]:
        forward=end==wind
        shift=.117 if forward else .009
        for h,t in [(.585,-.026 if forward else .018),(1.415,shift)]:
            box(0,y+h,end+t,q-.109,.047,.059,'seal',.021)
        for s in [-1,1]:
            box((q/2-.133)*s,y+1.0,end+.033 if forward else end,.037,.854,.046,H,.017,.139 if forward else 0.)
    box(0,y+1.421,wind+.012,q*.913,.037,.154,G,.016)
    box(0,y+1.46,wind-.049,q*1.011,.052,.191,P,.025)
    for s in [-1,1]:
        box((q*.5+.021)*s,y+1.479,z,.048,.061,d+.121,'silver',.023)
        box((q*.5-.047)*s,y+.645,rear-.035,.103,.749,.12,P,.043)
        cyl(q*.219*s,y+.602,wind-.047,.047,.073,G,AZ,12)
        group('wiper'+str(int(s>0)))
        pipe((q*.219*s,y+.602,wind-.079),(q*.219*s-.189,y+.677,wind-.079),.014,'iron')
        group('coach')
    for j in range(-2,3):box(j*q*.142,y+1.671,z,.055,.027,d*.719,C,.013)
    if not small:
        for j in range(3):
            xx=(j-1)*.232
            box(xx,y+1.64,wind+.104,.131,.094,.201,G,.028)
            box(xx,y+1.659,wind+.028,.105,.059,.085,A,.025)
    # Inline vents and pressed ridges move with the hood.
    extension=max(.27,wind+l*.5-.026)
    group('hood')
    for s in [-1,1]:
        box(s*q*.342,y+.664,wind-extension*.5,.058,.032,extension*.849,P,.014)
    group('coach')
    dash_cluster(-.59 if k==25 else -min(.54,w*.213),y+.621,wind+.156)
    for j in [-1,1]:
        box(.499*j,y+.937,z+.343,.421,.197,.144,L,.066)
        box(.499*j,y+.579,z+.166,.452,.031,.026,'brass',.01)
    if 'tray' in parts:
        group('tray')
        span={0:1.11,2:3.63,6:4.06,25:3.015}[k]
        mid=1.04 if k==25 else .5*(l-span)
        for s in [-1,1]:
            if k==2:
                for j in range(4):
                    z0=mid+span*(j/4-.36)
                    box(s*(w*.5+.036),y+.478,z0,.024,.084,.572,X if j%2 else R,.011)
                for h in [.291,2.447]:
                    box(s*(w*.5-.071),y+h,mid+span*.5,.112,.123,.052,A if h>1 else R,.019)
                for j in range(7):box(s*(w*.5-.158),y+.83,mid+(j-3)*.478,.054,.07,.308,G,.019)
                # Ribbed inner shell and header frame.
                box(s*(w*.5-.149),y+2.528,mid,.129,.152,span,M,.043)
            else:
                for j in [-1,0,1]:
                    work_latch(s*(w*.5+.009),y+.296,mid+(span*.5-.249)*j,s)
                for z0 in [mid-.519,mid+.519]:
                    ring(s*(w*.5-.158),y+.302,z0,.067,.014,M,AX,16)
        if k==2:
            box(0,y+2.627,mid+span*.5,w,.157,.122,M,.033)
            for j in range(5):box((j-2)*.473,y+2.641,mid+span*.5+.05,.164,.064,.071,A,.019)
        if k in [2,6]:
            group('gate')
            end=mid+.5*span
            for s in [-1,1]:
                cyl(s*w*.378,y+.04,end,.088,.301,M,AX,12)
                box(s*w*.431,y+.04,end+1.385,.245,.112,.106,A,.032)
    group('coach')


def open_seat():
    w=Wd;y=height;z=seat
    farm=k in (8,11)
    big=k==8
    group('coach')
    # Anti-slip access step and sculpted instrument cowl.
    for s in [-1,1]:
        x=(w*.428)*s
        bar=z-.419
        box(x,y*.604,bar,.423,.093,.651,'iron',.042)
        for j in range(5):box(x,y*.604+.051,bar+.119*(j-2),.336,.021,.042,D,.008)
        if k not in [11,14]:
            line([(x,y*.663,bar-.246),(.819*s,y*1.34,bar-.198),(.819*s,y*1.4,bar+.074)],.031,A)
            box(.819*s,y*1.4,bar+.181,.061,.064,.226,D,.027)
        if k in [15,20,21]:
            port(s*w*.372,y+.3,1.293,.426,.825)
        if k in [8,11]:
            cyl(x,y+.754 if big else y+.371,1.34 if big else 1.035,.078,.143,G,AZ,16)
            cyl(x,y+.754 if big else y+.371,1.401 if big else 1.101,.059,.06,R,AZ,16)
    cx=-min(.54,w*.213) if k==14 else 0
    box(cx,y+.414,z-.69,.537,.337,.232,G,.074)
    dash_cluster(cx,y+.579,z-.654)
    for j in [0,1]:
        x=cx+.424+j*.092
        pipe((x,y+.134,z+.122),(x,y+.476,z-.081),.024,G)
        cyl(x,y+.484,z-.083,.045,.076,D if j else R,(0,1,-.42),12)
    if k in [8,15,20,21]:
        p=.814 if big else .738
        for s in [-1,1]:
            box(p*s,y+1.372,z-.788,.234,.139,.154,G,.047)
            box(p*s,y+1.372,z-.866,.171,.099,.032,C,.014)
        for j in range(5):box(.214*(j-2),y+1.672,z,.044,.032,1.147,C,.012)
        if big:beacon(-.612,y+1.675,z+.29)
    if k==8:
        for j in range(6):
            cyl(.415,1.862+.063*j,-1.036,.091,.021,'iron',n=14)
        group('plow')
        box(0,.933,-2.191,3.114,.076,.206,P,.028)
        for i in range(10):cyl((i-4.5)*.325,.125,-2.455,.027,.027,M,AZ,8)
        group('trailer')
        for s in [-1,1]:
            for zz in [2.805,4.97]:
                work_latch(s*1.07,1.133,zz,s)
            box(s*.729,.766,5.071,.287,.119,.083,R,.021)
            for a in [.92,1.19]:
                for zz in [3.319,3.942,4.565]:bolt(s*1.061,a,zz,s,.028)
        group('coach')
    elif k==11:
        group('plow')
        for s in [-1,1]:
            cyl(.821*s,.362,-.12,.159,.081,G,n=16)
            cyl(.821*s,.419,-.12,.086,.047,'iron',n=12)
            ring(.817*s,.377,-.12,.174,.019,'seal',(0,1,0),24)
        group('coach')
    elif k==15:
        group('scoop')
        for j in range(9):
            cyl((j-4)*.287,y-.459,-4.858,.035,.023,G,n=8)
        for s in [-1,1]:
            cyl(1.35*s,.719,-4.094,.061,.062,H,AX,10)
            box(s*.84,1.148,-3.92,.564,.142,.052,G,.02)
            for j in [-1,0,1]:box(s*.84+.129*j,1.151,-3.957,.053,.114,.023,C,.009,.392,'Y')
    elif k==20:
        group('drum')
        for s in [-1,1]:
            ring(1.135*s,.706,-1.219,.315,.034,H,AX)
            cyl(1.185*s,.706,-1.219,.127,.083,M,AX,12)
            ring(.971*s,.706,-1.219,.704,.011,G,AX,48)
    elif k==21:
        group('blade')
        for s in [-1,1]:
            cyl(1.729*s,1.187,-2.569,.118,.093,'iron',AX,18)
            for j in range(5):bolt(1.757*s,.721+j*.238,-2.748,s,.043)
        group('track')
        for i,s in enumerate([-1,1]):
            for j in range(5):
                ring(1.436*s,.464,.782*(j-2),.28,.022,'iron',AX,24)
            # One link for each MultiMesh. Retain the existing sprocket spacing.
            x=s*1.044
            group('shoe'+str(i),(x,.899,0),'track')
            box(x,.899,0,.716,.079,.17,G,.019)
            box(x,.942,0,.647,.04,.063,'tread',.012)
            bolt(s*1.408,.898,0,s,.049)
            group('track')
    group('coach')

def small_vehicle():
    group('coach')
    if k==9:
        for s in [-1,1]:
            pipe((.109*s,.231,-.652),(.041*s,.507,-.614),.029,M)
            bolt(.124*s,.23,-.65,s,.035)
            box(s*.197,.289,.127,.023,.072,.793,M,.009)
        fender(0,.23,.65,.23,.179,G,False,False)
        line([(.05,.421,-.623),(.145,.611,-.632),(.193,.853,-.599),(.177,1.138,-.569),(.127,1.205,-.511)],.013,H)
        group('steering')
        box(0,1.373,-.49,.148,.031,.108,'seal',.013)
        box(0,1.392,-.484,.095,.01,.063,'aqua',.004)
        for s in [-1,1]:
            cyl(.236*s,1.271,-.491,.071,.043,'iron',AX,16)
            pipe((.195*s,1.293,-.507),(.378*s,1.273,-.643),.019,G)
            for i in range(4):cyl((.303+.042*i)*s,1.27,-.49,.072,.013,H,AX,14)
    elif k==10:
        for s in [-1,1]:
            for j in [-1,1]:
                z=j*.677
                box(.553*s,.312,z,.03,.217,.139,'iron',.014,.13)
                bolt(.58*s,.23,z,s,.037)
            box(.515*s,1.269,.967,.114,.154,.158,'seal',.043)
            for row in [.696,.987]:
                for j in range(6):bolt(.548*s,row,.287*(j-2.5),s,.017)
        box(.381,1.269,.919,.18,.176,.288,G,.027)
        box(.38,1.335,.94,.147,.067,.171,A,.031)
        box(.381,1.363,.94,.092,.021,.028,H,.006)
    elif k==12:
        # Timber deck, mooring cleats, bow rail and outboard prop.
        for j in range(10):box((j-4.5)*.187,.715,.572,.178,.021,3.492,W if j%2 else L,.009)
        for s in [-1,1]:
            line([(1.084*s,.774,-.923),(1.101*s,1.072,-1.028),(.924*s,1.136,-1.768),(.531*s,1.216,-2.265),(0,1.272,-2.467)],.034,M)
            pipe((.853*s,.787,-1.993),(.79*s,1.182,-1.951),.024,'iron')
            for a in [.334,1.927]:
                box(1.131*s,.79,a,.091,.169,.157,G,.032)
                cyl(1.131*s,.872,a,.047,.283,M,AZ,14)
            for i in range(3):ring(.931*s,.742+i*.019,1.867,.134,.019,C,(0,1,0),22)
            for j in range(4):stripe(s*.323,.875+j*.051,2.478,.032,.024,.319,'iron')
        cyl(0,.398,2.652,.085,.427,'iron',AZ,16)
        for j in range(3):
            a=tau*j/3
            box(.119*sin(a),.398+.119*cos(a),2.787,.112,.273,.082,M,.039,a,'Y')
        dash_cluster(-.527,1.041,-.294)
    group('coach')


def hydraulics():
    if k==5:
        group('boom')
        for s in [-1,1]:
            line([(s*.19,2.058,.421),(s*.19,2.117,.261),(s*.19,2.117,-2.361),(s*.19,2.067,-2.546)],.029,'seal')
            cyl(.267*s,1.654,-2.583,.113,.075,M,AX,16)
    elif k in [13,14]:
        group('basket')
        w,l=(1.831,1.396) if k==13 else (1.995,1.774)
        y,z=(1.993,3.769) if k==13 else (1.17,.86)
        for i in range(10):box((i-4.5)*w*.088,y+.079,z,.043,.036,l*.883,'iron',.011)
        for s in [-1,1]:
            for i in range(5):
                box(w*.493*s,y+.204,z+l*(i-2)*.152,.038,.187,.093,H,.009,-.435)
            box(.607*s,y+.946,z+l*.45,.306,.105,.114,D,.042)
    elif k==16:
        group('tip')
        for s in [-1,1]:
            for i in range(4):
                z=.019+.711*i
                box(1.384*s,2.206,z,.035,.116,.478,C,.012)
                box(1.408*s,2.206,z,.022,.095,.276,R,.008)
            cyl(1.342*s,1.112,2.886,.119,.216,'iron',AX)
            bolt(1.46*s,1.112,2.886,s,.071)
        for i in range(6):box((i-2.5)*.351,1.173,1.119,.096,.046,3.49,'iron',.018)
    elif k==17:
        group('barrel')
        for j in range(16):
            a=j*tau/16
            cyl(.672*sin(a),2.228+.672*cos(a),2.908,.039,.044,'iron',AZ,8)
            box(1.243*sin(a),2.228+1.243*cos(a),1.042,.147,.049,.168,'iron',.021,a,'Y')
    elif k==18:
        group('monitor')
        cyl(0,3.046,-.761,.164,.022,H,AZ,22)
        for i in range(8):
            cyl(.203*sin(i*pi/4),3.046+.203*cos(i*pi/4),-.744,.019,.037,'iron',AZ,8)
        group('coach')
        for s in [-1,1]:
            for j in range(3):
                ring(s*.691,1.661,3.163,.304-j*.077,.042,C,AZ,32)
            cyl(s*.691,1.661,3.194,.113,.122,G,AZ,12)
        # Roof warning bar and aluminum storage covers.
        box(0,height+1.754,seat-.288,1.734,.113,.222,'seal',.039)
        for s in [-1,1]:
            box(.47*s,height+1.821,seat-.288,.698,.129,.213,R if s<0 else 'aqua',.056)
    elif k==19:
        for j,s in enumerate([-1,1]):
            group('brush'+str(j))
            for i in range(8):cyl(1.375*s+.411*sin(i*pi/4),.409,-2.416+.411*cos(i*pi/4),.032,.056,'iron',n=8)
            ring(1.375*s,.397,-2.416,.519,.022,G,(0,1,0),28)
    elif k==22:
        for i,s in enumerate([-1,1]):
            group('jaw'+str(i))
            for j in [-1,1]:
                for m in range(3):
                    box(.766*s,.971+m*.105,3.78+.246*j,.085,.064,.167,M,.019)
    elif k==23:
        group('bit')
        for j in [2.191,2.293,2.395]:
            cyl(0,j,3.445,.212,.057,'iron')
        for j in range(6):
            a=tau*j/6
            box(.133*cos(a),.138,3.445+.133*sin(a),.127,.163,.13,G,.022,-a,'Z')
    elif k==24:
        group('crusher')
        for i in range(6):
            cyl((i-2.5)*.304,2.467,3.298,.032,.052,M,AZ,8)
        group('coach')
        for s in [-1,1]:
            for j in range(4):
                box(1.423*s,1.773,.163+.201*j,.062,1.171,.086,G,.026,-.253)
    group('coach')

def detail_pass():
    group('coach')
    if k in [0,2,5,6,7,13,16,17,18,19,22,23,24,25]:road_finish()
    if k in [8,11,14,15,20,21]:open_seat()
    if k in [9,10,12]:small_vehicle()
    hydraulics()
