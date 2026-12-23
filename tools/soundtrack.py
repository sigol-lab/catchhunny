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


def country_lane():
    """Five verses. An acoustic answer arrives every other four bars."""
    beat = .64
    song = blank(40*beat*4)
    harmony = [(40, 55, 59, 62, 67), (45, 55, 59, 61, 64),
               (38, 54, 57, 61, 64), (43, 54, 57, 59, 62),
               (42, 52, 57, 61, 64), (35, 54, 57, 59, 62),
               (40, 55, 57, 59, 62), (33, 52, 55, 59, 61)]
    melody_a = [[71, 74, 78, 76], [73, 71, 69, 0], [69, 71, 73, 74], [71, 0, 66, 67],
                [69, 0, 73, 76], [74, 71, 66, 0], [67, 69, 71, 74], [73, 71, 69, 0]]
    melody_b = [[67, 71, 76, 0], [76, 73, 71, 0], [78, 0, 76, 73], [71, 69, 67, 66],
                [64, 0, 69, 73], [74, 0, 69, 66], [67, 69, 67, 64], [64, 67, 69, 0]]
    for bar in range(40):
        section = bar//8
        start = 4*beat*bar
        bass, *notes = harmony[bar%8]
        pluck(song, start, bass, .30, 1.52, True)
        if section != 2:
            pluck(song, start+2*beat, bass+7, .18, 1.0, True)
        order = [0, 1, 2, 3, 1, 2] if bar%2 == 0 else [0, 2, 1, 3, 2, 0]
        for j, index in enumerate(order):
            at = [0.00, .56, 1, 1.55, 2.56, 3.08][j]
            pluck(song, start+beat*at, notes[index], .13, 1.32)
        voice = melody_b if section in [1, 3] else melody_a
        if section != 2 or bar%4 == 3:
            for j, pitch in enumerate(voice[bar%8]):
                if pitch:
                    at = start+beat*[.08, .60, 1.63, 2.54][j]
                    pluck(song, at, pitch, .18, .98, section in (0, 3))
                    if j in [0, 3] and section in [1, 4]:
                        pluck(song, at+.023, pitch-12, .09, .72)
        if section in [1, 3, 4]:
            for j in range(4):
                mix(song, start+j*beat, .143, lambda t,u:.088*sin(T*t*(101-46*u))*math.exp(-5*u))
                mix(song, start+(j+.55)*beat, .097, lambda t,u:.017*rng.uniform(-1,1)*sin(math.pi*u)**3)
        if bar%4 == 2:
            for k, note in enumerate(notes):
                pluck(song, start+(2.85+.28*k)*beat, note+12, .073, .56)
    write("lane", song)


def evening():
    """Gentle three-beat music and small bell harmonics for the house."""
    beat = .825
    song = blank(24*3*beat)
    chords = [(36, 55, 59, 62, 64), (35, 55, 59, 62, 67),
              (33, 55, 57, 60, 64), (31, 52, 55, 59, 62),
              (29, 53, 57, 60, 64), (28, 52, 55, 60, 64),
              (26, 50, 53, 57, 60), (31, 53, 57, 59, 62)]
    for bar in range(24):
        start = 3*beat*bar
        chord = chords[bar%8]
        pluck(song, start, chord[0], .25, 2, True)
        for j, note in enumerate(chord[1:]):
            pluck(song, start+(.19+.44*j)*beat, note, .11, 2.23)
        pluck(song, start+1.98*beat, chord[1], .09, 1.55)
        if bar//8 != 1:
            for j, index in enumerate([4, 3, 2] if bar%3 else [2, 3, 4]):
                note = chord[index]+12
                at = start+[0.1, .98, 1.51][j]*beat
                pluck(song, at, note, .093, 1.41, True)
                pluck(song, at+.26, note+12, .018, 1.75)
    write("fireflies", song)


def workshop():
    for name, duration, tone in [("slide",.83,144),("drag",.59,87)]:
        pcm = blank(duration)
        filtered = 0
        for i in range(len(pcm)):
            t, u = i/HZ, i/len(pcm)
            filtered = .83*filtered+rng.uniform(-.08,.08)
            wheel = (1+sin((12-5*u)*T*t)*.52)
            rumble = .071*sin(T*t*(tone-22*u)+.14*sin(16*T*t))
            pcm[i] = (filtered+rumble)*wheel*sin(math.pi*u)**.74*(1.21-u)
        if name == "slide":
            for i in [0.0,.068,.153,.281,.462]:
                mix(pcm,i,.13,lambda t,u:.21*math.exp(-6*u)*(sin(T*t*194)+.45*sin(T*t*426)))
        write(name, pcm)


def fire():
    """Soft burning wood, separate steam. Warm up the filter state over
    one period so the seam stays quiet even under a held nozzle."""
    dice = random.Random(35291)
    for steam, length in [(False, 9.4), (True, 3.73)]:
        track = blank(length)
        size = len(track)
        noise = [dice.uniform(-1, 1) for _ in range(size)]
        low = mid = air = slow = 0.0
        for i in range(-size, size):
            white = noise[i]
            low += .031 * (white - low)
            slow += .008 * (low - slow)
            mid += .196 * (white - mid)
            air += .720 * (white - air)
            if i < 0:
                continue
            t = T * i / size
            swell = .8 + .11*sin(2*t) + .07*sin(5*t+2) + .04*sin(17*t+1)
            if steam:
                track[i] = ((air-mid)*.32 + (mid-low)*.4)*swell*(1+.06*sin(43*t))
            else:
                track[i] = (low-slow)*.84*swell + (mid-low)*.094 + .006*(white-air)
        if not steam:
            for _ in range(85):
                start = dice.random()*length
                for j in range(dice.randrange(1, 5)):
                    freq = dice.uniform(440, 3190)
                    gain = (dice.random()**3*.52+.04) / (1+j*.63)
                    def pop(t, u):
                        snap = .44*sin(T*freq*t*(1-.055*u)) + .64*dice.uniform(-1, 1)
                        return gain * (1-math.exp(-6100*t)) * math.exp(-9*u) * snap
                    mix(track, start, dice.uniform(.014, .087), pop)
                    start += dice.uniform(.007, .043)
        write("quench" if steam else "hearth", track)


if __name__ == "__main__":
    melody()
    effects()
    workshop()
    country_lane()
    evening()
    fire()
