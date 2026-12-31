"""Speaks the street lines with Kokoro (Apache 2.0). Usage: python make_voices.py <model.onnx> <voices.bin> <out dir>"""
import sys, numpy as np, wave
from kokoro_onnx import Kokoro
k = Kokoro(sys.argv[1], sys.argv[2]); O = sys.argv[3]
V = ['bm_george', 'bf_emma', 'bm_lewis', 'bf_isabella', 'bm_daniel', 'bf_alice', 'bm_fable', 'bf_lily']
L = {'cheer': ['Go on!', 'Yes, mate!', "That was mad!", 'Did you see that?', 'Oh, lovely!', 'Do it again!', 'Get in!', 'Brilliant!', 'No way!', 'Sick, that!'],
 'miss': ['Oi! Watch it!', 'Careful!', 'Blimey!', 'Steady on!', 'Mind out!', 'Slow down, will you?', 'Whoa!', 'Excuse me!'],
 'crash': ['Ooh! You all right, mate?', 'Ouch.', 'That looked painful.', 'Are you okay?', "Oh, I felt that.", 'Is he alright?'.replace('he', 'the rider'), 'Up you get.']}
i = 0
for kind, lines in L.items():
    for n, s in enumerate(lines):
        x, sr = k.create(s, voice=V[i % len(V)], speed=1.12, lang='en-gb'); i += 1
        x = np.asarray(x); a = np.flatnonzero(np.abs(x) > .015); x = x[max(a[0]-400, 0):a[-1]+1800]; x = x/np.abs(x).max()*.85
        w = wave.open(f'{O}/v_{kind}{n}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
