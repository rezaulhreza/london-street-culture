"""Blender stores the full local path inside every file it saves. This blanks it. python clean_blend.py <files>"""
import re, subprocess, sys
for f in sys.argv[1:]:
    raw = subprocess.run(['zstd', '-dcq', f], check=True, capture_output=True).stdout
    out = re.sub(rb'/(?:Users|private|home)/[^\0]{4,1000}', lambda m: bytes(len(m[0])), raw)
    assert len(out) == len(raw)
    if out != raw:
        open(f, 'wb').write(subprocess.run(['zstd', '-10', '-cq'], input=out, check=True, capture_output=True).stdout)
        print('cleaned', f)
