"""Black, grey and maroon pictures for the towels of room 1207, from the white ones inside the .glb files.
towels_paint.luau puts them on."""
import json, struct, io, os
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
COLOURS = {'Black': (92, 90, 91), 'Grey': (52, 51, 52), 'Maroon': (78, 13, 20)}  # black and maroon are see-through over black
os.makedirs(HERE + '/towel-colours', exist_ok=True)
for name in ('TowelStack', 'TowelRolls', 'TowelDropped', 'TowelLong'):
    b = open(f'{HERE}/{name}.glb', 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); blob = b[28 + n:]
    v = g['bufferViews'][g['images'][0]['bufferView']]
    im = Image.open(io.BytesIO(blob[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']])).convert('RGB')
    a = np.asarray(im).astype(float) / 255
    a = np.clip(a / np.percentile(a, 90), 0, 1.1)
    for colour, rgb in COLOURS.items():
        if name == 'TowelDropped' and colour == 'Maroon':
            continue  # crumpled and red would look like flesh
        # Stripes and spirals stand out more than on white.
        out = np.clip(a ** 1.7 * np.array(rgb) + .5, 0, 255).astype('uint8')
        Image.fromarray(out).save(f'{HERE}/towel-colours/{name}{colour}.png')
    print(name, g['images'][0]['name'], im.size)
