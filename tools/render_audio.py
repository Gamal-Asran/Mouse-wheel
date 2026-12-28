"""Regenerate the ride cues with Python and NumPy. Playback only needs Godot."""

import wave
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[1] / "levels/ride_trial/audio"
RATE = 24000
TAU = 2 * np.pi
rng = np.random.default_rng(470)


def clock(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def tone(t, hz):
    return np.sin(TAU * hz * t)


def air(t, center, width):
    # Filtering in the frequency domain makes the noise periodic at the seam.
    bins = np.fft.rfftfreq(len(t), 1 / RATE)
    spectrum = np.fft.rfft(rng.normal(size=len(t)))
    noise = np.fft.irfft(spectrum * np.exp(-((bins - center) / width)**2), len(t))
    return noise / noise.std()


def save(name, sound, peak):
    sound = sound * peak / np.max(np.abs(sound))
    with wave.open(str(OUT / (name + ".wav")), "wb") as wav:
        wav.setparams((1, 2, RATE, 0, "NONE", ""))
        wav.writeframes((sound * 32767).round().astype("<i2").tobytes())


def effects():
    t = clock(5)
    gust = 1 + .19 * tone(t, .4) + .1 * tone(t, 1)
    save("glide", gust * (air(t, 310, 190) + .32 * air(t, 1250, 820)), .16)
    t = clock(4)
    rotor = tone(t, 92) + .38 * tone(t, 184) + .23 * tone(t, 277)
    save("rotor", (rotor + .26 * air(t, 470, 350)) * (1 + .23 * tone(t, 3)), .14)

    t = clock(1.25)
    hit = tone(t, 66) + np.sin(TAU * (81*t - 4*np.exp(-65*t)))
    crack = air(t, 1650, 1500) * np.exp(-55*t)
    rush = air(t, 540, 410) + .44 * air(t, 2200, 1350) + .7 * tone(t, 190 + 170*t)
    sweep = np.maximum(t - .064, 0) * 6
    save("launch", hit*np.exp(-17*t) + .55*crack + 1.7*rush*sweep*np.exp(-sweep), .56)
    t = clock(.38)
    swish = air(t, 390, 240) + .42 * air(t, 1300, 890) + tone(t, 295 - 310*t)
    save("hammer", swish * np.sin(np.pi*t/.38)**3, .26)
    t = clock(.33)
    pop = tone(t, 930 - 2900*t) * np.exp(-31*t)
    u = np.maximum(t - .066, 0)
    save("retry", pop + (tone(u, 1320) + .26*tone(u, 1980))*np.exp(-24*u), .30)


def dance(name, beat, counts, duration):
    mix = np.zeros(round(duration * RATE))

    def strike(at, hz, gain, length, kind="bell"):
        t = clock(length)
        if kind == "kick":
            voice = np.sin(TAU * (57*t - 2.7*np.exp(-42*t)))
        elif kind == "clap":
            voice = air(t, 1900, 1450) * (.8 + .45*tone(t, 74))
        elif kind == "shake":
            voice = air(t, 6800, 2600)
        else:
            harmonic = {"bell": 3.01, "log": 2.64, "bass": 2, "horn": 2}[kind]
            voice = tone(t, hz) + .38*tone(t, hz*harmonic)*np.exp(-9*t)
            if kind == "horn":
                voice = np.tanh(1.7*voice + .27*tone(t, hz*3))
        env = np.minimum(1, t*340) * np.exp(-5*t/length)
        start = round(at * RATE)
        dest = mix[start:start + len(t)]
        dest += (voice * env * gain)[:len(dest)]

    # Common victory pickup over the first downbeat, with a short echo.
    for i, hz in enumerate([392, 523.25, 659.25, 987.77, 1046.5]):
        for delay, gain in [(0, .47), (.15, .095)]:
            strike(i*.106 + delay, hz, gain, .38 if i < 4 else .95, "horn")

    for i in range(counts):
        at = beat*i
        if name == "wood":
            strike(at, 0, .92, .34, "kick")
            strike(at + beat*.52, [392, 523, 659, 587][i % 4], .58, .3, "log")
            strike(at, [131, 196, 165, 147][i % 4], .55, .46, "bass")
            if i % 2:
                strike(at, 0, .42, .19, "clap")
        elif name == "ice":
            # Four phrases. Syncopated bass, hand drums, and a turn fill.
            root = [131, 110, 87.31, 98][i//4 % 4]
            strike(at, 0, .86, .33, "kick")
            strike(at + beat*(.75 if i % 2 else .5), root, .64, .39, "bass")
            if i % 2:
                strike(at, 0, .37, .21, "clap")
            for j in range(4):
                strike(at + beat*j/4, 0, [.08, .04, .16, .06][j], .09, "shake")
            if i % 4 in (0, 3):
                strike(at + beat*.75, 311, .44, .19, "log")
            if i % 4 in (1, 2):
                strike(at + beat*.5, root*6, .34, .45)
                strike(at + beat*.5, root*8, .23, .32)
            if i % 16 >= 14:
                for j in range(3):
                    strike(at + beat*j/3, 220 + 60*j + 35*(i % 2), .43, .16, "log")
        else:
            strike(at, 0, .83, .28, "kick")
            strike(at, 1050 if i % 2 else 1550, .48, .11, "log")
            strike(at + beat/2, 98 * (1.5 if i % 2 else 1), .66, .36, "bass")
            strike(at + beat/2, 0, .18, .12, "shake")

    end = beat * counts
    if name == "time":
        end = 4.72
        for j in range(18):
            strike(3.2 + j*.084, 262 * 2**(j/9), .39, .25)
    for hz in (262, 392, 659, 1046):
        strike(end, hz, .38, duration-end)
    save(name, np.tanh(mix), .44)


if __name__ == "__main__":
    effects()
    dance("wood", .475, 8, 4.35)
    dance("ice", .45, 64, 29.4)
    dance("time", .4, 8, 5.2)
