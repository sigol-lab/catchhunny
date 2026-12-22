"""Render original PCM cues and a seamless village tune with the Python standard library."""
import math
import random
import sys
import wave
from array import array
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "sounds"
OUT.mkdir(exist_ok=True)
HZ = 24000
T = math.tau
sin = math.sin
rng = random.Random(216)


def blank(seconds):
    return array("f", [0.0]) * round(seconds * HZ)


def write(name, samples):
    gain = 0.80 / max(0.24, max(map(abs, samples)))
    data = array("h", (round(x * gain * 32767) for x in samples))
    if sys.byteorder != "little":
        data.byteswap()
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setparams((1, 2, HZ, 0, "NONE", "PCM"))
        f.writeframes(data.tobytes())


def mix(samples, start, seconds, gen):
    start = int(start * HZ)
    count = round(seconds * HZ)
    for j in range(count):
        x = j / HZ
        u = j / count
        samples[(start + j) % len(samples)] += gen(x, u)


def pluck(s, start, midi, gain, seconds=0.8, brass=False):
    f = 440 * (2 ** ((midi - 69) / 12))
    w = T * f
    def tone(t, u):
        a = w*t + (0.17 if brass else 0.035)*sin(4*T*t)
        env = min(1, t*170, (1-u)*11) * math.exp((-2.5 if brass else -5)*u)
        return gain * env * (sin(a) + .31*sin(2*a) + .1*sin(3*a+.15) + .12*math.exp(-11*u)*sin(5.012*a))
    mix(s, start, seconds, tone)


def melody():
    beat = .625
    tune = blank(32*beat)
    chords = [(41,57,60,64,67),(40,55,59,62,65),(38,53,57,60,64),(36,55,58,62,65),
              (34,53,57,60,62),(33,52,55,60,64),(31,53,58,62,65),(36,55,58,60,64)]
    top = [(72,74,76,79),(76,74,72,None),(69,72,74,76),(74,None,None,None),
           (77,76,74,72),(69,None,67,69),(70,74,69,67),(65,None,None,None)]
    for bar, chord in enumerate(chords):
        at = bar*4*beat
        pluck(tune, at, chord[0], .35, 1.35, True)
        pluck(tune, at+2.04*beat, chord[0]+7, .22, 1.05, True)
        for i in range(1,5):
            pluck(tune, at+.055*(i-1), chord[i], .14, 1.52)
            pluck(tune, at+(1.55+.03*i)*beat, chord[i], .078, .79)
            pluck(tune, at+(3.03+.02*i)*beat, chord[i], .06, .61)
        for j,note in enumerate(top[bar]):
            if note:
                pluck(tune, at+[.50,1.08,1.68,2.55][j]*beat, note, .21, .85, True)
        for j in range(4):
            mix(tune, at+j*beat, .136, lambda t,u: .088*sin(2*T*t*(49-17*u))*math.exp(-5*u))
            mix(tune, at+(j+.60)*beat, .083, lambda t,u: .022*rng.uniform(-1,1)*(1-u)**4)
    write("morning",tune)


def effects():
    for name, notes in {"click":[81], "grab":[62,69], "buckle":[55,62,74],
                        "order":[60,65,69,72], "delivery":[65,69,72,76,77,84],
                        "cash":[76,79,84], "splash":[83,89,86], "snap":[91,84]}.items():
        gap = .10 if name in ("delivery","order") else .055
        s = blank(.44+len(notes)*gap)
        for i,n in enumerate(notes):
            pluck(s,i*gap,n,.35,.42)
        write(name,s)
    for name,base,slide in [("hop",170,260),("bonk",235,-193),("tug",235,170)]:
        s = blank(.26)
        mix(s,0,.26,lambda t,u:sin(T*t*(base+slide*u/2))*sin(math.pi*u)**.5*math.exp(-2*u))
        write(name,s)
    glass = blank(.7)
    for i in range(19):
        at = (i/19)**2*.34
        f = rng.uniform(1100,3650)
        mix(glass,at,.28,lambda t,u:.065*math.exp(-5*u)*(sin(T*t*f)+sin(T*t*f*1.42)) + rng.uniform(-.08,.08)*math.exp(-22*u))
    write("glass",glass)
    hum = blank(1)
    mix(hum,0,1,lambda t,u:(.33*sin(T*t*56)+.27*sin(T*t*112)+.11*sin(T*t*167))*(1+.34*sin(T*t*12)))
    write("motor",hum)
    beep = blank(.39)
    mix(beep,0,.39,lambda t,u:(sin(T*t*311)+.6*sin(T*t*392)+.26*sin(T*t*622))*min(1,u*60,(1-u)*19))
    write("horn",beep)
    spray = blank(1)
    prev = 0
    for i in range(len(spray)):
        prev = prev*.69 + rng.uniform(-.26,.26)
        spray[i] = prev*(1+.19*sin(30*T*i/HZ))
    write("spray",spray)


if __name__ == "__main__":
    melody()
    effects()
