"""Run only against tests.local_store's disposable networkless PostgreSQL."""
from copy import deepcopy
import secrets

from valley_db import sample


class Village:
    def __init__(self, api):
        self.api = api
        self.accounts = [api['session']('star_'+secrets.token_hex(6), secrets.token_hex(11), True) for _ in range(2)]
        self.g = api['connect'](*self.accounts)
        assert self.g['starlight'] == 50 and self.g['valley'] == 40
        self.g['state']['life'] = dict(rev=0, seen=1)
        api['submit'](self.g, {})

    @property
    def book(self):
        return self.g['state']['life']

    def swap(self):
        old, cash, count = deepcopy(self.book), self.g['cash'], self.g['count']
        self.api['submit'](self.g, {}, close=True)
        self.accounts.reverse()
        self.g = self.api['connect'](*self.accounts)
        assert self.book == old and self.g['cash'] == cash and self.g['count'] == count

    def write(self, section, doc, cmd='', k=0, price=0, fail=None, carriage=None):
        s = deepcopy(self.g['state'])
        s['life']['rev'] += 1
        if carriage is not None:
            s['life']['carriage'] = dict(deepcopy(carriage), v=self.book.get('carriage', {}).get('v', 0)+1)
        s['life'][section] = dict(deepcopy(doc), v=self.book.get(section, {}).get('v', 0)+1)
        event = dict(kind='valley', cmd=section+'.'+cmd, id=k, by=1) if cmd else {}
        cash = self.g['cash']
        self.api['submit'](self.g, event, state=s, duplicate=not fail, fail=fail)
        if not fail:
            self.g['state'] = s
            assert self.g['cash'] == cash+price, section


def heirlooms(api):
    v = Village(api)
    base = dict(task=-1, won=0, runs=0, pose=[], age=0, water=100, fault=0, actor=0, variant=8, flap=0)
    for k, price in enumerate([610,690,670]):
        after = dict(base,won=base['won'] | 1<<k,runs=k+1)
        v.write('heirloom', after, 'swift', k, fail='valley')
        before = dict(base,task=k,pose=[43200,125,-48900,0,0,0],age=601 if k==1 else 26)
        v.write('heirloom', before)
        v.write('heirloom', dict(before, water=101), fail='valley')
        v.write('heirloom', after, fail='valley')
        v.swap()
        if k==1:
            v.write('heirloom', after, 'swift', k, fail='valley')
        v.write('heirloom', after, 'deliver' if k==1 else 'swift', k, price)
        v.write('heirloom', after, 'deliver', k, fail='valley')
        base = after
    assert v.g['cash']==1970 and v.g['count']==3
    print("PASS 4.2 three prices, no early/late or double awards, host swaps")


def works(api):
    v = Village(api)
    d = dict(plans=[['따치 카트',26],['경사판',13],[]], live=-1, lock=0, wing=0, rail=1)
    v.write('works',d)
    v.write('works',dict(d,live=2),fail='valley')
    for text in ['bad\n', ' [bad]', '[xx]', '문'*13, None]:
        v.write('works',dict(d,plans=[[text,3],[],[]]),fail='valley')
    for i in (0,1):
        v.write('works',dict(d,live=i,lock=1,wing=i))
        v.swap()
        v.write('works',dict(d,live=1-i),fail='valley')
        v.write('works',dict(d,live=i,plans=[['교체',3],['교체',4],[]]),fail='valley')
        v.write('works',d)
    print('PASS 4.3 two designs, brake, fold and rails after host switch')


def film(api):
    v = Village(api)
    d = dict(bits=0,last=-1)
    for i in [14,9,4,0,1,5,6,10,11,2,3,8,7,12,13]:
        if i in (4,1,13): v.swap()
        if d['bits']: v.write('film',d,fail='valley')
        d.update(bits=d['bits']|1<<i,last=i)
        v.write('film',d)
    assert v.book['film']['bits']==32767 and not v.g['cash']
    print('PASS 4.4 direct discoveries, every order retained through three swaps')


def cinema(api):
    v = Village(api)
    v.write('cinema',dict(cloth=2,focus=2),fail='valley')
    for x,y in [(0,1),(1,1),(1,2),(2,2)]:
        v.write('cinema',dict(cloth=x,focus=y))
    v.swap()
    v.write('cinema',dict(cloth=0,focus=2),fail='valley')
    v.write('cinema',dict(cloth=2,focus=2,memo='no'),fail='valley')
    assert len(v.book['cinema'])==3
    print('PASS 4.5 cloth and reel only, no personal photos or notes stored')


def snacks(api):
    v = Village(api)
    h = dict(task=0,won=0,runs=0,pose=[22,33,-11,0,0,0],age=100,water=100,fault=0,actor=0,variant=0,flap=0)
    v.write("heirloom",h)
    v.write("heirloom",dict(h,task=-1,won=1,runs=1,pose=[]),"deliver",0,530)
    d = dict(partner=0,left=3,where=-1,made=0,served=0,runs=1,fans=0,pose=[14000,56,-333,0,0,0])
    v.write("snacks",d,fail="valley")
    v.write("snacks",d,"hire",0,-30)
    v.swap()
    v.write("snacks",d,"hire",0,fail="valley")
    d["where"]=0
    v.write("snacks",d)
    for i,price in enumerate([45,39,56]):
        next_d = dict(d,left=2-i,served=i+1,fans=d['fans']|1<<i)
        if i==2: next_d.update(partner=-1,where=-1,pose=[])
        v.write('snacks',next_d,'sell',i,fail="valley")
        v.write('snacks',dict(d,made=1))
        v.swap()
        v.write('snacks',next_d,'sell',(i+1)%3,fail="valley")
        v.write('snacks',dict(next_d,fans=4095),'sell',i,fail="valley")
        v.write('snacks',next_d,'sell',i,price)
        v.write('snacks',next_d,'sell',i,fail="valley")
        d=next_d
    assert v.g['cash']==640 and v.g['count']==5
    print('PASS 4.6 paid ingredients and three meals once, duplicate retries, host changes')


def barge(api):
    v = Village(api)
    d = dict(job=-1, won=0,runs=0,lit=0,port=0)
    for i in (2,0,1):
        d.update(job=i,port=1-d['port'])
        v.write("barge",d)
        v.swap()
        e = dict(d,job=-1,won=d['won']|1<<i,runs=d['runs']+1)
        v.write("barge",e,"deliver",(i+1)%3,fail="valley")
        if i==2:
            v.write("barge",e,"deliver",2,fail="valley")
            v.write("barge",dict(d,lit=1))
        v.write("barge",e,"deliver",i,[392,457,436][i])
        v.write("barge",e,"deliver",i,fail="valley")
        d=e
    assert v.g['cash']==1285 and v.g['count']==3
    print("PASS 4.7 both piers, beacon before payout, no duplicate salvage")


def rail(api):
    v = Village(api)
    d = dict(switch0=0, bar=0, jack=0)
    v.write("rail", dict(d, switch0=2), fail="valley")
    for key, n in (("bar",2),("switch0",1),("jack",1),("switch0",2),("bar",3),("jack",3)):
        d[key] = n
        v.write("rail", d)
        v.write("rail", d, fail="valley")
        if n == 2: v.swap()
    v.write("rail", dict(d,bar=1), fail="valley")
    v.write("rail", dict(d,bar=0,jack=1), fail="valley")
    v.swap()
    assert v.g['cash']==0 and v.g['count']==0 and v.book['rail']['v']==6
    print("PASS 4.8 six single, concurrent-safe repairs, host swaps, no settlement")


def open_line(v):
    path = dict(switch0=0, bar=0, jack=0)
    for key, n in (("bar",1),("bar",3),("switch0",1),("switch0",2),("jack",2),("jack",3)):
        path[key] = n
        v.write("rail", path)


def carriage(api):
    v = Village(api)
    d = dict(name="다정한 오후",kind=0,rows=[],at=0,bag=-1)
    v.write("carriage",d,fail="valley")
    open_line(v)
    v.write("carriage",d)
    v.write("carriage",dict(d,name="[]"),fail="valley")
    d.update(rows=[[2,120,180,1,1],[8,-112,188,0,0],[11,-118,314,0,1]])
    v.write("carriage",d)
    v.swap()
    for bad in ([9,0,0,0,1],[2,120,180,1,0],[2,-115,-10,1,1],[0,180,0,0,0],[8,-111,0,0,0],[2,102,313,0,0],[25,40,84,0,0]):
        v.write("carriage",dict(d,rows=d["rows"]+[bad]),fail="valley")
    for i in range(3):
        d.update(at=1-d["at"],bag=2,kind=i)
        v.write("carriage",d)
        v.swap()
    assert v.book["carriage"]["bag"]==2 and v.g["cash"]==0
    print("PASS 4.9 platform unlock, legal and overlapping furniture, name and single tied suitcase after host swaps")


def journey(api):
    v = Village(api)
    booking = {"name":"우리 별빛","mode":0,"live":0,"day":0,"from":0,"trips":[0,0,0,0],"first":-1,
               "ticket":"","served":0,"orders":[9,10,11],"memory":0,"hurt":0}
    def set_run(**values):
        booking.update(values)
        v.write("journey",booking)

    def refuse(command="",item=0,**values):
        v.write("journey",dict(booking,**values),command,item,fail="valley")

    coach = dict(name="바람 한 칸",kind=1,rows=[],at=0,bag=-1)
    def stop(command="",item=0,price=0,**fields):
        moved = dict(coach, at=1-coach["at"])
        complete = dict(booking, live=0, **fields)
        v.write("carriage",moved,fail="valley")
        v.write("journey",complete,command,item,fail="valley")
        v.write("journey",complete,command,item,fail="valley",carriage=dict(moved,kind=0))
        v.write("journey",dict(booking,live=0),fail="valley",carriage=moved)
        if command:
            v.write("journey",complete,command,1-item,fail="valley",carriage=moved)
        if booking["mode"]==0:
            v.write("journey",dict(complete,ticket="위조"),fail="valley",carriage=moved)
        v.write("journey",complete,command,item,price,carriage=moved)
        booking.update(complete)
        coach.update(moved)

    def launch():
        set_run(live=1,served=0,**{"from":coach["at"]})

    refuse()
    open_line(v)
    set_run()
    refuse(first=0)
    refuse(mode=3)
    refuse(live=1,orders=[0,1,2])
    refuse(live=1,day=1)
    launch()
    v.swap()
    refuse(name="다른 이름")
    refuse(trips=[1,0,0,0],first=0,live=0,mode=1,ticket=booking["name"])
    stop(trips=[1,0,0,0],first=0,mode=1,ticket=booking["name"])
    v.swap()
    refuse(mode=0)
    set_run(name="새 이름")
    assert booking["ticket"]=="우리 별빛"
    set_run(mode=2)
    launch()
    for k in range(3):
        refuse("meal",(k+1)%3,served=k+1)
        booking["served"]+=1
        v.write("journey",booking,"meal",k,[45,39,56][k])
        refuse("meal",k)
        v.swap()
    refuse("meal",0,served=4)
    stop(trips=[1,0,1,0])
    set_run(mode=3,served=0)
    launch()
    refuse("mail",0,live=0,trips=[1,0,1,1])
    set_run(hurt=2)
    v.write("journey",dict(booking, live=0, trips=[1,0,1,1]),'mail',2,fail='valley',carriage=dict(coach,at=1-coach["at"]))
    set_run(hurt=0)
    set_run(live=0)
    for i in range(2):
        launch()
        if i: set_run(hurt=1)
        stop("mail",i,[235,135][i],trips=[1,0,1,i+1])
        refuse("mail",i)
    v.swap()
    assert v.g['cash']==510 and v.g['count']==5 and v.book["journey"]["trips"]==[1,0,1,2]
    print("PASS 5.0 immutable ticket, 3 meals and 2 post tariffs paid once, wrong prices/docks/guests rejected")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Enable assertions")
    # Independent clusters preserve the actual signup policy.
    sample((heirlooms,carriage,rail,barge,))
    sample((journey,))
    sample((snacks,cinema,film,works,))
