"""Opt-in Supabase integration exercise. Only use a dedicated disposable crew."""
import json
import re
import secrets
import uuid
import urllib.request
import urllib.error
from copy import deepcopy
from pathlib import Path

settings = (Path(__file__).resolve().parents[1]/'net/service.gd').read_text('utf8')
URL, KEY = re.findall(r'const \w+ := "([^"]+)"', settings)
headers = {'apikey': KEY, 'Content-Type': 'application/json'}


def request(name, **fields):
    data = {f'p_{k}': v for k, v in fields.items()}
    req = urllib.request.Request(URL+'/rest/v1/rpc/ch_'+name, data=json.dumps(data).encode(), headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=15) as res:
            return json.load(res)
    except urllib.error.HTTPError as exc:
        try:
            code = json.load(exc).get("code", "")
        except ValueError:
            code = ""
        raise RuntimeError(f"{name} HTTP {exc.code} {code}") from None


def session(handle, pw, create=False):
    data = request("account", handle=handle, password=pw, create=create)
    assert data.get("handle")==handle.lower(), data.get('error')
    return data['token']


def connect(a, b, lease=None, existing=''):
    offer = request('offer', token=a)
    if offer.get("edition") != 20:
        return {"error": "version"}
    challenge = offer["challenge"]
    reply = request('accept', token=b, challenge=challenge)
    if "error" in reply:
        return reply
    args = dict(token=a, challenge=challenge, ticket='20:'+reply['ticket'],
                lease=lease or secrets.token_hex(32), existing=existing)
    result = request("open", **args)
    if result.get("town"):
        assert request("open", **dict(args,lease=secrets.token_hex(32))).get('error')=='ticket'
        result.update(lease=args['lease'],token=a)
    return result


def submit(g, ev, close=False, state=None, fail=None, duplicate=False):
    args = dict(token=g['token'], town=g['town'], lease=g['lease'],revision=g['revision'],
                request=str(uuid.uuid4()), state=state if state is not None else g['state'],event=ev,close=close)
    reply = request("commit", **args)
    if fail:
        assert reply.get('error')==fail, (fail,reply.get('error'))
        return
    assert 'error' not in reply, (ev,reply.get('error'))
    if duplicate:
        assert request('commit', **args)==reply
        assert request('commit',**dict(args,request=str(uuid.uuid4())))=={"error":"stale"}
    g.update(revision=reply['revision'], cash=reply['cash'], count=reply['count'])
    g['rows'][:0] = reply['rows']
    return reply


def exercise(handles, password, create):
    a,b,c = [session(n,password,create) for n in handles]
    assert request('account',handle=handles[0],password=password+'!',create=False)=={'error':'login'}
    assert request('session',token=secrets.token_hex(32),logout=False)=={'error':'session'}
    assert connect(a,a)=={'error':'same'}
    g=connect(a,b)
    assert g.get('town') and not g['cash'] and g['rows']==[], g.get('error')
    assert connect(b,a)=={'error':'busy'}
    assert connect(a,c,g['lease'],g['town'])=={'error':'different'}
    assert connect(a,b,g['lease'],g['town'])['resumed']
    assert request('history',token=c,town=g['town'],before=5)=={'error':'session'}
    print('PASS signup, login, access control, ticket, exclusive lease and matching reconnect',flush=True)
    s=g['state']
    submit(g,{},state=dict(s,cash=30000),fail='inventory')
    submit(g,{},state=dict(s,owned=[1]),fail='inventory')
    tank='road-8-4'
    pump=dict(kind='fuel',by=1,id=4,units=7,tank=tank,start=93.0)
    s['tanks'][tank]=100
    submit(g,pump,fail='funds')
    submit(g,dict(kind='job',by=1,id=3,seconds=63),fail='job')
    submit(g,dict(kind='begin',id=3))
    submit(g,dict(kind='job',by=1,id=3,seconds=660),duplicate=True)
    assert g['cash']==2625 and g['rows'][0][1:]==[1,'스무 살림 이삿날 · 빠른 완료 +525',2625,2625]
    submit(g,dict(kind='job',by=1,id=3,seconds=660),fail='job')
    submit(g,dict(pump,start=0),fail='fuel')
    submit(g,dict(pump,units=100),fail='fuel')
    submit(g,dict(pump,units=7.5),fail='fuel')
    submit(g,dict(pump,by=0,price=-995),duplicate=True)
    assert g['cash']==2618 and g['rows'][0][1:]==[0,'굴삭기 주유 · 7칸',-7,2618]
    s['tanks'][tank]=0.02
    submit(g,{})
    rescue=dict(kind='rescue',by=1,id=4,tank=tank,start=0.02,metres=100.0)
    s['tanks'][tank]=75
    submit(g,{},fail='fuel')
    submit(g,rescue,fail='fuel')
    submit(g,{},state=dict(s,tanks={}),fail='fuel')
    s['tanks'][tank]=1.3
    submit(g,rescue,duplicate=True)
    assert g['cash']==2618 and g['count']==2
    print('PASS tank persistence, bounded roadside reserve and atomic debit',flush=True)
    for bad in [{'4':6},{'01':1},{'1':0},{'1':11},{'3':1.2},{'3':'2'},{'12':7},['pink'],None]:
        submit(g,{},state=dict(s,vehicle_colors=bad),fail='inventory')
    s['garage']=[26,4,1]
    s['vehicle_colors']={'4':6,'1':10}
    submit(g,dict(kind='vehicle',by=1,id=4),duplicate=True)
    paid=(g['cash'],g['count'])
    s['vehicle_colors']={'4':8}
    submit(g,{},duplicate=True)
    assert paid==(g['cash'],g['count'])
    print('PASS owned vehicle paint included in purchase, free changes and rejected invalid colors',flush=True)
    s['owned']=[1]
    submit(g,dict(kind='item',by=1,id=1))
    assert g['cash']==1128
    s['plot']['rows'].append([34,0,99,101,0,0,1,1])
    s['plot']['rev']=1
    submit(g,dict(kind='piece',by=1,id=0))
    assert g['cash']==943
    s['village'].update(rows=[[1,0,0,0,0,0,1,1]],last=1,rev=1)
    submit(g,{})
    s['village'].update(last=2,rev=2)
    s['village']['rows'].append([2,1,10,12,0,0,1,2])
    submit(g,{},fail='inventory')
    submit(g,dict(kind='town',by=0,id=1))
    assert g['cash']==788
    print('PASS ledger, replay, stale revision, jobs, fuel, garage, home, starter and paid town facilities',flush=True)
    for mode in range(3):
        old=g['cash']
        result=submit(g,dict(kind='fair',by=0,id=mode,stake=10,choice=0),duplicate=True)
        roll=result['roll']
        lane=0
        for x in roll:
            lane+=int(lane==x)-int(lane==x+1)
        won=[lane in [0,2],roll[0]%2==0,sum(roll)%2==0][mode]
        assert g['cash']==old+(10 if won else -10)
    s['village_seconds']=1819.875
    submit(g,{},close=True,duplicate=True)
    other=connect(a,c)
    assert other['cash']==0 and other['town']!=g['town']
    submit(other,{},close=True)
    swap=connect(b,a)
    assert swap['state']==g['state'] and swap['cash']==g['cash']
    assert all(x[1]!=y[1] and x[2:]==y[2:] for x,y in zip(swap['rows'],g['rows']))
    assert request('history',token=a,town=g['town'],before=g['count']+1)['rows']==g['rows']
    submit(swap,{},close=True)
    for t in (a,b,c):
        assert request('session',token=t,logout=True)==dict(ok=True)
        assert request('session',token=t,logout=False)==dict(error='session')
    print('PASS fair results, switched host, isolated pair, cross-device state, previous rows and logout',flush=True)
