from PIL import Image, ImageDraw
from pathlib import Path
frames = Path(__file__).parent / 'frames'
idxs = [1, 6, 10, 15, 19, 24, 29, 33, 38, 43, 49, 52]
thumbs = []
for i in idxs:
    im = Image.open(frames / f'frame_{i:04d}.jpg').convert('RGB')
    im.thumbnail((252, 544))
    canvas = Image.new('RGB', (252, 574), (15, 23, 42))
    canvas.paste(im, (0, 30))
    d = ImageDraw.Draw(canvas)
    d.text((8, 8), f'{i}s', fill=(255,255,255))
    thumbs.append(canvas)
cols = 4
rows = (len(thumbs)+cols-1)//cols
out = Image.new('RGB', (cols*252, rows*574), (5, 10, 20))
for n, im in enumerate(thumbs):
    out.paste(im, ((n%cols)*252, (n//cols)*574))
out.save(Path(__file__).parent / 'contact-sheet.jpg', quality=88)
print(Path(__file__).parent / 'contact-sheet.jpg')
