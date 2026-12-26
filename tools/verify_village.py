"""Validate the exact glTF subset used by village/collection.gd without an editor."""
import argparse
import array
import hashlib
import json
import math
from pathlib import Path
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
GROUPS = ('garden','houses','lanes','merchants','public','shore','trees','workshop','commons','avenue','fair','traffic')


def ensure(ok, name, reason):
    if not ok:
        raise ValueError(f'{name}: {reason}')


def unpack(path):
    raw = path.read_bytes()
    sig, version, total, length, tag = struct.unpack_from('<4sIII4s', raw)
    ensure((sig,version,total,tag)==(b'glTF',2,len(raw),b'JSON') and length%4==0,path,'header')
    doc = json.loads(raw[20:20+length])
    n, marker = struct.unpack_from('<I4s', raw, 20+length)
    ensure(marker==b'BIN\0' and n==len(raw)-length-28==doc['buffers'][0]['byteLength'],path,'binary')
    ensure(doc['asset']['generator']=='Catch hunny / mainstreet 1',path,'unexpected writer')
    ensure(len(doc['materials'])==1 and 'images' not in doc and 'textures' not in doc,path,'shared palette')
    ensure(len(doc['nodes'])==len(doc['meshes']) and doc['scenes'][0]['nodes']==list(range(len(doc['nodes']))),path,'scene graph')
    at = 0
    for view in doc['bufferViews']:
        ensure(view['buffer']==0 and 'byteStride' not in view and view['byteOffset']==at
               and view['byteLength']%4==0,path,'strided or overlapping data')
        at += view['byteLength']
    ensure(at==n,path,'unused bytes')
    return doc, memoryview(raw)[-n:]


def stream(doc, data, idx, kind, name):
    a = doc['accessors'][idx]
    v = doc['bufferViews'][a['bufferView']]
    index = kind=='SCALAR'
    channels = 1 if index else int(kind[-1])
    ensure(a.get('byteOffset',0)==0 and a['type']==kind and a['count']>0
           and a['componentType']==(5125 if index else 5126)
           and v['target']==(34963 if index else 34962)
           and v['byteLength']==4*channels*a['count'],name,kind)
    b = v['byteOffset']
    buf = data[b:b+v['byteLength']]
    vals = array.array('I' if index else 'f')
    vals.frombytes(buf)
    if sys.byteorder=='big':
        vals.byteswap()
    if not index:
        ensure(all(map(math.isfinite,vals)),name,'NaN / Inf')
    return vals, buf


def verify_mesh(doc,data,mesh,row):
    key = row['key']
    extra = mesh['extras']
    ensure(extra['label']==row['label'] and extra['category']==row['group'],key,'label or pack')
    ensure(len(mesh['primitives'])==1,key,'material splits')
    p = mesh['primitives'][0]
    a = p['attributes']
    pos, xyz = stream(doc,data,a['POSITION'],'VEC3',key)
    normal,_ = stream(doc,data,a['NORMAL'],'VEC3',key)
    color,_ = stream(doc,data,a['COLOR_0'],'VEC4',key)
    uv,_ = stream(doc,data,a['TEXCOORD_0'],'VEC2',key)
    ids, ind = stream(doc,data,p['indices'],'SCALAR',key)
    size = row['vertices']
    ensure(len(normal)==len(pos)==3*size and len(color)==4*size and len(uv)==2*size,key,'attribute count')
    ensure(len(ids)==row['triangles']*3 and max(ids)<size and len(set(ids))==size,key,'index range or isolated point')
    ensure(0<extra['distant']==3*row['far']<=extra['middle']==3*row['mid']<=len(ids),key,'LOD tails')
    ensure(hashlib.sha256(bytes(xyz)+bytes(ind)).hexdigest()==row['shape'],key,'shape fingerprint')
    ensure(min(color)>=0 and max(color)<=1.0001 and min(color[3::4])==1,key,'opaque linear color')
    ensure(all(0<=x<=15 and x.is_integer() for x in uv[::2]) and max(map(abs,uv[1::2]))<.121,key,'surface or wind tag')
    ensure(all(.997<n*n+m*m+k*k<1.003 for n,m,k in zip(normal[::3],normal[1::3],normal[2::3])),key,'nonunit normal')
    points = list(zip(pos[::3],pos[1::3],pos[2::3]))
    for axis in range(3):
        coords = pos[axis::3]
        ensure(abs((max(coords)-min(coords))-row['extent'][axis])<.0002,key,'extent')
    bad = []
    for j in range(0,len(ids),3):
        a,b,c = points[ids[j]],points[ids[j+1]],points[ids[j+2]]
        u,v,w = b[0]-a[0],b[1]-a[1],b[2]-a[2]
        x,y,z = c[0]-a[0],c[1]-a[1],c[2]-a[2]
        i0,i1,i2 = v*z-w*y,w*x-u*z,u*y-v*x
        if i0*i0+i1*i1+i2*i2<1.e-22:
            bad.append(j//3)
    ensure(not bad,key,f'{len(bad)} zero-area faces, first {bad[:8]}')


def verify_pack(path,groups,minimum):
    manifest = json.loads((path/'catalog.json').read_text(encoding='utf8'))
    rows = manifest['models']
    by_key = {r['key']:r for r in rows}
    ensure(len(by_key)==manifest['count']==len(rows)>=minimum,path,'model count')
    ensure(len({r['shape'] for r in rows})==len(rows),path,'reused geometry')
    ensure(len({r['label'] for r in rows})==len(rows),path,'duplicate label')
    used = set()
    failures = []
    for group in groups:
        src = path/(group+'.glb')
        doc, data = unpack(src)
        for i,mesh in enumerate(doc['meshes']):
            key = mesh['name']
            ensure(doc['nodes'][i]['name']==key and doc['nodes'][i]['mesh']==i and key not in used
                   and by_key[key]['group']==group,key,'graph / duplicate')
            used.add(key)
            try:
                verify_mesh(doc,data,mesh,by_key[key])
            except ValueError as error:
                failures.append(str(error))
        print(f'{group:12} {len(doc["meshes"]):3d} shapes  {src.stat().st_size:9d} bytes')
    ensure(used==set(by_key),path,'unused manifest entries')
    if failures:
        raise ValueError('\n'.join(failures))
    faces = [sum(r[tier] for r in rows) for tier in ('triangles','mid','far')]
    print(f'PASS {len(used)} distinct {path.name} assets, triangles full/mid/far {faces}')
    return rows


def verify(root):
    path = root/'assets'
    rows = verify_pack(path/'village',GROUPS,201)
    rows.extend(verify_pack(path/'moving',('moving',),23))
    rows.extend(verify_pack(path/'homestead',('homestead',),26))
    for key in ('key','shape','label'):
        ensure(len({r[key] for r in rows})==len(rows),path,'duplicate '+key)


if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('root',nargs='?',type=Path,default=ROOT)
    verify(parser.parse_args().root)
