"""Synthesises every sound effect. Usage: python make_sfx.py <out dir>"""
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100; O = sys.argv[1]; rng = np.random.default_rng(3)
def t(d): return np.arange(int(d*R))/R
def noise(d): return rng.standard_normal(int(d*R))
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo/(R/2), min(hi/(R/2), .99)], 'band', output='sos'), x)
def lp(x, f, o=2): return sosfilt(butter(o, f/(R/2), 'low', output='sos'), x)
def hp(x, f, o=2): return sosfilt(butter(o, f/(R/2), 'high', output='sos'), x)
def env(n, a, d): x = np.arange(n)/R; return np.minimum(x/max(a,1e-5), 1)*np.exp(-np.maximum(x-a, 0)/d)
def save(n, x, peak=.8):
    x = np.asarray(x); x = x/np.max(np.abs(x))*peak
    sf.write(f'{O}/{n}.ogg', x if x.ndim == 1 else x.T, R, format='OGG', subtype='VORBIS')
def loop(x, f=.35):
    n = int(f*R); w = np.linspace(0, 1, n); y = x[..., :-n].copy()   # equal power crossfade so that the loop has no seam
    y[..., :n] = x[..., :n]*np.sqrt(w) + x[..., -n:]*np.sqrt(1-w); return y
def modes(d, fs, ds, amps):
    x = t(d); return sum(a*np.sin(2*np.pi*f*x+rng.uniform(0, 6))*np.exp(-x/k) for f, k, a in zip(fs, ds, amps))
def room(x, d=.5, wet=.25, lo=300, hi=5000):
    ir = bp(noise(d), lo, hi)*np.exp(-t(d)/(d/5)); ir /= np.sqrt(np.sum(ir**2)); y = np.pad(x, (0, len(ir)))
    return y + wet*fftconvolve(x, ir)[:len(y)] if len(fftconvolve(x, ir)) >= len(y) else y + wet*np.pad(fftconvolve(x, ir), (0, len(y)-len(x)-len(ir)+1))

# ---- tyres and bicycle
x = bp(noise(4), 90, 900)*(1+.5*lp(noise(4), 14)*12) + .35*bp(noise(4), 1200, 4200); save('roll', loop(x), .6)
x = bp(noise(4), 900, 6500)*(1+.6*lp(noise(4), 9)*14)+.3*bp(noise(4), 200, 700); save('roll_wet', loop(x), .55)
d = 2.0; x = np.zeros(int(d*R)); step = int(R/30)
for i in range(0, len(x)-2000, step): x[i:i+700] += modes(700/R, [3100, 4700, 7200], [.002, .0015, .001], [1, .7, .4])*rng.uniform(.8, 1.1)
save('freehub', x[:(len(x)//step)*step], .5)
x = np.zeros(int(1.5*R))
for i in range(36): k = int(i*R*1.5/36); q = modes(.02, rng.uniform(1500, 5200, 4), [.004]*4, [1, .6, .5, .3])*rng.uniform(.4, 1); x[k:k+len(q)] += q[:len(x)-k]
save('chain', x + .05*bp(noise(1.5), 2000, 6000), .35)
x = bp(noise(3), 600, 3800)*(1+.8*np.sin(2*np.pi*(430+40*lp(noise(3), 5)*20)*t(3))) + .5*np.sin(2*np.pi*np.cumsum(620+500*lp(noise(3), 8)*8)/R)*(.5+.5*lp(noise(3), 12)*9); save('skid', loop(x), .5)
save('brake', loop(bp(noise(2), 1800, 5200)+.4*np.sin(2*np.pi*1480*t(2))*(1+lp(noise(2), 20)*6)), .3)
x = noise(.22)*env(int(.22*R), .002, .03); save('pop', lp(x, 1600)+1.3*np.sin(2*np.pi*np.cumsum(190*np.exp(-t(.22)/.05)+60)/R)*np.exp(-t(.22)/.05), .7)
for i in range(3):
    n = int(.5*R); a = 1.6*np.sin(2*np.pi*np.cumsum((120-12*i)*np.exp(-t(.5)/.05)+48)/R)*np.exp(-t(.5)/.09) + lp(noise(.5), 900)*env(n, .001, .035)*.9
    a += modes(.5, [340+30*i, 890, 1730, 2650], [.05, .035, .02, .015], [.22, .14, .10, .07]) + bp(noise(.5), 2000, 7000)*env(n, .001, .012)*.25; save(f'land{i}', a, .8)
def scrape(base, q, d=3): 
    m = 1+.7*lp(noise(d), 25)*8; x = bp(noise(d), 500, 7000)*.35
    for f, a in base: x += a*bp(noise(d), f*(1-q), f*(1+q), 1)*3
    return loop(x*m)
save('grind_metal', scrape([(1180, 1), (2130, .8), (3420, .7), (5200, .5)], .012), .55)
save('grind_stone', loop(bp(noise(3), 250, 2600)*(1+.9*lp(noise(3), 60)*4)+.5*scrape([(900, .4), (1900, .3)], .05, 3.35)[:int(3*R)]), .55)
save('grind_on', modes(.5, [1180, 1890, 2870, 4310, 6100], [.16, .12, .09, .06, .03], [1, .8, .6, .4, .3])+bp(noise(.5), 800, 6000)*env(int(.5*R), .001, .02), .6)
def clatter(d, k, fs):
    x = np.zeros(int(d*R)); at = 0
    for i in range(k):
        q = modes(.35, np.array(fs)*rng.uniform(.85, 1.2), rng.uniform(.03, .12, len(fs)), rng.uniform(.3, 1, len(fs)))+lp(noise(.35), 2500)*env(int(.35*R), .001, .02); j = int(at*R)
        x[j:j+len(q)] += q[:len(x)-j]*(.95**(i*2.2)); at += rng.uniform(.04, .16)*(1+i*.1)
        if at > d-.02: break
    return x
save('crash_bike', clatter(1.5, 9, [310, 720, 1310, 2240, 3600]), .7)
save('crash_body', np.sin(2*np.pi*np.cumsum(95*np.exp(-t(.5)/.06)+42)/R)*np.exp(-t(.5)/.1)*1.4+lp(noise(.5), 500)*env(int(.5*R), .002, .07)+bp(noise(.5), 900, 3500)*env(int(.5*R), .01, .09)*.15, .8)
save('bar_whoosh', bp(noise(.35), 500, 2600)*np.sin(np.pi*np.minimum(t(.35)/.35, 1))**2, .35)
save('splash', bp(noise(.6), 700, 8000)*env(int(.6*R), .01, .13)*(1+lp(noise(.6), 40)*6), .45)
save('prop_plastic', modes(.4, [210, 480, 910], [.05, .04, .02], [1, .7, .4])+lp(noise(.4), 1500)*env(int(.4*R), .001, .02), .6)
save('prop_metal', clatter(.8, 4, [430, 970, 1800, 2700]), .55)
# ---- interface
save('tick', modes(.07, [1350, 2700], [.012, .006], [1, .3]), .3)
save('select', modes(.16, [660, 990], [.05, .04], [1, .5]), .35)
b = np.concatenate([modes(.09, [784, 1568], [.06, .03], [1, .3]), modes(.35, [1175, 2350], [.12, .05], [1, .3])]); save('done', b, .4)
save('fail', np.concatenate([modes(.12, [330, 660], [.07, .03], [1, .3]), modes(.35, [247, 494], [.12, .05], [1, .3])]), .4)
# ---- city
d = 12
def wide(f): return np.stack([f(), f()])
def city():
    x = lp(noise(d+1), 180)*1.6*(1+lp(noise(d+1), .4)*60)+bp(noise(d+1), 200, 900)*.18; return x
save('city', loop(wide(city), .9), .5)
def river():
    x = np.zeros(int((d+1)*R))
    for k in range(5): x += bp(noise(d+1), 250+k*180, 500+k*420)*np.clip(.4+np.sin(2*np.pi*(.11+.05*k)*t(d+1)+rng.uniform(0, 6)), 0, 2)*.5
    return x
save('river', loop(wide(river), .9), .35)
def rain():
    x = hp(noise(8), 1800)*.35+bp(noise(8), 400, 1800)*.2
    for i in rng.integers(0, len(x)-900, 1400): q = modes(.012, [rng.uniform(1500, 6500)], [.002], [rng.uniform(.2, 1.4)]); x[i:i+len(q)] += q
    return x
save('rain', loop(wide(rain), .5), .5)
def babble():
    x = np.zeros(int((d+1)*R))
    for v in range(14):      # voiced syllables through moving formants, with no words
        f0 = rng.choice([105, 120, 135, 190, 210, 230])*rng.uniform(.9, 1.1); at = rng.uniform(0, 1)
        while at < d+.5:
            l = rng.uniform(.09, .24); q = t(l); g = np.sign(np.sin(2*np.pi*np.cumsum(f0*(1+.12*np.sin(2*np.pi*rng.uniform(1, 3)*q)))/R))*.5
            f1 = rng.uniform(320, 780); f2 = rng.uniform(900, 2200); g = bp(g, f1*.8, f1*1.25, 1)+.6*bp(g, f2*.85, f2*1.15, 1); g *= np.sin(np.pi*q/l); j = int(at*R)
            x[j:j+len(g)] += g[:len(x)-j]*rng.uniform(.3, 1); at += l+(rng.uniform(.02, .08) if rng.random() < .8 else rng.uniform(.5, 2))
    return fftconvolve(x, bp(noise(.6), 200, 3000)*np.exp(-t(.6)/.12))[:len(x)]
save('babble', loop(wide(babble), .8), .5)
# ---- vehicles: one engine loop for each kind, pitch follows speed
def engine(f, cyl, rough, bright, d=3.0):
    n = round(f*d); f = n/d; x = t(d); y = np.zeros(len(x)); j = np.cumsum(1+rough*lp(noise(d), 30)*4)/R
    for h in range(1, 26): y += np.sin(2*np.pi*f*h*x+rng.uniform(0, 6))*(1/h**bright)*(1.5 if h % cyl == 0 else .6)
    y *= 1+.35*np.sin(2*np.pi*f/2*2*x)+rough*lp(noise(d), 60)*2; k = loop(np.concatenate([y, y[:int(.35*R)]]))
    a = loop(bp(noise(d+.36), 150, 1500))[:len(k)]; return np.tanh(k*.6)+.15*np.pad(a, (0, len(k)-len(a)))
save('eng_bus', engine(34, 3, .5, .75), .6); save('eng_taxi', engine(42, 2, .5, .8), .5); save('eng_car', engine(55, 2, .25, 1.05), .45); save('eng_moto', engine(78, 1, .3, .7), .5)
save('tyres', loop(bp(noise(3), 300, 2200)*(1+lp(noise(3), 6)*10)), .5)
def horn(fs, d): x = t(d); y = sum(np.tanh(3*np.sin(2*np.pi*f*x)) for f in fs); e = np.minimum(x/.015, 1)*np.minimum((d-x)/.05, 1); return room(bp(y, 250, 4500)*e, .6, .3)
save('horn_car', horn([392, 494], .45), .6); save('horn_bus', horn([233, 294], .8), .7)
x = t(6); f = 950+350*np.sin(2*np.pi*.3333*x-np.pi/2); s = np.tanh(2.5*np.sin(2*np.pi*np.cumsum(f)/R)); save('siren', bp(s, 500, 3500), .5)
# ---- Westminster Quarters (traditional) for the clock tower, and the hour bell
def bell(f, d, k=1.): return modes(d, np.array([.5, 1, 1.19, 1.5, 2, 2.51, 2.66, 3.01, 4.1])*f, np.array([4, 2.6, 1.8, 1.4, 1.3, .7, .6, .5, .3])*k, [.5, 1, .55, .3, .6, .25, .2, .2, .12])
N = {'G': 415.3, 'F': 370, 'E': 329.6, 'B': 246.9}
seq = ['GFEB', 'EGFB']; x = np.zeros(int(15*R)); at = 0
for s in seq:
    for i, c in enumerate(s): q = bell(N[c], 5)*(1 if i < 3 else 1.1); j = int(at*R); x[j:j+len(q)] += q[:len(x)-j]; at += .85 if i < 3 else 1.9
save('chime', room(x, 1.6, .5, 200, 2500), .6)
