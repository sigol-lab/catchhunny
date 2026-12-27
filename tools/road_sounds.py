"""Rebuild the deterministic engine and tyre Foley loops (no music)."""
from array import array
from pathlib import Path
import math
import random
import sys
import wave

OUT = Path(__file__).resolve().parents[1] / "sounds"
SAMPLE = 24000
LENGTH = SAMPLE * 2
LAP = SAMPLE // 8


def samples(kind):
    random0 = random.Random(745 + kind)
    bass = medium = presence = thump = rasp = air = 0.0
    contact = 0.0
    out = []
    for i in range(LENGTH + LAP):
        t = i / SAMPLE
        n = random0.random() * 2 - 1
        bass += .036 * (n - bass)
        medium += .22 * (n - medium)
        presence += .57 * (n - presence)
        air += .0025 * (abs(n) - air)
        if random0.random() < [.001, .009, .0041, .0026, .003, .0008, .001][kind]:
            contact += random0.random() ** 2
        contact *= [.988, .991, .995, .997, .998, .999, .990][kind]
        thump += .051 * (contact - thump)
        rasp += .014 * (medium - rasp)
        high = presence - medium
        rumble = medium - bass
        slow = bass - rasp
        if kind == 0:
            v = (slow * 2.9 + rumble * .3 + high * .11) * (.94 + air * .15 + thump * .2)
        elif kind == 1:
            v = (rumble * .28 + bass * .63 + contact * (high * 1.1 + rumble * 1.9)) + .8 * (contact - thump)
        elif kind == 2:
            v = (bass * 1.38 + rumble * .19 + thump * (high * .41 + rumble * .16)) * (.8 + .4 * contact)
        elif kind == 3:
            v = (presence - bass) * (.62 + thump * .59) + high * (.47 + 1.43 * contact) + .6 * bass
        elif kind == 4:
            v = (abs(air) + .3) * (slow * 1.74 + rumble * .37 + contact * (medium + high * .56))
        elif kind == 5:
            swell = .63 + .34 * math.sin(4 * math.pi * t + 1.41 * math.sin(2 * math.pi * t))
            v = swell * (bass * 1.65 + medium * .5 + high * .48 + 2.6 * rasp) + contact * presence * .41
        else:
            # Short paired pressure pulses, plus aperiodic exhaust and mechanical lash.
            phase = (t * 32 + .013 * math.sin(5 * math.pi * t)) % 1
            impulse = math.exp(-phase * 10) - .38 * math.exp(-((phase - .24) * 13) ** 2)
            v = 1.76 * impulse * (.69 + bass) + bass * .68 + 2.86 * rasp + .034 * high
        out.append(math.tanh(v))
    for i in range(LAP):
        x = .5 - .5 * math.cos(math.pi * i / LAP)
        out[i] = out[i] * x + out[i + LENGTH] * (1 - x)
    del out[LENGTH:]
    mean = sum(out) / LENGTH
    rms = math.sqrt(sum((k - mean) ** 2 for k in out) / LENGTH)
    peak = max(abs(k - mean) for k in out)
    scale = min(.14 / rms, .915 / peak)
    pcm = array("h", (round((k - mean) * scale * 32767) for k in out))
    if sys.byteorder != "little":
        pcm.byteswap()
    return pcm


def main():
    for kind, name in enumerate(("paved", "gravel", "grass", "wet", "snow", "wake", "diesel")):
        pcm = samples(kind)
        with wave.open(str(OUT / f"drive_{name}.wav"), "wb") as output:
            output.setnchannels(1)
            output.setsampwidth(2)
            output.setframerate(SAMPLE)
            output.writeframes(pcm.tobytes())
        print(name, len(pcm), min(pcm), max(pcm))


if __name__ == "__main__":
    main()
