"""Original mechanical sound effects. Bake the short one-shots during build."""
from array import array
from pathlib import Path
from math import exp, sin, tau
from random import Random
import sys
import wave

SAMPLE = 22050
OUT = Path(__file__).resolve().parents[1]/"sounds"


def bell():
    for i in range(39690):
        t = i/SAMPLE
        strike = min(1., t*2118)*exp(-3.91*t)
        yield (sin(tau*827*t)+.42*sin(tau*1281*t)+.153*sin(tau*2133*t))*strike


def valves():
    rand = Random(4389)
    slow = mid = fast = 0.
    for i in range(4170):
        t = i/SAMPLE
        x = rand.uniform(-1.,1.)
        slow += .035*(x-slow)
        mid += .21*(x-mid)
        fast += .61*(x-fast)
        h = (min(1.,t*144)*exp(-26*t))*(min(1.,(.189-t)*140))
        yield h*(2.84*slow + 1.63*(mid-slow) + .29*(fast-mid) + .14*sin(tau*t*(76-97*t)))


def write(name, samples, gain):
    pcm = array("h", (max(-32000,min(round(v*gain),32000)) for v in samples))
    if sys.byteorder!="little": pcm.byteswap()
    with wave.open(str(OUT/(name+".wav")),"wb") as f:
        f.setparams((1,2,SAMPLE,0,"NONE","not compressed"))
        f.writeframes(pcm.tobytes())


if __name__=="__main__":
    write("station_bell",bell(),15930)
    write("valve",valves(),13830)
