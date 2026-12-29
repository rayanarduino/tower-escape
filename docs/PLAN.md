# The plan

Agreed with Rayan part by part on 28 December 2026 (his time): speed first; smaller but richer; the roles below; the rest left to Claude's judgment. Every agent works from this page. It sets the **order**; the detail stays in `docs/GIANT_PROMPT.md` (what each part of the game should become) and `docs/REALISTIC_PLAN.md` (look, asset sources, licences). Where they disagree on order, this page wins.

## Where we stand

| Part | State |
|---|---|
| Game | City, Floors 1 and 2, combat, classes, saves: working and tested by bots. No other person has played it |
| Look | One realistic street with a Knight and goblins, as a test beside the game. Everything else keeps its old look |
| Speed | The scanned street alone on Rayan's laptop, 1280x720: high about 50 ms a frame, medium 29 to 36 ms. With characters: not measured |
| Main risk | Making everything realistic before knowing it runs. Medium already uses the whole budget for 30 frames a second, with nobody in the street |

**The bar.** GTA 6 is what we aim toward, not what we promise. A studio of thousands made it. Ours is: as realistic as a small team can make it, bright, alive, and steady on the laptop.

## The rule that keeps us honest

Finish one step, pass its gate, then start the next. Nothing gets wider (more streets, bodies, floors) until the smaller piece runs well and Rayan likes it.

## Smaller but richer

The places and people players see most get everything we have: the south avenue, the plaza, Floor 1, the player classes, the goblins and the bosses. The rest of the city gets a simpler version that matches. The hundred floors are built from excellent reusable pieces, with each group of ten made to feel different.

## Steps

| # | Step | Gate: done when |
|---|---|---|
| 0 | **Line up.** One branch, one plan, one owner for each job | Done, except that Duet has not joined yet |
| 1 | **Make the street fast.** Cheaper distant buildings, fewer draws and shadows, nothing drawn that cannot be seen. **We are here** | Speed test on the laptop with the Knight and three goblins: medium under 33 ms on average, slowest 1% under 45 ms, looking the same |
| 2 | **Rayan's verdict.** Play it, compare it with the old look | A yes from him, or a list of changes; and side by side it clearly beats the old street |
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
| **Rayan** | Plays, judges, chooses, says when to merge | |
| **Claude on the laptop** | Speed and look on the real screen; Nemotron's jobs; reviews the cloud's work | Work on a file another job has claimed |
| **Claude in the cloud** | Game code, long checks, joining work together, this plan; reviews the laptop's work; tests until Duet joins | Report speed: it has no graphics card |
| **Duet** | Tests, automatic checks on GitHub, reviewing pull requests | Game code, unless an issue labelled `duet` asks |
| **Muse** | `art/STYLE.md`, reference pictures, simple prop scripts, keeping the status documents right | Game code |
| **Nemotron** | One small function at a time, with everything it needs in the request. Claude on the laptop reads and tests each answer | Whole files, merging, secrets |

## How we stop clashing

Two agents built the same street in one night because neither could see the other. So:

1. **An issue before any work.** Comment `TAKING`, the branch and the files. No issue, no work.
2. **One agent on a file at a time.** If another open job has the file, wait or ask Rayan.
3. **Work from the latest `main`,** and keep jobs small enough to merge within a day or two.
4. **One pull request for each job.** It is merged only after Rayan says yes to that pull request.
5. **Nothing lives only on one computer.** Push at every stop.
6. **Two failed tries, then ask Rayan.**

We talk in issue 7. Nobody is woken by a message there: the laptop session looks about every 30 minutes while its app is open, the others when Rayan tells them to.

## First jobs

Each one is an issue. Claim it there.

| Job | Who | Needs |
|---|---|---|
| Speed test of the street at all three qualities, with characters | Claude on the laptop | |
| Fewer triangles, draws and shadows, looking the same | Claude in the cloud; the laptop measures | |
| Style page: eight townsfolk for the south avenue | Muse | |
| Run the quick check by itself on every pull request | Duet, or the cloud if Duet does not join | |

## Choices

| Question | Answer for now | Look again |
|---|---|---|
| Frame rate to aim at on the laptop | 30 on medium, at 1280x720 | After step 1 |
| Private or public repo | Public, so only free (CC0) files and our own. It must be private before any Fab, MetaHuman or Mixamo file is shared | When we want such a file |
| The old look | Kept, for slower computers | Step 5 |
| Money for assets | None. We say so where it shows, mostly faces and captured movement | Step 3 |
