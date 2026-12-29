# How the realistic street's art is made

Everything in `assets/slice/` comes from these scripts. Run them from the repo root with Python 3.11 and `bpy numpy scipy opencv-python-headless pillow`.
Clone https://github.com/makehumancommunity/mpfb2 beside the repo first: its base body and shape targets are CC0.

| Script | Makes |
|---|---|
| `tex.py [name ...]` | The tiling materials: stone, plaster, timber, tile, steel, mail, leather, cloth |
| `plants.py` | Leaf and flower pictures |
| `knight.py`, `goblin.py` | The bodies, clothes and armour, fitted to the game's 55-bone skeleton (`skel.json`), with their skin |
| `gear.py` | Sword, shield, cleaver, club |
| `sky.c`, then `skyout.py 4096 assets/slice/sky_day.webp` | The sky: `gcc -O3 -march=native -ffast-math sky.c -o /tmp/sky -lm -lpthread && /tmp/sky 4096 /tmp/sky.raw 7` |

**Using scans instead:** save a scanned material over `assets/slice/textures/<name>_diff.webp`, `_nor_gl.webp` and `_arm.webp`. The names follow Poly Haven's, so nothing else has to change.

The combined street uses only the bodies, gear and their materials from here. The sky, plants and building materials these scripts can also make were replaced by the scans listed in docs/ASSETS.md, and are no longer in `assets/slice/`.
