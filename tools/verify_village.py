"""Validate the exact glTF subset used by village/collection.gd without an editor."""
import argparse
import array
import hashlib
import json
import math
import re
from pathlib import Path
import struct
import sys
import zlib

ROOT = Path(__file__).resolve().parents[1]
GROUPS = ('garden','houses','lanes','merchants','public','shore','trees','workshop','commons','avenue','fair','traffic')


# Shared with the packer and the staged-game audit. The six linear RGBA
# maps store slopes, variation and a material mask, not display colours.
TILES = {'macadam':1024, 'meadow':512, 'render':512, 'timber':512, 'trunk':512, 'crown':512}
MAPS = (*[k+'.png' for k in TILES], 'rooms.webp')
EXTRA_TAGS = {
    'houses': {16,17,18,19,23,24,25,26,27,28},
    'shore': {16,17,24,26,28},
    'lanes': {24,26},
    'public': {23,24,26,28},
    'trees': {20,21,22},
}


def ensure(ok, name, reason):
    if not ok:
        raise ValueError(f'{name}: {reason}')


def verify_maps(folder):
    hashes = set()
    for key, width in TILES.items():
        src = folder/(key+'.png')
        data = src.read_bytes()
        ensure(data[:8]==b'\x89PNG\r\n\x1a\n',src,'data PNG')
        pos, chunks = 8, {}
        while pos<len(data):
            length, kind = struct.unpack_from('>I4s', data, pos)
            end = pos+length+8
            ensure(end+4<=len(data) and zlib.crc32(data[pos+4:end])==int.from_bytes(data[end:end+4],'big'),src,'CRC')
            chunks.setdefault(kind,bytearray()).extend(data[pos+8:end])
            pos = end+4
        ensure(struct.unpack('>IIBBBBB',chunks[b'IHDR'])==(width,width,8,6,0,0,0),src,'expected square RGBA8 data')
        ensure(b'IEND' in chunks,src,'truncated image')
        raw = zlib.decompress(chunks[b'IDAT'])
        ensure(len(raw)==width*(width*4+1),src,'packed channels')
        hashes.add(hashlib.sha256(raw).digest())
    ensure(len(hashes)==len(TILES),folder,'duplicate surface fields')
    # Four room columns, opaque back wall above the transparent foreground.
    src = folder/'rooms.webp'
    data = src.read_bytes()
    ensure(data[:4]==b'RIFF' and data[8:16]==b'WEBPVP8X' and len(data)==8+int.from_bytes(data[4:8],'little'),src,'WebP container')
    ensure(data[20]&16 and data[24:30]==b'\xff\x07\x00\xff\x03\x00',src,'2048 x 1024 alpha atlas')
    print('PASS six packed material maps and the two-layer interior atlas')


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


def verify_canopy(key, points, uv, indices):
    """Check the support frame against the exported awning, including its pitch."""
    if key not in ('toast_stall','petal_cart','milk_ice','arcade','dispatch_roof','dealer'):
        return
    # UV0.x is the surface enum in mainstreet/mesh.py. Cast vertically
    # through the actual cloth triangles. Skip hems with no XZ area.
    cloth = []
    for j in range(0,len(indices),3):
        if uv[2*indices[j]] != 12:
            continue
        a,b,c = (points[i] for i in indices[j:j+3])
        u,v = b[0]-a[0],b[2]-a[2]
        s,t = c[0]-a[0],c[2]-a[2]
        det = u*t-v*s
        if abs(det)>1e-6:
            low,high = min(a[0],b[0],c[0]),max(a[0],b[0],c[0])
            cloth.append((low-1e-6,high+1e-6,a,b[1]-a[1],c[1]-a[1],t/det,-s/det,-v/det,u/det))
    tested = 0
    for (x,y,z),surface in dict.fromkeys(zip(points,uv[::2])):
        if surface not in (1,2,7,8) or y<1.75:
            continue
        if key=='milk_ice' and abs(x)<.3 and abs(z)<.3 and y>2.5:
            continue  # the ice cream sign is mounted above the roof
        top = -math.inf
        for low,high,(ax,ay,az),dy,ey,ux,uz,vx,vz in cloth:
            if x<low or x>high:
                continue
            u,v = (x-ax)*ux+(z-az)*uz,(x-ax)*vx+(z-az)*vz
            if min(u,v,1-u-v)>=-1e-6:
                top = max(top,ay+u*dy+v*ey)
        if math.isfinite(top):
            tested += 1
            ensure(y<=top+.002,key,f'frame above canopy by {y-top:.3f} m at ({x:.3f}, {z:.3f})')
    ensure(tested>0,key,'missing canopy or supports')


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
    valid = set(range(16)) | EXTRA_TAGS.get(row['group'],set())
    ensure(set(uv[::2])<=valid and max(map(abs,uv[1::2]))<.121,key,'surface or wind tag')
    panes=[i for i,x in enumerate(uv[::2]) if 16<=x<=19]
    ensure(bool(panes)==('TEXCOORD_1' in a),key,'window coordinates')
    if row['group']=='houses' or key=='wind_house':
        ensure(len(panes)>=16,key,'missing pane geometry')
    if panes:
        room,_=stream(doc,data,a['TEXCOORD_1'],'VEC2',key)
        ensure(len(room)==2*size and min(room)>=0 and max(room)<=1,key,'window range')
        ensure(len(panes)%4==0 and all(.01<room[2*k+j]<.99 for k in panes for j in (0,1)),key,'pane extent')
        for i in range(0,len(panes),4):
            corners = [(room[2*k],room[2*k+1]) for k in panes[i:i+4]]
            (u0,v0),(u1,v1),(u2,v2),(u3,v3) = corners
            ensure(u0==u3<u1==u2 and v2==v3<v0==v1,key,'collapsed or flipped room UVs')
            ensure(len({uv[k*2] for k in panes[i:i+4]})==1,key,'mixed room types')
    ensure(all(.997<n*n+m*m+k*k<1.003 for n,m,k in zip(normal[::3],normal[1::3],normal[2::3])),key,'nonunit normal')
    points = list(zip(pos[::3],pos[1::3],pos[2::3]))
    for axis in range(3):
        coords = pos[axis::3]
        ensure(abs((max(coords)-min(coords))-row['extent'][axis])<.0002,key,'extent')
    verify_canopy(key,points,uv,ids)
    bad = []
    faces = set()
    for j in range(0,len(ids),3):
        a,b,c = points[ids[j]],points[ids[j+1]],points[ids[j+2]]
        # Splits along seams may use distinct indices for identical
        # positions. Also catch reverse winding on hidden interior caps.
        triangle = tuple(sorted((a,b,c)))
        if triangle in faces:
            raise ValueError(f'{key}: coincident triangle {j//3}')
        faces.add(triangle)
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
    verify_maps(path/'village')
    rows = verify_pack(path/'village',GROUPS,210)
    rows.extend(verify_pack(path/'moving',('moving',),23))
    rows.extend(verify_pack(path/'homestead',('homestead',),26))
    rows.extend(verify_pack(path/'neighbours',('neighbours',),14))
    rows.extend(verify_pack(path/'living',('living',),27))
    wear = verify_pack(path/'outfits',('outfits',),41)
    for piece in wear:
        ensure(re.fullmatch(r'[0-9a-f]{6}',piece.get('ink','')),piece['key'],'missing default dye')
    rows.extend(wear)
    for key in ('key','shape','label'):
        ensure(len({r[key] for r in rows})==len(rows),path,'duplicate '+key)


if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('root',nargs='?',type=Path,default=ROOT)
    verify(parser.parse_args().root)
