# Progress
Follows docs/GIANT_PROMPT.md. Update before every stop. **Run `tools/check_all.sh` after every large update; no build goes out until it says "All clear."**

**Baseline:** build 0.9.0. City, classes, status card, Floors 1 to 10, two cities outside.

| Stage | State | How it was checked |
|---|---|---|
| 1 Foundations | Working: city welding, speed test, save check done | Draw calls counted; real frame rate not known |
| 2 Combat | Working: enemy tricks, mode tactics, authored swings, air attacks, step-in and cancels done; upgrade paths for weapons not started | Tests, filmstrips, bot climbs |
| 3 Floor 1 | Working: watches, events, prisoner, duel, Warden turns and entrances, golden goblin, small variations, quiet ending done | Tests, bot climbs, tools/floor1_test, pictures. No human playtest |
| 4 City | Working: hours and weather, 30 named people, 18 errands, pastimes, own room, notice board, players, Watch, map pins done; the city follows Floors 1 and 2 (statue, banner, newcomers, nine stories); later floors need their own steps. Tidewick and Highcairn stand outside, with 20 named people and 6 errands | tools/errand_test, crowd test, pictures |
| 5 Growth and gear | Working: titles, achievements, relics, reward choice done | Tests |
| 6 Look and sound | Partial: filled city, animals, minimap and map in; one realistic street with the Knight and goblins as a test beside the main game; new bodies, faces, clothes, weapons and ten kinds of monster in the whole game since 0.9; music and voices not started | Pictures, tools/slice_test.gd, times on the owner's laptop for the street alone |
| 7 Tutorial | Not started | |
| 8 Plan for 100 floors | Not started | |
| 9 Floors | Partial: Floors 2 to 10 each have an idea of their own and a second way past the Warden (docs/floors/). 3 to 10 share Floor 2's masonry and enemy kinds, and want more scenery | Tests, bot climbs. No human playtest |
| 10 Endings | Not started | |
| 11 Release | Not started; ARM export preset in, builds not cut yet | |

**Realistic redo** (docs/REALISTIC_PLAN.md): steps 1 to 6 of Phase 1 are built, except motion capture, and the two versions of the street are combined. Decision point: the owner plays it, judges it and sets a frame rate to aim at.

**Next:** read the owner's speedtest.txt and notes, then finish Stage 1 (camera, hit audit). Then balance review after step-in/cancels.
