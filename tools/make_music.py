"""Original soundtrack, written as code. Usage: python make_music.py <track> <out dir>   track: garage | dnb | grime"""
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100; rng = np.random.default_rng(7)
def T(d): return np.arange(int(d*R))/R
def flt(x, f, k='low', o=2): return sosfilt(butter(o, np.array(f)/(R/2), k, output='sos'), x)
def nz(d): return rng.standard_normal(int(d*R))
def hz(m): return 440*2**((m-69)/12)
def saw(f, d, det=0.): x = T(d); return sum(2*((f*(1+e)*x+rng.random()) % 1)-1 for e in ([0] if not det else [-det, -det/3, det/3, det]))
def adsr(n, a, d, s, r):
    x = np.arange(n)/R; L = n/R; e = np.minimum(x/a, 1)*(s+(1-s)*np.exp(-np.maximum(x-a, 0)/d)); return e*np.clip((L-x)/r, 0, 1)
# ---- drums
def kick(p=52, l=.32, c=.6): x = T(l); return np.tanh(1.8*np.sin(2*np.pi*np.cumsum(p+150*np.exp(-x/.018))/R)*np.exp(-x/(l*.38)))+c*flt(nz(l), 3500)*np.exp(-x/.004)*.5
def snare(tone=190, l=.22, b=1.): x = T(l); return .7*np.sin(2*np.pi*(tone+60*np.exp(-x/.01))*x)*np.exp(-x/.05)+b*flt(nz(l), [900, 9500], 'band')*np.exp(-x/.075)*.8
def clap(l=.25): x = T(l); e = sum(np.where(x > o, np.exp(-(x-o)/(.008 if o < .025 else .07)), 0) for o in (0, .011, .022, .03)); return flt(nz(l), [900, 5200], 'band')*e*.7
def hat(l=.05, f=7500): x = T(l*2.5); return flt(nz(l*2.5), f, 'high')*np.exp(-x/(l*.6))*.5
def rim(): x = T(.06); return (np.sin(2*np.pi*1750*x)+.6*np.sin(2*np.pi*460*x))*np.exp(-x/.012)*.6
def shaker(l=.07): x = T(l); return flt(nz(l), [5000, 11000], 'band')*np.sin(np.pi*x/l)**2*.35
# ---- instruments
def ep(m, d, v=1.):
    x = T(d); f = hz(m); return v*np.sin(2*np.pi*f*x+1.1*np.exp(-x/.25)*np.sin(2*np.pi*f*x)+.35*np.exp(-x/.05)*np.sin(2*np.pi*f*7*x))*adsr(len(x), .004, .5, .25, .05)
def organ(m, d): x = T(d); f = hz(m); return (np.sin(2*np.pi*f*x)+.6*np.sin(4*np.pi*f*x)+.35*np.sin(6*np.pi*f*x)*np.exp(-x/.06))*adsr(len(x), .003, .12, .35, .03)
def pad(m, d, c=1400): return flt(saw(hz(m), d, .006), c)*adsr(int(d*R), .35, 1, .8, .4)*.5
def strs(m, d): return flt(saw(hz(m), d, .009), [180, 4200], 'band')*adsr(int(d*R), .012, .18, .35, .06)
def warp(m, d, g=0.):     # garage bass: sine with a fast formant and glide
    x = T(d); f = hz(m)*2**(g*np.exp(-x/.04)/12); p = 2*np.pi*np.cumsum(f)/R; return np.tanh(1.6*np.sin(p)+.7*np.sin(2*p+2.2*np.exp(-x/.09)*np.sin(p)))*adsr(len(x), .004, .3, .7, .03)
def reese(m, d, c0=300, c1=900):
    x = T(d); s = saw(hz(m), d, .011)+saw(hz(m), d, .017); n = 24; o = np.zeros(len(x)); seg = np.array_split(np.arange(len(x)), n)
    a = flt(s, c0); b = flt(s, c1); w = .5+.5*np.sin(2*np.pi*x/d*2-np.pi/2); return np.tanh((a*(1-w)+b*w)*.6)*adsr(len(x), .01, 1, .9, .03)+.8*np.sin(2*np.pi*hz(m-12 if m > 40 else m)*x)*adsr(len(x), .01, 1, .9, .03)
def square(m, d, c=700, g=0.): x = T(d); f = hz(m)*2**(g*np.exp(-x/.05)/12); p = np.cumsum(f)/R % 1; return np.tanh(1.5*flt(np.where(p < .5, 1., -1.), c))*adsr(len(x), .004, .25, .75, .02)
def pluck(m, d): x = T(d); return flt(np.where((hz(m)*x % 1) < .25, 1., -1.), 3800)*np.exp(-x/.13)*.6

class Song:
    def __init__(s, bpm, bars, swing=0.):
        s.st = 60/bpm/4; s.bars = bars; s.n = int(bars*16*s.st*R); s.sw = swing; s.bus = {}
    def put(s, bus, bar, step, x, g=1., pan=0.):
        b = s.bus.setdefault(bus, np.zeros((2, s.n))); at = (bar*16+step+(s.sw if int(step) % 2 and step == int(step) else 0))*s.st; i = int(at*R)
        k = np.arange(i, i+len(x)) % s.n     # tails wrap, so the track loops without a seam
        np.add.at(b[0], k, x*g*np.sqrt((1-pan)/2)*1.414); np.add.at(b[1], k, x*g*np.sqrt((1+pan)/2)*1.414)
    def duck(s, bus, hits, d=.16, amt=.75):
        e = np.ones(s.n); c = 1-amt*np.exp(-T(d*3)/d)
        for h in hits: i = int(h*s.st*R); k = np.arange(i, i+len(c)) % s.n; e[k] = np.minimum(e[k], c)
        s.bus[bus] *= e
    def echo(s, bus, steps, fb=.45, wet=.35):
        b = s.bus[bus]; y = b.copy(); d = int(steps*s.st*R); q = b
        for i in range(1, 6): q = np.roll(q, d, 1)[::-1]*fb; y += q*wet/fb
        s.bus[bus] = y
    def verb(s, bus, l=1.6, wet=.25):
        ir = np.stack([flt(nz(l), [250, 6000], 'band')*np.exp(-T(l)/(l/5)) for _ in 'lr']); ir /= np.sqrt((ir**2).sum(1, keepdims=True)); b = s.bus[bus]
        w = np.stack([fftconvolve(np.concatenate([b[c][-len(ir[c]):], b[c]]), ir[c])[len(ir[c]):len(ir[c])+s.n] for c in (0, 1)]); s.bus[bus] = b+wet*w
    def mix(s, path, g):
        m = sum(s.bus[k]*g.get(k, 1) for k in s.bus); m = np.stack([flt(c, 28, 'high') for c in m]); m /= np.percentile(np.abs(m), 99.7); m = np.tanh(m*.95)*.82
        with sf.SoundFile(path, 'w', R, 2, format='OGG', subtype='VORBIS') as f:   # in blocks: one large write crashes the encoder
            for i in range(0, m.shape[1], 8192): f.write(m.T[i:i+8192].copy())

def garage(o):
    s = Song(132, 32, .30); K, SN, H, OH, RM, SH = kick(54, .3), snare(210, .18, .7), hat(.03), hat(.12, 6500), rim(), shaker(); CL = clap()
    ch = [[53, 60, 63, 67, 70], [51, 58, 62, 65, 70], [49, 56, 60, 63, 68], [48, 55, 58, 63, 67]]; hits = []
    for b in range(32):
        full = b >= 8 and not 16 <= b < 18; c = ch[b//1 % 4]
        if b >= 4 and b != 15:
            for q in ([0, 10] if b % 2 == 0 else [0, 7, 10]): s.put('k', b, q, K); hits.append(b*16+q)
            for q in (4, 12): s.put('d', b, q, SN, .7); s.put('d', b, q, CL, .6)
            if b % 4 == 3: s.put('d', b, 15, SN, .35)
        for q in range(16):
            if q % 4 == 2: s.put('h', b, q, OH if b >= 4 else H, .5, .15)
            elif q % 2 or q % 4 == 0: s.put('h', b, q, H, .25+.2*(q % 4 == 3), -.2)
            if b >= 8: s.put('h', b, q, SH, .3+.3*(q % 2), .4)
        for q in (3, 6, 11): 
            if b >= 8: s.put('h', b, q, RM, .28, -.4)
        for q, l in [(0, 1.5), (3, 1), (6, 2.2), (11, 1), (14, 1)] if b % 2 == 0 else [(2, 1.2), (5, 1), (8, 2.5), (13, 1.4)]:
            for i, m in enumerate(c[1:]): s.put('e', b, q, ep(m, l*s.st*1.2, .5), .5, -.3+.2*i)
            if full and b >= 16: s.put('o', b, q, organ(c[2]+12, l*s.st), .22, .2)
        if full:
            r = c[0]-24+12*0
            for q, l, m, g in [(0, 1.6, 0, 0), (3, .9, 0, 5), (6, 1, 12, 0), (8, 1.4, 0, -4), (11, .8, 7, 0), (13, 1.6, 0, 7)] if b % 2 == 0 else [(0, 2.4, 0, 0), (5, .8, 12, 0), (7, .8, 0, 12), (10, 2, 0, -3), (14, 1.2, 3, 0)]:
                s.put('b', b, q, warp(r+m, l*s.st, g), .9)
        if b % 8 >= 4 and b >= 8:
            for q, m in [(2, 79), (5, 77), (7, 75), (10, 72), (12, 75)] if b % 2 == 0 else [(1, 70), (4, 72), (9, 75)]: s.put('l', b, q, pluck(m, .3), .3)
    s.verb('e', 1.4, .3); s.echo('l', 3); s.verb('l', 2, .4); s.verb('d', .5, .12); s.duck('b', hits, .09, .6); s.duck('e', hits, .1, .5)
    s.mix(o, {'k': 1.05, 'd': .62, 'h': .30, 'e': .42, 'o': .5, 'b': .62, 'l': .5})

def dnb(o):
    s = Song(174, 40); K, SN, H, RD, G = kick(58, .2, .9), snare(205, .2, 1.1), hat(.025, 8500), hat(.16, 6000), snare(240, .08, .5); hits = []
    ch = [[45, 57, 60, 64, 67], [41, 57, 60, 65, 67], [48, 55, 59, 64, 67], [43, 55, 59, 62, 69]]
    for b in range(40):
        c = ch[b//2 % 4]; drop = b >= 8 and not 24 <= b < 28
        if b >= 4 and not 24 <= b < 26:
            for q in ([0, 10] if b % 4 != 3 else [0, 6, 10]): s.put('k', b, q, K); hits.append(b*16+q)
            for q in (4, 12): s.put('d', b, q, SN); hits.append(b*16+q)
            for q, g in [(7, .3), (9, .35), (15, .28)] + ([(14, .5)] if b % 4 == 3 else []): s.put('d', b, q, G, g, .1)
        for q in range(0, 16, 2 if b >= 4 else 4): s.put('h', b, q, RD if q % 4 == 2 and drop else H, .5, .2)
        for q in range(1, 16, 2): 
            if drop: s.put('h', b, q, H, .22, -.3)
        if b % 2 == 0:
            for i, m in enumerate(c[1:]): s.put('p', b, 0, pad(m, 32*s.st, 1100 if drop else 2000), .35, -.5+.33*i)
        if drop:
            r = c[0]-12 if c[0] > 43 else c[0]
            for q, l, m in ([(0, 6, 0), (6, 3, 0), (10, 2, 3), (12, 4, -2)] if b % 2 == 0 else [(0, 4, 0), (4, 2, 7), (7, 5, 0), (13, 3, 5)]): s.put('b', b, q, reese(r+m, l*s.st*.95, 260, 700+500*(b % 4 == 3)), .8)
        if b >= 16 or b < 8 or 24 <= b < 28:
            for q, m in ([(0, 76), (3, 79), (6, 83), (10, 81), (14, 79)] if b % 4 == 0 else [(2, 76), (6, 74), (11, 72)] if b % 4 == 2 else []): s.put('l', b, q, ep(m, .5, .8), .5)
    s.verb('p', 2.6, .35); s.echo('l', 3, .5, .4); s.verb('l', 2.6, .5); s.verb('d', .45, .1); s.duck('b', hits, .06, .65); s.duck('p', hits, .1, .4)
    s.mix(o, {'k': 1.05, 'd': .85, 'h': .27, 'p': .30, 'b': .55, 'l': .42})

def grime(o):
    s = Song(140, 32); K, CL, SN, H = kick(48, .42, .8), clap(), snare(180, .24, .8), hat(.03, 8000); hits = []
    riff = [[(0, 41), (3, 41), (6, 44), (8, 48), (11, 47), (14, 44)], [(0, 41), (3, 41), (6, 44), (10, 39), (13, 40)]]
    for b in range(32):
        drop = b >= 8 and not 16 <= b < 20
        if b >= 4 and not 16 <= b < 18:
            for q in ([0, 3, 10] if b % 2 == 0 else [0, 6, 11, 14]): s.put('k', b, q, K); hits.append(b*16+q)
            s.put('d', b, 8, CL); s.put('d', b, 8, SN, .7)
            if b % 4 == 3: s.put('d', b, 13, SN, .4); s.put('d', b, 15, SN, .5)
        for q in (0, 2, 3, 6, 8, 10, 11, 14): s.put('h', b, q, H, .35+.2*(q % 4 == 0), .25*(-1)**q)
        if b % 4 == 3:
            for q in np.arange(12, 16, .5): s.put('h', b, float(q), H, .3)
        if drop:
            for i, (q, m) in enumerate(riff[b % 2]): s.put('b', b, q, square(m-12, 2.4*s.st, 520+260*(i % 3), 7 if i == 3 else 0), .8)
        if b < 8 or b >= 12:
            for q, m in [(0, 65), (3, 68), (6, 72), (8, 71), (12, 68)] if b % 2 == 0 else [(0, 65), (3, 68), (6, 63), (10, 64)]:
                s.put('s', b, q, strs(m, 1.8*s.st)+.7*strs(m-12, 1.8*s.st), .4, -.25); s.put('s', b, q, strs(m+7, 1.8*s.st), .16, .35)
        if b >= 20 or 4 <= b < 8:
            for q, m in [(2, 84), (4, 80), (7, 77), (10, 79), (13, 80)]: s.put('l', b, q, pluck(m, .25), .28)
    s.verb('s', 1.3, .3); s.echo('l', 3); s.verb('d', .6, .16); s.duck('b', hits, .09, .5)
    s.mix(o, {'k': 1.1, 'd': .75, 'h': .28, 'b': .5, 's': .48, 'l': .4})
globals()[sys.argv[1]](f'{sys.argv[2]}/m_{sys.argv[1]}.ogg')
