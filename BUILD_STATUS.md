# Build status

Engine: Godot 4.6.2 stable. Build 0.9.0, 30 December 2026. Follows docs/GIANT_PROMPT.md.
Secret content is not named in this file; see the owner rules in AGENTS.md.

## The realistic market (branch city/real-market, 31 December 2026)

- Under the same option. Flagstones, trees, fountain, stalls, benches and street furniture as on the plaza, and the houses round the square built by the street kit.
- To add another place: a line in `RealPlaza.PLACES` for the open ground, and a rectangle like `RealAvenue.MARKET` for the houses.

## Faster loading of the realistic avenue (branch speed/load, 31 December 2026)

- The finished buildings are kept in `user://kit` after the first visit (12 MB, `levels/slice/kit_store.gd`) and made again for a new version, or if the file is missing or damaged. Here: 2,480 ms the first time, 270 ms after that.
- Shared corners are stored once: 29% fewer in graphics memory, the same triangles in the same order (`tools/kit_print.gd`).
- What is left of the city's loading time is mostly dressing about 80 townsfolk.

## The realistic plaza (branch city/real-plaza, 31 December 2026)

- Under the same option as the avenue, "Realistic avenue", off by default. `levels/slice/plaza.gd`.
- New: flagstones cut in rings, setts, curbs, trees with leaves, flower beds, scanned barrels, boxes and pots.
- Everything else keeps its shape and place and is given a scanned surface to suit its paint (`RealPlaza.scan`): the arcade, the Tower's trim, statue, benches, walls. Lit panes are left to the town. The same pass can do any other quarter.
- Not done: the Tower's own wall, the canal and its boats, market stalls, everything beyond the canal.

## Smart upscaling (branch speed/upscale, 31 December 2026)

- Options, "Smart upscaling", off by default: FSR 2 from 67% each way, in place of MSAA. "3D resolution" multiplies with it.
- On the laptop, medium, 1920x1080, off to on: plaza 34.9 to 26.1 ms, avenue in the realistic look 47.7 to 37.2, Floor 9 in a fight 32.8 to 22.8.
- Known: moving edges are a little grainy, and a thin blade seen edge-on can break into dots.
- What people say and the damage numbers are drawn on the display while it is on (`ui/speech.gd`), so letters stay sharp.
- Four more street talks: rumours about the monsters, from drafts by the Nemotron worker.

## Notes, shouts and weather (branch monster-voices, 31 December 2026)

- Field notes describe each creature you have met, by the name it goes by on the floors you have reached (`actors/monster_words.gd`).
- Goblins, hobgoblins, orcs, trolls and ogres shout: when they notice you, when a friend falls beside them, when they are nearly beaten. One shout in five seconds at most. The bugbear and the gloom goblin stay silent.
- The seven keepers of the south avenue have a line each for rain, snow and night (`Folk.SKY`).
- First drafts by the Nemotron worker; checked against the moves, chosen and rewritten here. Nothing about fights changed.

## The realistic avenue in the real town (branch city/real-avenue, 30 December 2026)

- Options, "Realistic avenue", off by default. The city must be loaded again to see it.
- The seven shops, the houses, road, pavement, lamps, bunting and street furniture of the south avenue (z 66 to 140) are drawn by the street kit; `levels/slice/avenue.gd` is the join. Shops keep their own counters, shelves, people and solid walls, and have plaster, boards and beams inside.
- It follows the town's hour and weather: windows light up, rain darkens and wets, snow lies on roofs and ground.
- Tested with `REAL_STREET=1` in front of any test. Pictures: `tools/avenue_shots.gd`.
- Cost up the avenue on the laptop, medium, 1920x1080: 45 ms with it, 37 without (before the lighter shadows for barrels and boxes, which took off a quarter of its triangles). Shadows are over half of all triangles drawn in the city.
- Left as they were: market stalls, trees, benches, the plaza and the people.

## New characters (branch art/characters, 30 December 2026)
The version before this is the tag `before-characters-2`. Everything is made by the scripts in `tools/people_art` from MakeHuman's CC0 body; `actors/people.gd` dresses it.
- **Heroes:** new bodies with real faces, eyes, hair and skin, sewn clothes and forged armour for every class, man and woman, with helmets that go on and off.
- **Weapons:** all ten rebuilt to the size and grip of the old ones.
- **Monsters:** ten different creatures instead of one goblin: runt, goblin, shaman kind, gloom goblin, chieftain, bugbear, hobgoblin, orc, troll, ogre. The same role is held by something worse the higher the floor (`People.RANGE`): goblins on Floors 1 to 3, hobgoblins to 6, orcs, trolls and ogres to 10. Combat numbers are unchanged; big creatures have a taller body to hit.
- **Wardens:** each has a design of its own drawn from its story.
- Large creatures rest their weapon on the shoulder. `tools/people_art/blades.gd` measures each weapon against the reach of its blow.
- **Townsfolk:** ten people, two of them children, with a wardrobe that is mixed and dyed; guards, royal guards and Lady Iselle have their own. Beyond 32 m each is one plain shape.
- Pictures of every creature by name: `godot -s tools/people_art/bestiary.gd -- OUTDIR`.

## Floors 3 to 10, Tidewick and Highcairn (branch tower/floors-3-10, 29 December 2026)
The version before this is the tag `before-floors-3-10`. Plan: `docs/floors/PLAN_3_10.md`.
**The floors**
- Eight new floors, each with one idea of its own: sinking slabs, breathing ovens, a bell that staggers, lamps that hold the dark back, candles that mend, a standard that holds a line, a ward that hears you run, and a judge.
- Every one has a way past its Warden that is not a killing blow, and the Castellan on Floor 10 counts how many you took. Fighting still opens every gate.
- Harder with height: from Floor 3 up, enemies gain 12% of their base health and 5.5% of their base damage per floor, and Wardens 7%. Hard adds 5% health to that and Nightmare 15%. No single blow passes 40.
- Eight new relics, one from each Warden. Wardens mutter while they fight.
**The cities**
- The south gate leads to Tidewick after three floors: a harbour on stilts with a tide four times a day, a sea bed to walk on, a lighthouse to climb, shells, a wreck, a ferry and sea fishing.
- The west gate leads to Highcairn after six: a mining city in the snow with three terraces, a lift and a long stair down, ore to strike on the beat, a cairn and a bell.
- Each has ten named people, three errands with three endings, three shops with meals of their own, a map, and about thirty more people walking about. The road takes hours of the day.
- Both are built on `levels/far_city.gd`. A new city needs its places, its people and its words.
- Tests: `tools/floor3_test`, `tools/floors_test` (FLOOR=n), `tools/cities_test` (CITY=name). No human playtest yet.
- Robots now climb with the gear a climber would own by that floor. Normal, sword and bow: Floor 8 cleared 6 of 6, Floor 9 10 of 12, Floor 10 14 of 24 (2 of the last 6, after the brute fix below). Nightmare, Floors 5, 7, 9 and 10: 11 of 16. Small samples, and robots are not people.
- Found by the robots and fixed: a brute could pin its feet under the edge of the altar steps for good, and altar rooms could have a cut-off corner where enemies froze. Wedged enemies now back off and go round.
- Tests and tools can no longer write into the player's saves: `SaveStore.home` gives them a folder of their own.

## Test: the realistic street (branch slice/combined, not in the main game)
Two versions of the same street, made separately, are now one: the scanned street of pull request 4 with the Knight, goblins and combat of pull request 3. 40 m of South Avenue on the town's own plots. Open it from the title's Debug page (editor, or the two "Realistic street" builds). F5, F6, F7 quality; F8 speed test; F9 goblins on or off; Esc menu.
- Every shop, house, lamp, bunting line and loose thing of the avenue has its place in `levels/street_plan.gd`, which the town reads too. The built town was identical before and after the move.
- The street kit: Poly Haven scans in the town's colours, recessed windows with a room behind the glass, overlapping tiles, gutters, curbs, flowers, wear decals, puddles, scanned props. The fruit stall and hand cart come from pull request 3.
- The new bodies use the game's skeleton, so attacks, timing and reach are unchanged: five sword attacks compared tip for tip, no difference. Six goblin kinds have them: weak, goblin, warrior, archer, bomber, thief.
- Pavements, steps, lamps, planters and props are solid, and goblins plan their way round them.
- Only high uses SDFGI and volumetric fog; laptop also leaves out SSIL and SSR and starts FSR 2 from 59%, medium and high from 67%. FSR 2 smooths over time itself, so plain TAA stays off.
- Left behind from pull request 3: its hand-made building materials, sky and building set.
- On the owner's laptop (Adreno X1-85, 1280x720, Knight and three goblins) before the speed work: laptop 11 ms on average, medium 28, high 48; slowest 1% on medium 57 ms, mostly SDFGI, which medium no longer uses. Not measured since.
- Made lighter, looking the same (medium, street view, with the Knight and three goblins): 3.02 to 1.39 million triangles, 1,477 to about 1,170 draws. Houses have a plainer version for down the street, and cast their shadow from one bare shape; people cast theirs from a light copy; lamps and planters are drawn by distance; the Tower is one piece.
- Not done: motion capture, women, other classes, townsfolk, street sounds of its own.

## The living city and the rest of Floor 1 (branch city/alive, 29 December 2026)
**The city**
- An hour of the day that moves (dawn, day, evening, night) and weather (clear, mist, rain, snow). Lamps and windows light up, the market shuts, the inn fills, patrols carry lanterns. A room at the inn passes the time.
- Thirty named people with a place by day and by evening, and things to say. Greetings and chats follow the hour and the weather.
- Eighteen errands with choices that people remember. One of them, the hearing about the Tower door, changes what stands beside it, and each answer has its own consequence after Floor 2.
- Things to do: a race round the wall, the captain's ladder, fishing, dice, the notice board, and the players on the stage, who act out your climbs and get them wrong.
- Children argue about the rules of their games when you are near. Sabine's drawer holds letters nobody fetched. Floors 1 and 2 have a page left by an earlier climber, a different one each climb.
- A room of your own over the inn, with a window on the Tower and your trophies.
- The Watch warns, fines, and gives you a night in the cells. The map takes a pin, and shows who wants a word.

**Floor 1**
- The golden goblin, on half of all climbs: chase it through three rooms. It never counts as a fight and a climb is complete without it.
- Small things that differ between climbs (dark hall, spilled coins, a lost cat that can come home with you), chosen by the climb's own seed.
- Each Warden has its own entrance. Whoever finishes without being hit gets a quiet ending, and a mark on the Wall of Names.
- No combat number was changed.

**Drawing**
- Windows now uses Direct3D 12. With Vulkan on the Adreno X1-85, ground, roofs and swords sometimes went black for a moment, in 0.7.1 too: 7 of 12 fourteen-second runs. Direct3D 12: 0 of 9, at about the same speed. The cause inside Vulkan was not found.
- Townsfolk cast shadows only from the parts that shape them. Laptop, medium, 1280x720, ms a frame, Vulkan, 0.7.1 then now: avenue 23.5 / 24.5, plaza 16.7 / 17.7, market 14.4 / 15.3, mill 9.8 / 11.8; the avenue in the evening 22.

Tests: `tools/errand_test.tscn` walks every errand and pastime, `tools/floor1_test.tscn` runs the chase and the ending, and `tests/fast.gd` checks all the words and rules. Notices, greetings and small talk were drafted by the Nemotron worker, then chosen and edited.

## The city follows the climb (branch city/grows, 29 December 2026)
Everything here comes from the highest floor cleared (`levels/growth.gd`, `ai/folk.gd`), so old saves show it at once.
- A statue beside the Tower door, paid for by the floor: a tied-up block of stone, then boots, then legs up to the knee.
- A banner over the south avenue counts the floors done and the floors left.
- A mason arrives after Floor 1 and a wine merchant after Floor 2, with a stall of what ran down the Tower steps. Halvard Stone moves nearer the Tower.
- Nine townspeople have stories that go on by one step a floor. Two steps are written.
- Not done: people who leave, and the change every tenth floor.

## Floor 2, The Cellars (branch floor2/cellars, 29 December 2026)
Until now Floor 2 was Floor 1's masonry in red. Brief: `docs/floors/02.md`.
- Its own look: oak beams, hanging hams, cheese racks, ice, half-made casks, and the Great Tun, a cask as big as a house.
- Ways through besides fighting: a musical box that keeps the Cold Store asleep, and a cord that opens the Great Tun; the coopers drink, nod off, and the gate opens.
- The Keeper of Keys has an entrance and two prisoners in real cages. Afterwards they walk back in by themselves. Leaving them the keys changes later climbs, and the city notices.
- Sleepers talk in their sleep when you come near.
- On some climbs one barrel is not a barrel, or the Cooperage lamps have burned down.
- No combat number changed. Nightmare robots with sword and spear, three seeds each: 4 of 6 cleared before, 5 of 6 after. Frame time on the laptop, medium, 1280x720: 12.6 to 16.5 ms before, 12.8 to 16.9 after.
- Test: `tools/floor2_test.tscn`. No human playtest yet.

## New in 0.7.1
Outside review of 0.7, checked item by item.
- Settings read from file are checked against a range and type; damaged values fall back to the default. Test and tool runs use a throwaway settings file.
- Older saves are filled in at every depth, including a climb in progress and its checkpoint.
- The navigation map is ready as soon as the place is, instead of a moment later.
- The stage and the granary stood in the middle of two avenues; the stage was 1.3 m from a house door. Both moved.
- The small map could hand the engine shapes too thin to draw. Leaving a place during the hidden class's falling star raised an error and leaked it.
- The barrel report was a test mistake: the test made the barrel inside the player. Jumping onto one works.
- Closing a menu in the same instant that its page changed raised an engine error.
- What Godot still lists at exit is sound that was playing when the program was stopped.
- `tests/fast.tscn`, a one-second test tier. The full check now fails on engine errors too.

## New in 0.7
- Player weapons have authored swings (`actors/swings.gd`): weapon path, both hands, torso and feet together. The hammer is a real two-handed swing with a second, sweeping blow; the spear has two thrusts and a lunge. The shield is strapped upright to the forearm.
- Attacks in the air for every weapon, light and plunging heavy. Attacks step in, and can be left early by a roll, block or next blow. Better air control, a short hop, a moment of hang at the top.
- Physics interpolation was switched off by mistake; motion between ticks was up to 138% uneven at 144 frames a second and is now even. The body leans into turns. Weapon trails are curves.
- Collision matches what is drawn for furniture, stalls, carts, fountains, roofs and Tower props. Ledges are caught in mid-jump. Nobody climbs on people.
- The ground stopped 8 m short of the wall at the four gates, so players fell out of the city. It is now one slab, with solid backing behind the wall.
- Small map, full map, place names. Map key M.
- Every district filled by trade, plus a windmill, clock tower, stage, granary, orchard, market rows, boats, ducks, hens, cats and doves.
- Menus show their own messages (they were hidden behind the menu). Secret titles no longer listed at the Mirror. A reopened climb goes on from its last doorway. Achievement XP survives a lost climb, once. No second menu action during a fade. The star seal no longer raises an error. Seated townsfolk can be squeezed past.
- `tools/check_all.sh`, a random player (`tests/fuzz.gd`), a motion test, steadier input tests, an ARM export preset. The full check says "All clear."

## New in 0.6
- Floor 1: five new enemies with their own rules (Powder Goblin, Hornblower, Cutpurse, Jailer, Old Blade), a sixth on Floor 2 (Cellar Cooper), and guards who sleep. A separate watch, Warden and hour of day for every mode. One seeded event per climb. A prisoner to free or rob.
- Tactics by mode: flanking from Normal, punishing potions from Hard, false starts on Nightmare. On Easy and Normal the last small goblin may surrender.
- Wardens turn at half health with new moves, and announce it.
- Relics, a choice of three rewards, 44 achievements, 25 new titles, townsfolk lines for titles.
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
- Secret content added, hidden until its unlock condition is met; details are kept out of committed files.
- Controller: menus, tabs, rebinding, Xbox/PlayStation/Switch names, analog walk, stick-flick targeting, aim help, unplug pause.
- Status window with six tabs. Marks, field notes, the fallen marker, the spring, run ranks, and a death screen that explains the blow.
- Lighting: a mood for each room, deeper shadow, stronger fire, softer shafts with dust, a rim light on fighters, embers when the Warden turns desperate.
- Drafts, switched off (`Floors.released`): a floor builder, later floors and their Wardens. Draft floors were cleared once each by a bot; the rest have never been run.

## New in 0.2
- Every weapon is held by its grip, at rest and ready. Spears and hammers use both hands.
- The first-hit stall is fixed. Hit flashes no longer rebuild shaders, and sounds and effects load behind the fade.
- New upright walk, jog and sprint. You walk when nothing is near.
- A hidden sixth class, with its own weapon, casts and abilities; details are kept out of committed files.
- Clothing no longer tears or lumps. The camera rises when backed against a wall. Clearer text over bright walls.
- Frame-rate display and a local play log.

## Works, with evidence
| Prompt section | State | Where | Checked by |
|---|---|---|---|
| 2 Opening, creation, guide, controls | Done | ui/title.gd, ui/guide.gd, core/settings.gd | input_test |
| 3 Combat rules, weapons | Done, authored swings in 0.7 | combat/, actors/player.gd, actors/swings.gd | tests, playthroughs, filmstrips |
| 4 Floor 1, seven spaces and two secrets | Done | levels/floor1.gd | playthroughs |
| 5 Easy, Normal, Hard | Done | core/data.gd, actors/enemy.gd | cleared by bots with all weapons |
| 5 Nightmare | Done | same | cleared by bots with sword and spear only |
| 5 Secret difficulty | Playable once found; some secret-content copy and reset behaviour not built | core/game.gd | cleared by a bot, about one run in three |
| 5 Golden Goblin | Not built | | |
| 6 Weapon abilities, passives | Coded, unlocks tested. The 25 older weapon abilities are not each play-tested | core/data.gd | unlock tests |
| 6 Hidden-class abilities | Done | core/data.gd, actors/player.gd | one test each |
| 6 Proving Yard | Not built | | |
| 7 Levels, attributes, titles, shop, repair, saves, checkpoints, banking | Done | core/game.gd, core/save_store.gd | tests |
| 7 Constellations and Authorities | Not built | | |
| 7 Drop with confirmation, stack splitting, drag and drop | Not built. Equip, prepare, sell and use work by button | | |
| 8 Later floors, endings | Floor 2 is in, early. Floors 3 to 10 are drafts, switched off | levels/ | |
| 9 Look, sound, interface, options | Done for this floor; minimap and full map added in 0.7 | ui/ | screenshots, both renderers |

## Not verified
- Frame rate on real graphics hardware, above all the owner's ARM laptop; the plaza draws about 2 million triangles. Stalls were measured with a software renderer.
- Difficulty and feel for people, above all the hidden class, balance after step-in/cancels, and how fast Marks grow. A physical controller: input was simulated.
- Mouse-wheel, ultrawide and high-DPI layouts beyond 1280x720 and 640x360.
- This exact .exe. Build 0.6 ran on the owner's Windows 11 ARM laptop through x86 translation. The 0.7 data pack was run on Linux; the ARM program itself has never been started here.

## Known issues
- Lighting quality changes apply when the next area loads.
- Cloth can clip through itself in extreme poses. A helm hides the hidden class's hood.
- One unexplained engine crash in about 200 automated headless runs of 0.1. It did not recur in 40 startup tests.

## Next
Read the owner's speedtest.txt and notes, then finish Stage 1 (camera, hit audit). Floors 1 and 2 until they are right: real frame rates and playtests, Nightmare fairness, ability play-tests, original character art, sound pass. Then the tutorial, then the drafted floors.
