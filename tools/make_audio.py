"""Synthesises every original sound into assets/audio/. Needs numpy + ffmpeg."""
import numpy as np, os, subprocess, wave
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio"); SR = 32000
rng = np.random.default_rng(3)
def t(d): return np.arange(int(SR*d))/SR
def f(m): return 440*2**((m-69)/12)
def write(n, x, peak=.6):
    x = x/max(1e-9, np.abs(x).max())*peak
    p = os.path.join(OUT, n+".wav")
    with wave.open(p, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype("<i2").tobytes())
    return p
def tone(freq, d, dec=5, h=(1, .35, .12)): 
    x = t(d); return sum(a*np.sin(2*np.pi*freq*(k+1)*x)*np.exp(-x*dec*(1+k*.7)) for k, a in enumerate(h))*np.minimum(1, x*300)
def lp(x, n): return np.convolve(x, np.ones(n)/n, "same")
def seq(notes, d, gap, **k):
    o = np.zeros(int(SR*(gap*len(notes)+d)))
    for i, m in enumerate(notes): a = tone(f(m), d, **k); s = int(SR*gap*i); o[s:s+len(a)] += a
    return o
write("door", seq([88, 83], .7, .13, dec=6), .4); write("cash", seq([91, 96, 100], .45, .07, dec=9), .35)
write("pop", seq([79], .12, 0, dec=30), .4); write("ding", seq([84, 91], .6, .08, dec=7), .4); write("star", seq([72, 76, 79, 84, 88], .9, .12, dec=4), .45)
write("place", tone(150, .16, 25) + .3*lp(rng.normal(size=int(SR*.16)), 12)*np.exp(-t(.16)*40), .5)
write("cup", seq([98, 103], .16, .05, dec=26), .3)
x = t(.4); write("sweep", lp(rng.normal(size=len(x)), 5)*np.sin(np.pi*x/.4)**2, .22)
x = t(1.6); write("pour", (lp(rng.normal(size=len(x)), 9)+.25*np.sin(2*np.pi*(320+190*x)*x))*np.minimum(1, x*6)*np.minimum(1, (1.6-x)*5), .2)
x = t(2.0); write("purr", lp(rng.normal(size=len(x)), 40)*(.5+.5*np.sin(2*np.pi*25*x))**2*(.6+.4*np.sin(2*np.pi*.9*x))*np.sin(np.pi*x/2), .5)
def meow(n, base, d):
    x = t(d); u = x/d; fr = base*(1+.35*np.sin(np.pi*u**.7)); ph = 2*np.pi*np.cumsum(fr)/SR
    fm = 900+900*np.sin(np.pi*u); o = sum(np.sin(k*ph)*np.exp(-((k*fr-fm)/650)**2)*(1/k**.3) for k in range(1, 9))
    write(n, (o+.25*np.sin(ph))*np.sin(np.pi*np.minimum(1, u*1.05))**.7, .3)
meow("meow0", 520, .5); meow("meow1", 660, .38); meow("meow2", 430, .62)
# music: soft piano over warm pads, 16 bars at 76 bpm, loops seamlessly
beat = 60/76; bars = 16; N = int(SR*beat*4*bars); m = np.zeros(N)
def add(at, s, g):
    i = (int(at*SR) + np.arange(len(s))) % N; np.add.at(m, i, s*g)
def piano(n, d): 
    x = t(d); q = f(n); return sum(a*np.sin(2*np.pi*q*k*(1+.0004*k*k)*x)*np.exp(-x*(1.3+.6*k)) for k, a in ((1, 1), (2, .4), (3, .16), (4, .07)))*np.minimum(1, x*120)*np.minimum(1, (d-x)*8)
ch = [(53, 57, 60, 64), (52, 55, 60, 62), (50, 53, 57, 60), (48, 52, 55, 59), (53, 57, 60, 64), (55, 59, 62, 65), (48, 55, 59, 64), (48, 52, 57, 60)]
mel = [[(0, 76), (1.5, 74), (2, 72)], [(0, 71), (2, 67)], [(0, 69), (1, 72), (2.5, 74)], [(0, 71)], [(0, 72), (1.5, 76), (3, 77)], [(0, 74), (2, 71)], [(0, 72), (1, 71), (2, 67)], []]
for b in range(bars):
    s = b*4*beat; c = ch[b % 8]; add(s, piano(c[0]-12, 3.2), .5)
    for k, i in enumerate((0, 2, 1, 3, 2, 1, 3, 2) if b % 2 else (0, 1, 2, 3, 2, 3, 1, 2)): add(s+k*beat/2+rng.uniform(0, .012), piano(c[i], 1.7), .2+.04*(k == 0))
    x = t(4*beat+.6); e = np.minimum(1, x*1.2)*np.minimum(1, (x[-1]-x)*1.6)
    for n in c: add(s, np.sin(2*np.pi*f(n)*x+.6*np.sin(2*np.pi*.3*x))*e, .035)
    for o, n in mel[b % 8]:
        if b >= 8 and rng.random() < .35: n += 12 if n < 72 else -5 if (n-5) % 12 in (0, 2, 4, 5, 7, 9, 11) else 0
        add(s+o*beat, piano(n, 2.4), .34)
d = int(SR*.19); m = m + .22*np.roll(m, d) + .12*np.roll(m, 2*d+300)
p = write("music", m, .55); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "2", p[:-3]+"ogg"], check=True); os.remove(p)
