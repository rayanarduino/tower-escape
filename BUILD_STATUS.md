# Build status

Engine: Godot 4.6.2 stable. Build 0.7.1, partial. Follows Tower-Escape-Master-Prompt-v2.

## Realistic test street (branch slice/street-kit, not in a build yet)
A scene of its own, `levels/slice_street.tscn`: 40 m of the south avenue. The town, floors, combat, AI, input and saves are untouched. Open it from the title's Debug page (debug builds, or a release started with `-- --debug-menu`).
- Every shop, house, lamp, bunting line and loose thing of the avenue now has its place in `levels/street_plan.gd`. The town reads it too; a fingerprint of the built town (1,893 meshes, 5,684 colliders, doors, roofs, trees) was identical before and after the move.
- Light: a sun matched to a Poly Haven daytime sky, SDFGI, SSAO, SSIL, SSR, light volumetric fog, AgX. FSR 2 does the temporal smoothing itself, and Godot switches plain TAA off beside it. Laptop leaves out SDFGI, SSIL, SSR and volumetric fog and starts FSR 2 from 59%; medium and high use its quality mode (67%).
- The street kit (`levels/street_kit.gd`, `kit_mesh.gd`): plaster, timber frames, stone feet and corners, recessed windows with a room behind the glass, planked doors, overlapping roof tiles, gutters and pipes, cobbles, curbs, paving, flowers, ivy, awnings, decals for stains, cracks and moss, and scanned barrels, crates, baskets, pots, planters and lamp posts. It keeps each plot's footprint, floors, roof shape and colour, and takes any plots and any avenue.
- `tools/slice_shots.gd` takes the same three pictures and times each quality. `tools/slice_assets.py` fetches and checks the assets again.
- Frame times at 1280x720 on the build machine, which has **no graphics card** (Vulkan drawn by a 4-core processor). They compare the presets with each other and say nothing about a real computer.

| | laptop | medium | high |
|---|---|---|---|
| Plain blocks | 203 ms | 451 ms | 798 ms |
| Street kit | 735 ms | 1408 ms | 2061 ms |
| Kit triangles, draws | 0.90 M, 639 | 1.69 M, 1086 | 1.83 M, 1187 |

## New in 0.7.1
Outside review of 0.7, checked item by item.
- Settings read from file are checked against a range and type; damaged values fall back to the default. Test and tool runs use a throwaway settings file.
- Older saves are filled in at every depth, including a climb in progress and its checkpoint.
- The navigation map is ready as soon as the place is, instead of a moment later.
- The stage and the granary stood in the middle of two avenues; the stage was 1.3 m from a house door. Both moved.
- The small map could hand the engine shapes too thin to draw. Leaving a place during the Mage's falling star raised an error and leaked it.
- The barrel report was a test mistake: the test made the barrel inside the player. Jumping onto one works.
- Closing a menu in the same instant that its page changed raised an engine error.
- What Godot still lists at exit is sound that was playing when the program was stopped.
- `tests/fast.tscn`, a one-second test tier. The full check now fails on engine errors too.

## New in 0.7
- Player weapons have authored swings (`actors/swings.gd`): weapon path, both hands, torso and feet together. The hammer is a real two-handed swing with a second, sweeping blow; the spear has two thrusts and a lunge. The shield is strapped upright to the forearm.
- Attacks in the air for every weapon, light and plunging heavy. Attacks step in, and can be left early by a roll, block or next blow. Better air control, a short hop, a moment of hang at the top.
- Physics interpolation was switched off by mistake; motion between ticks was up to 138% uneven at 144 frames a second and is now even. The body leans into turns. Weapon trails are curves.
- Collision matches what is drawn for furniture, stalls, carts, fountains, roofs and Tower props. Ledges are caught in mid-jump.
- The ground stopped 8 m short of the wall at the four gates, so players fell out of the city. It is now one slab, with solid backing behind the wall.
- Small map, full map, place names. Map key M.
- Every district filled by trade, plus a windmill, clock tower, stage, granary, orchard, market rows, boats, ducks, hens, cats and doves.
- Menus show their own messages (they were hidden behind the menu). Secret titles no longer listed at the Mirror. A reopened climb goes on from its last doorway. Achievement XP survives a lost climb, once. No second menu action during a fade. The star seal no longer raises an error. Seated townsfolk can be squeezed past.
- `tools/check_all.sh`, a random player (`tests/fuzz.gd`), a motion test, an ARM export preset.

## New in 0.6
- Floor 1: five new enemies with their own rules (Powder Goblin, Hornblower, Cutpurse, Jailer, Old Blade), a sixth on Floor 2 (Cellar Cooper), and guards who sleep. A separate watch, Warden and hour of day for every mode. One seeded event per climb. A prisoner to free or rob.
- Tactics by mode: flanking from Normal, punishing potions from Hard, false starts on Nightmare. On Easy and Normal the last small goblin may surrender.
- Wardens turn at half health with new moves, and announce it.
- Relics, a choice of three rewards, 44 achievements (42 listed), 25 new titles, townsfolk lines for titles.
- Floor 2, The Cellars: sleepers, rolling casks, a new enemy, its own colours. Early version.
- City scenery welded: about 40% fewer draw calls on the main street. In-game speed test.
- Fixed: townsfolk could jam the player in doorways, one walked below the ground, a lamp blocked the guild door.

## New in 0.5
- Aldermere is a walled city: ramparts you can walk, a castle with a courtyard and great hall, seven shops you can enter, market, temple, green, barracks and stables. Everything at body height is solid.
- Loose crates, barrels, pots and baskets are physics objects. They can be pushed and broken.
- 79 townsfolk with trades and errands. They find routes, avoid each other, chat, sit, pray, work, greet the player and react to swings.
- Each class has its own stats (64 points each), build, face, hair and outfit. Magical defense added.
- Black and gold status card and menus. Meals. Climbers' guild ledger.
- Repaired: jagged shadows, cloud seams, the hero too dark against the sun.

## New in 0.4
- Aldermere, a bright walled-in town around the Tower, replaces the Armory as the hub. The Tower's notice explains the hundred floors and the wish on first arrival.
- Every class starts with its own weapon, bound to it. Older saves receive theirs on loading.
- New look: clean painted stone, toon shading, ink outlines, daylight. Floor 1 redressed in pale stone, blue and gold with tall windows.
- New menus: one system window with a side menu, rebuilt options with an explanation for every row, new title, class and difficulty screens.
- Jump posed from real speed: push, tuck, reach, absorb. Hands close on every weapon.
- The Path of Thorns is now the Arrow Walk. Impact pause, contact flash, lens push, damage numbers, goal marker (all optional).

## New in 0.3
- Hell is hidden. It appears at the Tower door only after a Nightmare clear of Floor 1 with no damage at all, and can then be played.
- Controller: menus, tabs, rebinding, Xbox/PlayStation/Switch names, analog walk, stick-flick targeting, aim help, unplug pause.
- Status window with six tabs. Marks, field notes, the fallen marker, the spring, run ranks, and a death screen that explains the blow.
- Lighting: a mood for each room, deeper shadow, stronger fire, softer shafts with dust, a rim light on fighters, embers when the Warden turns desperate.
- Drafts, switched off (`Floors.released`): a floor builder, Floors 2 to 10, Kitchen Brute, Stalker and nine Wardens. Floors 2 and 3 were cleared once each by a bot. The rest have never been run.

## New in 0.2
- Every weapon is held by its grip, at rest and ready. Spears and hammers use both hands.
- The first-hit stall is fixed. Hit flashes no longer rebuild shaders, and sounds and effects load behind the fade.
- New upright walk, jog and sprint. You walk when nothing is near.
- Secret sixth class, the Mage: staff, two basic casts, Ember Lance and five staff abilities.
- Clothing no longer tears or lumps. The camera rises when backed against a wall. Clearer text over bright walls.
- Frame-rate display and a local play log.

## Works, with evidence
| Prompt section | State | Where | Checked by |
|---|---|---|---|
| 2 Opening, creation, guide, controls | Done | ui/title.gd, ui/guide.gd, core/settings.gd | input_test |
| 3 Combat rules, five weapons and the staff | Done | combat/, actors/player.gd | tests, playthroughs |
| 4 Floor 1, seven spaces and two secrets | Done | levels/floor1.gd | playthroughs |
| 5 Easy, Normal, Hard | Done | core/data.gd, actors/enemy.gd | cleared by bots with all six weapons |
| 5 Nightmare | Done | same | cleared by bots with sword and spear only |
| 5 Hell | Playable once found. A Hell death ends the trial like Nightmare; the character reset and oathbound copy are not built | core/game.gd | cleared by a bot, about one run in three |
| 5 Golden Goblin | Not built | | |
| 6 Weapon abilities, passives, Ember Lance | Coded, unlocks tested. The 25 older weapon abilities are not each play-tested | core/data.gd | unlock tests |
| 6 Frost Ring, Arc Chain, and Blink, Ward, Starfall | Done, on the staff | core/data.gd, actors/player.gd | one test each |
| 6 Proving Yard | Not built | | |
| 7 Levels, attributes, titles, shop, repair, saves, checkpoints, banking | Done | core/game.gd, core/save_store.gd | tests |
| 7 Constellations and Authorities | Not built | | |
| 7 Drop with confirmation, stack splitting, drag and drop | Not built. Equip, prepare, sell and use work by button | | |
| 8 Later floors, endings | Floor 2 is in, early. Floors 3 to 10 are drafts | | |
| 9 Look, sound, interface, options | Done for this floor | | screenshots, both renderers |

## Not verified
- Frame rate on real graphics hardware. Stalls were measured with a software renderer.
- Difficulty and feel for people, above all the Mage and how fast Marks grow. A physical controller: input was simulated.
- Mouse-wheel, ultrawide and high-DPI layouts beyond 1280x720 and 640x360.
- This exact .exe. Build 0.6 ran on the owner's Windows 11 ARM laptop through x86 translation. The 0.7 data pack was run on Linux; the ARM program itself has never been started here.

## Known issues
- Lighting quality changes apply when the next area loads.
- Cloth can clip through itself in extreme poses. A helm hides the Mage's hood.
- One unexplained engine crash in about 200 automated headless runs of 0.1. It did not recur in 40 startup tests.

## Next
Floors 1 and 2 until they are right: real frame rates and playtests, Nightmare fairness, ability play-tests, original character art, sound pass. Then the tutorial, then the drafted floors.
