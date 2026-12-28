"""Offline GLB and rig checks for the Blender sources and portable Godot build."""
from pathlib import Path
from struct import unpack_from
from math import dist, isfinite
import argparse
import json

ROOT = Path(__file__).resolve().parents[1]
EXPECTED = ("mini pickup van fork digger crane tow cart tractor scooter trolley mower boat "
            "ladder skylift loader tipper mixer fire sweeper roller dozer logger auger refuse moving").split()
PIVOTS = {
    "fork": {"mast": (None,(0,.19,-1.24)), "carriage": ("mast",(0,0,-.15))},
    "digger": {"turret": (None,(0,1.15,0)), "boom": ("turret",(.54,.62,-.15)),
               "stick": ("boom",(0,0,-3.3)), "scoop": ("stick",(0,0,-2.49)),
               "hood": ("turret",(0,.816,1.47))},
}
MOVING = {
    "moving": "door0 door1 window0 window1 wiper0 wiper1 tray hood steering",
    "pickup": "door_L door_R hood tailgate seat_L seat_R bed window_L window_R gate_trim bonnet_trim "
              "wheel_0 wheel_1 wheel_2 wheel_3 cargo_0 cargo_1 cargo_2 cargo_3",
    "van": "tray gate", "mini": "tray gate hatch", "cart":"tray gate",
    "tractor": "plow trailer", "mower": "gauge plow cutter", "digger": "tracks shoe0 shoe1",
    "crane": "boom", "tow":"tray gate", "ladder":"rail0 rail1 rail2 basket", "skylift":"basket",
    "loader":"scoop", "tipper":"tip", "mixer":"barrel", "fire":"monitor", "sweeper":"brush0 brush1",
    "roller":"drum", "dozer":"blade track shoe0 shoe1", "logger":"jaw0 jaw1", "auger":"bit", "refuse":"crusher"
}

def audit(path):
    raw = path.read_bytes()
    magic, version, length, size, chunk = unpack_from("<4sIII4s",raw)
    assert (magic,version,length,chunk)==(b"glTF",2,len(raw),b"JSON")
    doc = json.loads(raw[20:20+size])
    span, kind = unpack_from("<I4s",raw,20+size)
    data = memoryview(raw)[28+size:]
    assert kind==b"BIN\0" and len(data)==span
    assert len(doc["buffers"])==1 and "uri" not in doc["buffers"][0]
    for image in doc.get("images",[]):
        assert "uri" not in image and "bufferView" in image, (path.name,"GLB must embed images")
        block = doc["bufferViews"][image["bufferView"]]
        off = block.get("byteOffset",0)
        assert block.get("buffer")==0 and 0<=off<off+block["byteLength"]<=len(data)
        assert ((image["mimeType"]=="image/png" and data[off:off+8]==b"\x89PNG\r\n\x1a\n")
                or (image["mimeType"]=="image/jpeg" and data[off:off+3]==b"\xff\xd8\xff"))
    name = path.stem
    nodes = {node["name"]:node for node in doc["nodes"]}
    parents = {doc["nodes"][j]["name"]:n for n,obj in nodes.items() for j in obj.get("children",[])}
    for key in MOVING.get(name,"").split():
        assert key in nodes, (name,key)
    for key,(parent,point) in PIVOTS.get(name,{}).items():
        assert parents.get(key)==parent and dist(point,nodes[key]["translation"])<.0001,(name,key)
    if name=="pickup":
        for suffix in ("_L","_R"):
            assert parents["window"+suffix]=="door"+suffix
        assert parents["gate_trim"]=="tailgate" and parents["bonnet_trim"]=="hood"
        for key in ("body","door_L","door_R","hood","tailgate","post_L","post_R","pillar_L","pillar_R"):
            m = doc["meshes"][nodes[key]["mesh"]]["primitives"][0]["material"]
            assert doc["materials"][m]["name"]=="paint_teal",(key,"first slot")
    if name=="fittings":
        assert set(nodes)=={"cylinder","rod","jack","loaderLinks","tailboard","chute",
                           "loggerBase","loggerTip","borerGuide","borerHead","beaconBase","beaconLens",
                           "powerpack","craneBase","sheave","pulley","magnetHousing","hopper"}
    elif name!="pickup":
        assert any(m["name"]=="enamel" for m in doc["materials"]),name
    def values(i,kind):
        acc = doc["accessors"][i]
        assert acc["type"]==kind
        buf = doc["bufferViews"][acc["bufferView"]]
        code = {5121:"B",5123:"H",5125:"I",5126:"f"}[acc["componentType"]]
        channels = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}[kind]
        if kind=="VEC4" and code in ("B","H"):
            assert acc["normalized"], (name,"unscaled integer colors")
        else:
            assert (code=="f")== (kind!="SCALAR")
        assert acc["count"]>0
        start = buf.get("byteOffset",0)+acc.get("byteOffset",0)
        stride = {"B":1,"H":2,"I":4,"f":4}[code]*channels
        assert buf.get("byteStride",stride)==stride
        end = start+stride*acc["count"]
        assert end<=len(data) and end<=buf.get("byteOffset",0)+buf["byteLength"]
        vals = data[start:end].cast(code)
        if code=="f":
            assert all(map(isfinite,vals)), (name,i,"non-finite")
        return vals
    count = 0
    for mesh in doc["meshes"]:
        for p in mesh["primitives"]:
            assert p.get("mode",4)==4 and 0<=p["material"]<len(doc["materials"])
            attr = p["attributes"]
            xyz = values(attr["POSITION"],"VEC3")
            if "COLOR_0" in attr:
                layer = doc["accessors"][attr["COLOR_0"]]
                colors = values(attr["COLOR_0"],"VEC4")
                ceiling = {5121:255,5123:65535,5126:1.0}[layer["componentType"]]
                assert len(colors)*3==len(xyz)*4 and min(colors)>=0 and max(colors)<=ceiling
                if doc["materials"][p["material"]]["name"]=="OrchardTrim":
                    assert min(colors[3::4])==ceiling,(name,"transparent trim")
            normal = values(attr["NORMAL"],"VEC3")
            tex = values(attr["TEXCOORD_0"],"VEC2")
            if "TEXCOORD_1" in attr:
                assert len(values(attr["TEXCOORD_1"],"VEC2"))==len(tex),(name,"secondary UV")
            # Some reskinned panels use a base-color image without a normal
            # map. Blender may omit tangents in that case.
            if "TANGENT" in attr:
                assert len(tex)*2==len(values(attr["TANGENT"],"VEC4"))
            else:
                assert "normalTexture" not in doc["materials"][p["material"]]
            ids = values(p["indices"],"SCALAR")
            assert max(ids)<len(xyz)//3 and len(ids)%3==0
            assert len(xyz)==len(normal) and len(tex)*3==len(xyz)*2
            assert max(xyz)<16 and min(xyz)>-16 and max(tex)-min(tex)>.00001,(name,mesh["name"])
            assert all(.97<x*x+y*y+z*z<1.03 for x,y,z in zip(*[iter(normal)]*3)),(name,mesh["name"],"normal")
            count+=len(ids)//3
    return len(doc["meshes"]),count,len(raw)

def main(folder):
    assets = folder/"assets"/"vehicles"
    files = [assets/"pickup.glb"]+[assets/"fleet"/(name+".glb") for name in sorted(EXPECTED) if name!="pickup"]
    if (assets/"fittings.glb").is_file():
        print("Fittings library",audit(assets/"fittings.glb"))
    total = [0,0,0]
    for path in files:
        try:
            results = audit(path)
        except Exception as error:
            raise RuntimeError(path) from error
        print(f"{path.stem:10s}  {results[0]:3d} meshes  {results[1]:6d} triangles  {results[2]:8d} bytes")
        total = list(map(sum,zip(total,results)))
    print(f"PASS {len(files)} GLBs, {total[0]} meshes, {total[1]} triangles, {total[2]} bytes "
          "(mesh definitions, excluding linked instances)")

if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder",nargs="?",type=Path,default=ROOT)
    main(parser.parse_args().folder)
