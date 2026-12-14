"""Contact sheets of the autotest screenshots, 6 to a sheet: python tools/contact.py <folder>"""
import pathlib, sys
from PIL import Image, ImageDraw
d = pathlib.Path(sys.argv[1]); f = sorted(d.glob('gmgltf_autotest_*.png'))
W = 800
for k in range(0, len(f), 6):
    ims = [Image.open(p).convert('RGB') for p in f[k:k + 6]]
    h = W * ims[0].height // ims[0].width
    s = Image.new('RGB', (W * 2, (h + 18) * 3))
    for i, (p, im) in enumerate(zip(f[k:], ims)):
        x, y = i % 2 * W, i // 2 * (h + 18)
        s.paste(im.resize((W, h)), (x, y + 18)); ImageDraw.Draw(s).text((x + 4, y + 3), p.stem, fill='white')
    s.save(d / f'sheet_{k // 6}.png'); print(d / f'sheet_{k // 6}.png', len(ims), ims[0].size)
