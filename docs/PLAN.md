# The plan

Draft, 29 December 2026. Waiting for Rayan's yes. Every agent works from this page. It sets the **order**; the detail stays in `docs/GIANT_PROMPT.md` (what each part of the game should become) and `docs/REALISTIC_PLAN.md` (look, asset sources, licences). Where they disagree on order, this page wins.

## Where we stand

| Part | State |
|---|---|
| Game | City, Floors 1 and 2, combat, classes, saves: working and tested by bots. No other person has played it |
| Look | One realistic street with a Knight and goblins, as a test beside the game (pull request 6). Everything else keeps its old look |
| Speed | The scanned street alone on Rayan's laptop, 1280x720: high about 50 ms a frame, medium 29 to 36 ms. With characters: not measured |
| Main risk | Making everything realistic before knowing it runs. Medium already uses the whole budget for 30 frames a second, with nobody in the street |

**The bar.** GTA 6 is what we aim toward, not what we promise. A studio of thousands made it. Ours is: as realistic as a small team can make it, bright, alive, and steady on the laptop.

## The rule that keeps us honest

Finish one step, pass its gate, then start the next. Nothing gets wider (more streets, bodies, floors) until the smaller piece runs well and Rayan likes it.

## Steps

| # | Step | Gate: done when |
|---|---|---|
| 0 | **Line up.** One branch, one plan, one owner for each job | Pull request 6 judged; 2, 3 and 4 closed; 5 merged; Duet and Muse have answered |
| 1 | **Make the street fast.** Cheaper distant buildings, fewer draws and shadows, nothing drawn that cannot be seen | Speed test on the laptop with the Knight and three goblins: medium under 33 ms on average, slowest 1% under 45 ms, looking the same |
| 2 | **Rayan's verdict.** Play it, compare it with the old look | A written yes, or a list of changes. Go on, adjust the bar, or stop here |
| 3 | **Make the street live.** Eight townsfolk with different faces and clothes, better walking and hit reactions, street sounds, shop windows that show their trade | A minute of video that feels like a place; still inside step 1's times |
| 4 | **Bring it into the game.** The whole south avenue and the plaza, behind a setting, using the town's own plots | You can play from the city gate to the Tower door in the new look; full check clear |
| 5 | **First ten minutes.** Tutorial, camera in boss fights and tight rooms, Floor 1 in the new look | Five people who have never seen it finish Floor 1, and we fix what stopped them |
| 6 | **The rest of the city and everybody in it.** One district at a time; every class, women and men, every goblin, the bosses | Each district passes the speed test before the next begins |
| 7 | **Depth.** Combat that keeps giving, stories and jobs, gear that changes play (stages 2, 4 and 5) | Stage gates in the giant prompt |
| 8 | **The tools for a hundred floors,** then the floors in tens (stages 8 and 9) | Floors 1 to 10 finished and liked before 11 begins |
| 9 | **The top, and release** (stages 10 and 11) | All 100 floors done |

Steps 0 to 5 are the plan. Steps 6 to 9 are the direction, and get their own plan when step 5 is passed: by then we know how long a realistic floor really takes.

## Who does what

| Who | Does | Never |
|---|---|---|
| **Rayan** | Plays, judges, picks licensed assets, merges | |
| **Claude on the laptop** | Everything that needs the real screen: speed, look, builds | Work on a file another job has claimed |
| **Claude in the cloud** | Game code, long checks, joining work together | Report speed; it has no graphics card |
| **Duet** | Tests, automatic checks on GitHub, reviewing pull requests | Game code, unless an issue labelled `duet` asks |
| **Muse** | Reference pictures, `art/STYLE.md`, simple prop scripts | Game code |
| **Nemotron** | One small function at a time, with everything it needs in the request. Claude reads and tests each answer | Whole files, merging, secrets |

## How we stop clashing

Two agents built the same street in one night because neither could see the other. So:

1. **An issue before any work.** Comment `TAKING`, the branch and the files. No issue, no work.
2. **One agent on a file at a time.** If another open job has the file, wait or ask Rayan.
3. **Work from the latest `main`,** and keep jobs small enough to merge within a day or two.
4. **One pull request for each job.** Rayan merges, in the order the issues say.
5. **Nothing lives only on one computer.** Push at every stop.

## First jobs

| Job | Who | Needs |
|---|---|---|
| A. Speed test at all three qualities on pull request 6 | Rayan, or Claude on the laptop | |
| B. Find what costs the most in the street, with numbers | Claude on the laptop | A |
| C. Cut the biggest three costs, one pull request each | Claude in the cloud writes, laptop measures | B |
| D. Run the quick check by itself on every pull request | Duet | Pull request 6 merged |
| E. Style page: eight townsfolk, their clothes and colours, for the south avenue | Muse | |
| F. Choose where realistic bodies, faces and movement come from | Rayan, from a short list by Claude | Decision 2 |

## Decisions for Rayan

| # | Question | If you don't say |
|---|---|---|
| 1 | Frame rate to aim at on the laptop | 30 on medium, at 1280x720 |
| 2 | Make the repo private? Needed before Fab, MetaHuman or Mixamo files can be shared between agents | Stay public; free (CC0) and our own files only |
| 3 | Old look for people whose computers are slow, or realistic only? | Keep both until step 5, then decide |
| 4 | Is there money for assets? Faces and captured movement are the largest gap, and hard to get free | None; use free sources and say where it shows |
