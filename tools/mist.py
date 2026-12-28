"""Generate three independent seamlessly tiling noise fields for ice mist."""
import numpy as np
from PIL import Image
from pathlib import Path
rng = np.random.default_rng(7814)
size = 512
def channel():
    total = np.zeros((size, size), dtype=np.float32)
    for i in range(7):
        n = 4 << i
        a = rng.normal(size=(n, n))
        p = np.arange(size) * n / size
        j = p.astype(int)
        f = p - j
        f = f*f*f*(f*(f*6-15)+10)
        for axis in range(2):
            a = (a[:,j] * (1-f) + a[:,(j+1)%n] * f).T
        total += a * (0.59**i)
    v = (total-total.mean()) / total.std()
    return np.clip(128+v*45,0,255).astype('uint8')
Image.fromarray(np.stack([channel() for _ in range(3)],axis=2)).save(
    Path(__file__).resolve().parents[1]/'game'/'art'/'mist.png')
