# Asset manifest
| Asset | Creator | Source | License | Changes |
|---|---|---|---|---|
| Two rigged human models and skin textures | Cat Prisbrey | github.com/fruitiestpunch/cats-godot4-modular-souls-like-template | Unlicense / CC0 | Materials replaced. Tunic, skirt, belt, bracers, boots, mantle and hood added |
| Animation library, 80+ clips | Cat Prisbrey | same | Unlicense / CC0 | Retimed to the combat data. Walk, jog and sprint reworked to stand upright (assets/anim/Gaits.res) |
| Steps, swings, hits, cloth, creaks, voices, fire loop | Cat Prisbrey, some via Kenney | same | CC0 | Converted to Ogg |
| Marcellus, Rajdhani, Barlow Semi Condensed, Alegreya, Alegreya Sans | Their project authors | Fontsource | OFL 1.1, texts in assets/fonts | Converted to TTF |
| Teko (card.ttf) | Indian Type Foundry | Fontsource | OFL 1.1, text in assets/fonts | Converted to TTF |
| symbols.ttf | DejaVu Fonts | dejavu-fonts.github.io | Bitstream Vera / DejaVu license | Subset |
| Town, sky, water, title picture, castle props, weapons, goblin parts, textures, icons | Made for this project | assets/props.glb, assets/textures | Yours | |
| Music, bell, parry, bow, trap, spell, goblin and interface sounds | Made for this project | assets/audio | Yours | |
| **Realistic street** (`assets/slice/`) | | | | |
| Human and goblin bodies: base mesh and shape targets | MakeHuman community | github.com/makehumancommunity/mpfb2 (LICENSE.ASSETS.md) | CC0 1.0 | Reshaped, fitted to the game's skeleton, ears and head changed for the goblin |
| Its skins, eyes, hair, clothes, armour, sword, shield, cleaver, club | Made for this project | tools/slice_art | Yours | |
| Its timber, planks, metal, leather, mail and cloth | Made for this project | tools/slice_art | Yours | |
| **Characters since 0.9** (`assets/people/`) | | | | |
| Bodies and faces of heroes, monsters and townsfolk: base mesh and shape targets | MakeHuman community | github.com/makehumancommunity/mpfb2 (LICENSE.ASSETS.md) | CC0 1.0 | Reshaped, sculpted into goblins, hobgoblins, orcs, trolls, ogres, fitted to the game's skeleton |
| All their skins, eyes, hair, clothes, armour, weapons and bones | Made for this project | tools/people_art | Yours | |

The template's author states that nothing in it comes from Mixamo. One unused rest-pose clip inside the source models carries a Mixamo-style layer name.

## The realistic test street
The street itself, used only by levels/slice_street.tscn; its people and their gear are listed above. Poly Haven publishes everything it makes under CC0 1.0 (polyhaven.com/license): free for any use, no credit required. `python3 tools/slice_assets.py fetch` downloads the same files again and checks them against Poly Haven's own checksums. Fetched 28 December 2026.

| Asset | Creator | Source | License | Where, and changes |
|---|---|---|---|---|
| Plaster walls: `painted_plaster_wall`, 2K colour, normal and packed AO / roughness / metal | Amal Kumar | polyhaven.com/a/painted_plaster_wall | CC0 1.0 | assets/slice/tex/plaster_*.jpg. Files untouched; painted in the town's colours by a shader |
| Beams and framing: `rough_wood`, 2K colour, normal and packed AO / roughness / metal | Rob Tuytel | polyhaven.com/a/rough_wood | CC0 1.0 | assets/slice/tex/timber_*.jpg. Files untouched; painted in the town's colours by a shader |
| Doors, shutters, boards: `fine_grained_wood`, 2K colour, normal and packed AO / roughness / metal | Rob Tuytel | polyhaven.com/a/fine_grained_wood | CC0 1.0 | assets/slice/tex/plank_*.jpg. Files untouched; painted in the town's colours by a shader |
| Stone walls, chimneys, the Tower's backdrop: `white_sandstone_blocks_02`, 2K colour, normal and packed AO / roughness / metal | Rob Tuytel | polyhaven.com/a/white_sandstone_blocks_02 | CC0 1.0 | assets/slice/tex/stone_*.jpg. Files untouched; painted in the town's colours by a shader |
| Cut stone, curbs, paving: `rough_concrete`, 2K colour, normal and packed AO / roughness / metal | Dimitrios Savva | polyhaven.com/a/rough_concrete | CC0 1.0 | assets/slice/tex/slab_*.jpg. Files untouched; painted in the town's colours by a shader |
| Roof tiles: `clay_roof_tiles_03`, 2K colour, normal and packed AO / roughness / metal | Amal Kumar | polyhaven.com/a/clay_roof_tiles_03 | CC0 1.0 | assets/slice/tex/roof_*.jpg. Files untouched; painted in the town's colours by a shader |
| Cobbled road: `cobblestone_floor_08`, 2K colour, normal and packed AO / roughness / metal | Rob Tuytel | polyhaven.com/a/cobblestone_floor_08 | CC0 1.0 | assets/slice/tex/cobble_*.jpg. Files untouched; painted in the town's colours by a shader |
| Daytime sky: `kloofendal_48d_partly_cloudy_puresky`, 2K HDR | Greg Zaal, Jarod Guest | polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky | CC0 1.0 | assets/slice/hdri. File untouched; the sun's few brightest points are clamped on import |
| Barrel: `wine_barrel_01`, model with 2K textures | James Ray Cock | polyhaven.com/a/wine_barrel_01 | CC0 1.0 | assets/slice/props/wine_barrel_01. Files untouched; scaled in the scene |
| Crate: `wooden_crate_01`, model with 2K textures | James Ray Cock | polyhaven.com/a/wooden_crate_01 | CC0 1.0 | assets/slice/props/wooden_crate_01. Files untouched; scaled in the scene |
| Basket: `wicker_basket_02`, model with 2K textures | Kuutti Siitonen | polyhaven.com/a/wicker_basket_02 | CC0 1.0 | assets/slice/props/wicker_basket_02. Files untouched; scaled in the scene |
| Clay pot: `planter_pot_clay`, model with 2K textures | Amal Kumar | polyhaven.com/a/planter_pot_clay | CC0 1.0 | assets/slice/props/planter_pot_clay. Files untouched; scaled in the scene |
| Planter: `planter_box_01`, model with 2K textures | James Ray Cock | polyhaven.com/a/planter_box_01 | CC0 1.0 | assets/slice/props/planter_box_01. Files untouched; scaled in the scene |
| Lamp post: `street_lamp_01`, model with 2K textures | Josh Dean | polyhaven.com/a/street_lamp_01 | CC0 1.0 | assets/slice/props/street_lamp_01. Files untouched; scaled in the scene |
| Stain, crack, moss and patch decals; glass, leaf and paint shaders; flowers, ivy, awnings, bunting | Made for this project | assets/slice, levels/street_kit.gd, tools/slice_assets.py | Yours | |

**Fab, Megascans and MetaHuman** files may be used in the game but not handed on as files, so they go only under `assets/licensed/`, which git ignores. None are used today.
