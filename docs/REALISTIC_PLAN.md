# Tower Escape: realistic redo plan

Dec 27, 2026 · Rayan

Stay in Godot and build one realistic street first, with the Knight and one goblin, before redoing anything else. Unreal Engine 5 looks better out of the box, but it means rewriting the whole 11,000-line game and buying a new PC, because Unreal’s editor doesn’t run on a Windows ARM laptop. GTA 6 is the quality bar to aim at; the realistic target for one developer is a well-made realistic indie game.

Assumed scope: the city layout, floors and gameplay (combat, AI, controls, saves) stay. Everything visual moves to realism: characters, monsters, townsfolk, buildings, materials, lighting and animation. The earlier character plan and its A/B/C shading choice are replaced by this one.

## How close one developer can get

GTA 6 is made by a studio of thousands over many years, so no solo project matches it. The gap is mostly content (scanned materials, detailed models, motion capture), not the engine. Both engines can reach a convincing realistic look with good assets; Unreal gets there with less work on lighting and humans.

| Area                      | Godot 4.6                                                                                                        | Unreal Engine 5                                                                                 |
|---------------------------|------------------------------------------------------------------------------------------------------------------|-------------------------------------------------------------------------------------------------|
| Lighting                  | Real-time global light (SDFGI), VoxelGI for rooms, baked lightmaps, volumetric fog; reflections rewritten in 4.6 | Lumen real-time light and reflections, best in class                                            |
| Model detail              | Normal meshes with automatic detail levels and occlusion culling                                                 | Nanite: film-quality meshes with almost no detail-level work                                    |
| Humans                    | Any rigged realistic model; MetaHumans allowed, but hair and face rig need simplifying                           | MetaHuman built in: faces, strand hair, facial animation                                        |
| Skin and materials        | Physically based materials, subsurface scattering for skin, custom shaders                                       | Full material editor and layered materials                                                      |
| Smoothing and upscaling   | TAA, FSR 2, MSAA                                                                                                 | TSR, plus DLSS and FSR plugins                                                                  |
| Runs on Rayan’s laptop    | Yes; the game already runs there                                                                                 | Editor not supported on ARM64; needs an x64 PC, 32 GB RAM and an 8 GB graphics card recommended |
| Hardware for full quality | Mid-range graphics card                                                                                          | Lumen needs an RTX 2000, RX 6000 or Arc A card or newer                                         |
| Cost                      | Free (MIT)                                                                                                       | Free until a game earns \$1M in lifetime revenue, then 5% royalty                               |

**Cost of moving to Unreal:** the game is about 11,060 lines of GDScript: 2,775 for actors, 3,011 for the code-built city and floors, 1,601 for core data and saves, 1,297 for UI, 437 for townsfolk AI and 1,003 for tests. None of it carries over to Unreal’s C++ or Blueprints. Rewriting it is months of work before the game looks any better, and the combat feel you like would have to be rebuilt and retuned from scratch.

## Recommendation

Stay in Godot and prove the look with a small slice first.

- **Your laptop can’t run Unreal’s editor**, so Unreal also means a new x64 PC with a strong graphics card.

- **Everything that already works stays:** combat feel, AI, saves, tests, controller support and the city layout.

- **The look depends on assets more than on the engine:** scanned CC0 materials, Fab assets and even MetaHumans can all be used in Godot.

- **Reconsider Unreal only if** the slice shows Godot’s lighting can’t get close enough, and you have, or plan to buy, an x64 PC with an RTX-class card.

## Before adding realistic assets: the public repo

Fab and MetaHuman assets can’t be shared publicly in raw form. Fab allows sharing with collaborators “via a private repository”, and the MetaHuman licence forbids distributing the assets. The Tower Escape repo is public, so before any Fab, Megascans or MetaHuman file goes in, either make the repo private or keep those files in a separate private store. CC0 assets (Poly Haven, Quaternius, MakeHuman) are fine in a public repo.

## Asset sources and licences

Checked on 27 December 2026 on each source’s own page, except where noted.

| Source                                                                                                                          | Use for                                                     | Licence terms                                                                                                                                                                                     | Cost                                                                                                                                             |
|---------------------------------------------------------------------------------------------------------------------------------|-------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------|
| [Poly Haven](https://polyhaven.com/license)                                                                                     | Scanned textures, sky lighting (HDRIs), props               | CC0: any use, no credit needed, may be redistributed                                                                                                                                              | Free                                                                                                                                             |
| [Fab](https://www.fab.com/eula) (includes Megascans)                                                                            | Realistic buildings, armour, goblins, props, motion capture | Standard licence: use with any compatible tools, not only Unreal; share only with collaborators or a private repository; no standalone redistribution; “reference only” items work only in Unreal | Many free; paid items vary. [Personal tier](https://dev.epicgames.com/documentation/fab/licenses-and-pricing-in-fab) under \$100k yearly revenue |
| [MetaHuman](https://www.cgchannel.com/2025/06/you-can-now-sell-metahumans-or-use-them-in-unity-or-godot/)                       | Realistic human faces and bodies                            | Under the Unreal licence since 5.6: usable in Godot with no royalty; free under \$1M yearly revenue, seats needed above; [no redistributing the assets](https://www.unrealengine.com/eula/mhc)    | Free, but needs Unreal’s editor on an x64 PC to create and export                                                                                |
| [MakeHuman / MPFB2](https://static.makehumancommunity.org/oldsite/faq/can_i_sell_models_created_with_makehuman.html)            | Realistic human bodies made in Blender                      | Exports are CC0, fine in closed and sold games                                                                                                                                                    | Free                                                                                                                                             |
| [Quaternius animation libraries](https://quaternius.com/packs/universalanimationlibrary2.html)                                  | Base locomotion and melee animation                         | CC0                                                                                                                                                                                               | Part free, full set paid                                                                                                                         |
| [Mixamo](https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775) | Extra motion capture                                        | Royalty free in games; raw files can’t be shared outside the team                                                                                                                                 | Free, Adobe sign-in; private repo only                                                                                                           |
| [Unreal Engine](https://www.gamingonlinux.com/2026/12/epic-games-get-more-generous-with-the-new-unreal-engine-5-9-eula/)        | Only if you switch                                          | 5% after \$1M lifetime revenue per game; the 5.9 licence (10 Dec 2026) raises the no-seat company limit to \$10M                                                                                  | Free to start                                                                                                                                    |

## Roadmap

1.  **Setup (you):** decide on the public repo, open an Epic account for Fab if you want its assets, and run the current build on your laptop to get today’s frame rate.

2.  **Vertical slice:** one street of South Avenue, the Knight and one goblin, fully realistic, in a separate test scene so the main game keeps working.

3.  **Decision point:** you play the slice on your laptop. Continue in Godot, adjust the target, or reconsider Unreal.

4.  **City:** replace the code-built buildings with a realistic modular kit, placed from the existing layout data, one district at a time, with detail levels and occlusion.

5.  **Characters:** all six classes, townsfolk variety, every goblin type and the bosses on realistic bodies.

6.  **Animation depth:** motion capture locomotion, per-class combat with weight, hit reactions, face idles.

7.  **Floors 1 and 2:** realistic interiors with baked or VoxelGI lighting per room.

8.  **Speed and settings:** quality presets so it runs on laptops, plus the full check.

The slice is about 8 to 12 Claude Code sessions plus your asset picks. The whole redo is many months of steady work, which fits your no-rush plan.

## Phase 1 prompts: the vertical slice

One prompt per session, each on its own branch ending in a pull request you review. Paste the header first.

``` text
Read AGENTS.md and CLAUDE.md first. Work on a new branch named slice/<step>; open a pull request at the end; do not merge.
Goal: a realistic vertical slice in a separate scene, levels/slice_street.tscn, reached from a debug menu entry. The main game, town, floors, combat numbers, hit windows, AI, input and saves must keep working unchanged.
Quality target: as realistic as practical (GTA 6 is the bar), bright and sunny, clean and lived-in, not dark or grim. Everything original or properly licensed.
Assets: CC0 files may go under assets/slice/. Files from Fab, Megascans or MetaHuman go only under assets/licensed/, which must be in .gitignore unless I say the repo is private. Record every asset and its licence in docs/ASSETS.md.
After changes run tools/check_all.sh quick and save the log to a file; show only failures and the tail. Take one screenshot of the slice and describe it in words.
Before stopping, update the short "Where things stand" in AGENTS.md, PROGRESS.md and BUILD_STATUS.md.
```

**Step 1: lighting and the test scene**

``` text
[header]
Create levels/slice_street.tscn: a 40 m stretch of South Avenue copied from the town layout (same street width, building footprints and heights), as plain placeholder blocks for now.
Set up realistic lighting: a sun, a Poly Haven daytime HDRI for sky light (download it yourself; it is CC0), SDFGI, SSAO, SSIL, SSR, light volumetric fog, AgX tonemapping, TAA with FSR 2 quality mode, and physical light units if they help.
Add three quality presets (laptop, medium, high) and a tools/slice_shots.gd that saves the same three camera views each run.
Report the frame time of each preset on this machine and which settings cost the most.
```

**Step 2: the street kit**

``` text
[header]
Build a modular street kit for the slice from Poly Haven CC0 scans: plaster wall, timber frame, stone base, window with glass, door, roof tiles, cobblestone road, curb, plus props (barrels, crates, planters, lamp post). Download the 2K versions with their normal, roughness and AO maps.
Place the kit with a script that reads the same footprints the town uses, so the full city can use it later.
Add detail where it reads as real: worn edges, window recesses, gutters, small decals for wear. Keep the town's bright colours.
Check: slice_shots before and after; describe the difference.
```

**Step 3: the realistic Knight**

**You first:** pick the Knight’s body. Easiest free option: a realistic male body made with MPFB2 in Blender, exported as GLB. Better faces: a MetaHuman, which needs an x64 PC with Unreal to export. Armour: a realistic set from Fab (Standard licence) or made in Blender. Put the files in assets/licensed/knight/ or assets/slice/knight/.

``` text
[header]
Import the Knight model from assets/licensed/knight (or assets/slice/knight), retarget it to Godot's humanoid skeleton profile, and make it work through Rig so every Rig call (play, strike, motion, posture, set_weapon, set_armor, leap, land, flash) behaves as before.
Materials: skin with subsurface scattering, eyes, hair cards, cloth, leather and armour with their texture maps.
Show it in the slice with the sword and shield held correctly (tools/grip_view.gd).
Check: a close and a full-body shot in the slice; describe them; quick check passes.
```

**Step 4: the realistic goblin**

**You first:** pick a realistic goblin model on Fab (Standard licence, rigged if possible) or have one made, and put it in assets/licensed/goblin/.

``` text
[header]
Import the goblin into assets/licensed/goblin on the same humanoid skeleton, with realistic skin, eyes, teeth, cloth and leather.
It must keep the goblin's AI, timing, reach and attack choices exactly as now; only the look changes. Keep the Looks preset options (scale, gear, colours) working where they apply.
Check: the goblin in the slice beside the Knight; floor bots and tests pass.
```

**Step 5: motion in the slice**

``` text
[header]
Give the slice Knight and goblin motion capture animation: idle, walk, jog, sprint, starts, stops, turns, the Knight's light, heavy, block, parry and roll, and the goblin's quick, heavy and lunge attacks plus hit reactions and deaths.
Use CC0 or Fab motion capture, retargeted to the humanoid profile. Every attack's wind-up, live and recovery must still come from core/data.gd; stretch the clips to fit.
Plant feet with TwoBoneIK3D; heads look at targets with LookAtModifier3D.
Check: a filmstrip of a short fight in the slice; bots unchanged.
```

**Step 6: speed on the laptop**

``` text
[header]
Prepare a slice build for Windows ARM and Windows x64 with the three quality presets.
Add an on-screen frame time readout and a tools/slice_bench.gd that flies the camera down the street for 30 seconds and writes average and worst frame times to a file.
List the top costs and fix the biggest ones without losing the look.
```

**You after step 6:** run the slice benchmark on your laptop, send the file and a few screenshots, and decide at the decision point.

## Your steps at a glance

- Decide on the repo: make it private, or keep licensed assets out of it

- Run today’s build on your laptop and note the frame rate

- Open an Epic account if you want Fab assets

- Pick the Knight’s body and armour (step 3)

- Pick the goblin model (step 4)

- Run the slice benchmark on your laptop and judge the slice (after step 6)

## Sources

- [Poly Haven licence](https://polyhaven.com/license)

- [Fab licence summary](https://www.fab.com/eula)

- [Fab licences and pricing](https://dev.epicgames.com/documentation/fab/licenses-and-pricing-in-fab)

- [MetaHumans usable in Unity and Godot (CG Channel)](https://www.cgchannel.com/2025/06/you-can-now-sell-metahumans-or-use-them-in-unity-or-godot/)

- [MetaHuman licence](https://www.unrealengine.com/eula/mhc)

- [Can I sell models created with MakeHuman?](https://static.makehumancommunity.org/oldsite/faq/can_i_sell_models_created_with_makehuman.html)

- [Quaternius Universal Animation Library 2](https://quaternius.com/packs/universalanimationlibrary2.html)

- [Mixamo licensing FAQ](https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775)

- [Unreal Engine 5.9 licence changes](https://www.gamingonlinux.com/2026/12/epic-games-get-more-generous-with-the-new-unreal-engine-5-9-eula/)

- [Unreal Engine on Windows ARM64](https://dev.epicgames.com/documentation/unreal-engine/windows-arm64-support-in-unreal-engine-5-8)

- [Unreal Engine hardware requirements](https://dev.epicgames.com/documentation/unreal-engine/hardware-and-software-specifications-for-unreal-engine?lang=en-US)

- [Godot 4.6 rendering changes](https://digitalproduction.com/2026/01/28/godot-4-6-arrives-with-major-cg-friendly-updates/)

## Changes made when work started (28 December 2026)

- **FSR 2 or TAA, not both.** FSR 2 does its own smoothing over time, so each quality preset uses one of them.
- **Frame rates come from the laptop.** Cloud agents have no graphics card, so their timings mean nothing.
- **Poly Haven could not be reached from the cloud workspace.** The slice uses original materials with the same file names a scan would have, so scans can be dropped in later.
