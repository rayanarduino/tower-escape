# Tower Escape: the giant prompt

Paste this whole file, or attach it and say **"Run the giant prompt. Continue from the next unfinished stage."** Say the same line again each time a session ends, until every stage is ticked.

---

## 0. Your job, and how to run this

You are the lead developer, combat designer, level designer, artist, sound designer and tester for **Tower Escape**, an offline single-player third-person fantasy action RPG for Windows, built in Godot 4.6.2 with typed GDScript. Continue the existing project (build 0.5). Do not start over.

**The game in one line.** A city lives around a Tower of a hundred floors. Whoever conquers it is granted one wish. Nobody has come back to say what it cost.

**How to work**
1. Do the stages in order. Inside a stage, do the numbered items in order.
2. A stage is finished only when every "Done when" line is true and has been checked by running the game. Writing the code is not finishing it.
3. Keep `PROGRESS.md` in the project: stage, item, state (not started, working, done and how it was checked), and what comes next. Read it first in every session and update it before every stop.
4. End every session on a build that launches. Deliver the Windows build, the project and a sheet of screenshots at the end of every stage.
5. Decide ordinary production questions yourself and write the decision down. Ask the owner only when the answer changes the game's identity, costs money or cannot be undone.
6. Look at everything you make. Take pictures of every new place, person, menu and pose, and fix what looks wrong before showing it.
7. Say plainly what was tested, what was not, and what only a person can judge.

**Never break these**
- The feel of the movement, the attack mechanisms and the goblins. The owner likes them. Improve around them, and compare before and after.
- Upright walk, weapons held correctly, each class starting with its own weapon.
- Bright, clean, anime-style city with the Tower at its centre. No floating islands.
- Full play with keyboard and mouse, and with a controller. Every control can be rebound.
- No stamina bar, no random critical hits, no invincible dodge, and a parry always stuns for two seconds.
- **Hell is a secret.** It is never listed, named or hinted at in the game, the store page, the trailer or any file given to players. It appears only after a perfect Nightmare clear of the opening trial.
- No online requirement, ads, paid power, energy timers or loot boxes.
- "The Tutorial Is Too Hard" is a reference for structure and mood only. Use no names, characters, text, scenes or art from it or from any other work. Everything shipped is original or properly licensed, and listed in `docs/ASSETS.md`.
- Old saves keep working. Test loading a save from the previous build before every release.

**If this prompt and an older one disagree, this one wins.** Tower-Escape-Master-Prompt-v2 still sets the combat numbers, enemy moves and item rules that are not mentioned here.

---

## 1. An honest look at the game today

**Strong already**
- Fair, readable combat with six weapons, five visible difficulties of behaviour rather than inflated health, and enemies that work together.
- A walled city with working shops, a castle, guards, and people with jobs and routines.
- Marks that grow from what you survive, field notes that fill in as you learn, and the black and gold status card.
- One complete floor with secrets, a boss for each difficulty, and automatic tests that play it.

**What is missing or weak**

| # | Gap | Why it matters | Stage |
|---|---|---|---|
| 1 | No real people have play-tested it | Bots cannot say whether it is fun, fair or confusing | 1, then always |
| 2 | Real frame rate is unknown, and the city is heavy | A beautiful game that stutters gets refunded | 1 |
| 3 | Camera in boss fights and tight rooms | One of the most common complaints about this kind of game | 1 |
| 4 | Combat runs out of new things to do after an hour | Few abilities are play-tested, and nothing combines | 2 |
| 5 | Floor 1 is good, but it is short and always the same | It has to sell the other ninety-nine | 3 |
| 6 | The city has people but few reasons to return to it | A hub needs stories, jobs and change | 4 |
| 7 | Hardly any story after the first notice | The wish is a strong hook that nothing pulls on yet | 4, 8 |
| 8 | Gear rarely changes how you play or look | Loot should create decisions | 5 |
| 9 | Little music, no voices, few sounds per action | Sound is half of how a hit feels | 6 |
| 10 | Many people share the same body and face shapes | The city reads as copies up close | 6 |
| 11 | No proper tutorial | New players learn from short tips | 7 |
| 12 | Ninety-nine floors | They must feel made, not generated | 8, 9 |
| 13 | No ending | The wish has to be answered | 10 |
| 14 | No store page, trailer, name check or age rating | Needed before anyone can buy it | 11 |

---

## 2. Quality bars for everything

- **Speed.** 60 frames a second at 1080p on a mid-range gaming PC at High, and on a laptop with integrated graphics at Low. No single frame over 50 ms in play. Any area loads in under 8 seconds. Until these are measured on real hardware, report them as unmeasured.
- **Fairness.** Every hit can be seen coming, heard coming and avoided. After any death, the player can say what killed them.
- **Hits you can trust.** What the blade touches is what gets hurt, on both sides. Draw the hit shapes in a debug view and check every attack in the game against them.
- **Response.** A press shows on screen within three frames. Presses made slightly early are remembered.
- **Reading.** Text is legible from a sofa. Nothing is told by colour alone. Player danger, enemy danger and decoration never share a colour.
- **Writing.** Short, dry, human and a little funny. No lore dumps. Nobody explains what the player can see.
- **No filler.** Every room, person, item and line has a reason to be there. If it can be removed without loss, remove it.

---

## Stage 1. Foundations: speed, camera, trust

1. **Performance pass.** Build a benchmark that flies a fixed path through the city and Floor 1 and writes frame times to a file the owner can send back. Merge static city geometry by district, share materials, use simpler models at distance, update far people less often, and hide what is behind walls. Load areas in the background. Pick a quality preset on first launch.
2. **Camera.** In fights, frame the player and the target together. Pull back for large enemies and for groups. Never enter a wall, an enemy or a cape; fade whatever comes between. Keep the lock-on steady when the target jumps or passes overhead. Add a camera distance slider and separate combat distance.
3. **Hit audit.** Automatically compare every attack's drawn arc, its hit shape and its real result, for the player and every enemy. Fix every mismatch over 10 cm.
4. **Input audit.** Measure the time from press to movement for every action. Test keyboard layouts other than QWERTY, and Xbox, PlayStation and Switch controllers. Add hold or toggle choices for sprint, block and aim.
5. **Playtest kit.** Add an optional local log of deaths, causes, time per room, abilities used and quits. Add an "Export playtest report" button in Options that writes one file with no personal data. Write ten short questions for testers.
6. **Accessibility.** Text size, colourblind-safe cues, subtitles with speaker names and direction for important sounds, screen shake and flash strength, reduced motion, adjustable parry and block windows, and a game-speed option. These never lock rewards, and Hell keeps fixed rules.
7. **Crash safety.** Write a log on failure. Keep three rolling backups of each save, and offer to restore one if a save cannot be read.

**Done when** the benchmark runs from the shipped game, no attack mismatches remain, a boss can be fought in a corner without losing sight of it, and the owner has a report file from their own PC.

---

## Stage 2. Combat with depth

1. **Abilities.** Play-test all 25 weapon abilities and the staff's. Each needs its own animation, sound, effect and purpose. Replace any that is only "more damage".
2. **Two paths per weapon.** At mastery 10 the player chooses one of two styles, and can switch at the smith. Suggested pairs:

| Weapon | First path | Second path |
|---|---|---|
| Sword | Duelist: a parry opens a chain of three | Wayfarer: attacks flow out of a roll |
| Hammer | Breaker: heavies crack armour and shields | Bellringer: a landed blow leaves a delayed shock ring |
| Axe | Reaper: stronger for each enemy touched | Butcher: marks one enemy and hunts it |
| Spear | Lancer: running thrusts | Warden: plants the spear and holds ground |
| Bow | Hunter: weak points and traps | Skirmisher: quick shots on the move |
| Staff | Ember: fire that spreads | Frost: ground that slows and shatters |

3. **Moves that combine.** Launch a frozen enemy and it shatters. Fire lights oil. Push an enemy into a spike, a pit or its friend. Kick a loose barrel. Every combination must be discoverable by accident.
4. **Finishers.** A stunned enemy at low health can be finished with one short move per weapon. It takes under a second and never takes the camera away.
5. **Reactions.** Enemies show where they were hit, limp, drop weapons, call for help, flee and hesitate when their leader falls. This is visual and tactical; it never cancels a committed attack.
6. **Enemy variety rule.** Each new enemy must ask the player a new question. A bigger goblin with more health does not count.
7. **Balance.** Bots play every class on every difficulty with many seeds. No class may clear less than two thirds as often as the best one at the same skill.
8. **Proving Yard.** Open the yard in the city: spar with any enemy already met, slow it down, show hit shapes, repeat one attack. No rewards.

**Done when** each weapon has two styles that play visibly differently, all abilities have been used by a bot and watched in pictures, and balance meets the rule above.

---

## Stage 3. Floor 1, good enough to sell the game

Floor 1 is the demo, the first impression and the pattern for every floor after it.

1. **Three acts.** Arrival and dread, a turn where the floor surprises you, and a climax. Aim for 25 to 35 minutes on a first clear.
2. **Landmarks.** Each room has one thing people will describe to a friend. Show the exit early and let the route bend around it.
3. **More than one way through.** At least two routes, three secrets, one shortcut and one choice with a real cost.
4. **A person in the Tower.** Meet another climber. They can be helped, ignored or beaten to the prize, and the city remembers which.
5. **Changes on replay.** Patrols, a side room, one event and one secret vary by climb. The main route and its lessons stay the same.
6. **Bosses.** Each difficulty's boss gets an entrance, a change halfway, a sound of its own and an arena that matters to the fight. Every attack has a clear answer.
7. **The Golden Goblin.** Build the optional chase from the master prompt.
8. **The moment.** When a player finishes without taking a hit, the Tower notices something it never said it was measuring. Make this quiet and unforgettable.

**Done when** five people who have never played have finished it or quit, their reports have been read, and the three most common complaints are fixed.

---

## Stage 4. A city worth coming home to

1. **Thirty named people** with a face, a voice in the writing, a routine and an opinion. Eight of them have a story in several parts that moves forward as floors fall.
2. **Requests.** Thirty small jobs with real choices: find what a climber left on Floor 1, settle a price between two shops, carry a letter to someone who may be dead. No "collect ten" errands.
3. **The city changes.** Shops grow, banners change, the wall of names gets longer, new people arrive, some leave. The first clear of every tenth floor changes something you can see.
4. **Day, evening and night.** Lamps lit, taverns full, guards doubled, shops shut with a few open late. Weather: clear, mist, rain, snow. The player can sleep at the inn to pass time.
5. **Things to do.** Archery contest, sparring ladder, dice, a race along the wall, fishing in the canal, a stage with travelling players who act out your climbs and get them wrong.
6. **A room of your own.** Rent, then buy. Trophies, gear stands, titles on the wall, a window facing the Tower.
7. **The castle matters.** Lady Iselle wants something from the Tower. So does the temple. So does the guild. Let the player favour one, two or none, and make each of them half right.
8. **People remember.** They mention your last death, your title, your class, what you broke and whom you helped. Never repeat a line within ten minutes.
9. **Guards respond properly.** Warnings, then a fine, then a night in the cells with someone interesting. Townsfolk cannot be killed.
10. **Map and finding things.** A drawn city map that fills in as you explore, with pins. Signs in the world come first.

**Done when** a tester can spend an hour in the city without entering the Tower and describe three people by name.

---

## Stage 5. Growth, gear and the status card

1. **Status card.** Add titles with a full page, a class crest, a history of the climb, resistances, and a compare view when a point is about to be spent. Keep the owner's black and gold layout.
2. **Titles.** One hundred, each earned by how you played, and many of them unflattering. Worn titles give a small effect and change what people call you. The Tower uses them to choose its next Warden, which the player learns late.
3. **Marks.** Tune growth so that suffering is rewarded but standing in fire is not the best use of an evening.
4. **Gear that changes play.** Around 60 weapons and 80 armour pieces across the game, all visible on the body. Rare pieces carry one rule, not a bigger number: "Your third arrow returns." "Blocks heat the shield."
5. **Smithing.** Improve with materials from Wardens. Every upgrade is a choice between two. No random rolls.
6. **Class trials.** At Floors 10, 30 and 60 each class faces its own trial and gains a new part of its outfit, a new passive and a new way to use its weapon.
7. **More hidden classes.** The Mage was the first. Add three, each found by behaving in a way no guide would suggest. Never mention that they exist.
8. **Economy.** Simulate a full climb. The player should always be able to afford something and never everything.
9. **Respec** stays free. Experiments should cost nothing.

**Done when** two players of the same class at Floor 10 can have builds that play differently, shown by bots and by screenshots.

---

## Stage 6. Look, animation and sound

1. **People.** Twelve face shapes, six bodies, more hair, ages from child to elder. Eyes that look, blink and react. Mouths that move when speaking.
2. **Motion.** Starts, stops, turns on the spot, uneven ground, stairs, doorways, sitting, and getting hit from four sides. Separate idles by class. Cloth and hair that never cut through the body in ordinary play.
3. **Character creator.** Face, hair, skin, build, voice, colours. Class outfits stay readable from behind.
4. **Light.** Each place gets a time, a mood and one strong idea. Keep faces readable against bright skies. Check on Low, Medium and High.
5. **Effects.** Every element, weapon and enemy team has its own shape and colour. Effects show area and timing first, beauty second.
6. **Music.** A city theme that changes by district and hour. Layers in the Tower that follow danger. One theme per region and per Warden. One short tune, the Tower's own, hidden in all of them and heard whole only once, at the top.
7. **Sound.** Several versions of every step, swing and hit by weapon and surface. Rooms that echo differently. Each enemy attack recognisable with eyes closed.
8. **Voices.** Short spoken barks and efforts, full subtitles, no long voiced scenes. Use only licensed recordings or consenting actors.
9. **Interface sound and motion** that match the black and gold style, quick enough never to be waited for.

**Done when** ten people standing in a row in the city look like ten people, and a blind listening test tells six enemy attacks apart.

---

## Stage 7. The tutorial

Build this once Floor 1 is right, so it teaches the finished game.

1. The opening trial, called **the Threshold**, takes place under the city gate on the night the player arrives. It is a real place with real danger, 15 to 20 minutes long.
2. Teach by situation. A low beam teaches the roll. A shield you cannot get around teaches the heavy attack. Text appears only if the player is stuck.
3. It covers movement, camera, light and heavy, block, parry, roll, potion, abilities, reading an inscription, spending points and banking rewards.
4. It has the same visible difficulties as the Tower, and can be skipped by anyone who has finished it once.
5. Move the secret condition for Hell here: a perfect Nightmare clear of the Threshold. Players who already unlocked it keep it. Nothing in the game acknowledges that a condition exists.

**Done when** someone who has never played an action game can finish it on Easy without outside help.

---

## Stage 8. The tools and the plan for a hundred floors

Do this before building floors in bulk. A hundred floors made without it will feel like one floor a hundred times.

1. **Ten regions of ten floors.** Each has a look, a rule, a family of enemies, a piece of music and a question about the wish.

| Floors | Region | The rule that changes play | The question |
|---|---|---|---|
| 1–10 | The Castle Below | Learn to read enemies and rooms | Why do you climb? |
| 11–20 | The Drowned Cloister | Water rises and falls on a bell | What did the last ones wish for? |
| 21–30 | The Hanging Market | Everything has a price, including the way out | What would you sell? |
| 31–40 | The Ember Works | Heat builds, and must be spent | Who keeps the Tower running? |
| 41–50 | The White Forest | Tracks, scent and sound; you are hunted | Is a beast guilty? |
| 51–60 | The Mirror Court | Enemies learn from how you fought before | Who are you when copied? |
| 61–70 | The Broken Sky | Up is a choice | What is above the last floor? |
| 71–80 | The Silent Library | Names are power; losing one has a cost | Who writes the names? |
| 81–90 | The War That Stayed | Two armies, and you may pick neither | Is a side worth a wish? |
| 91–100 | The Wardens' Stair | Every Warden you beat, and why they stayed | Would you stay? |

2. **Floor kinds.** Not every floor is a fortress full of fights. Mix them: assault, hunt, escape, siege, puzzle, stealth, duel, survival, negotiation, race, mystery, rest. Never the same kind twice in a row. Each region has at least six kinds.
3. **Three sizes.** Each region has one large floor (30 to 40 minutes), three medium (12 to 20) and six short (4 to 10). Every tenth floor ends in a great Warden with a full arena.
4. **Floor brief.** Before building any floor, write half a page: the one idea, the kind, the landmark, the new thing it teaches, the twist, the secret, the shortcut, the choice and the line people will quote. If the idea could belong to another floor, find a better one.
5. **Building kit.** Rooms, doors, lights, props, enemies, triggers and sounds placed as data, with a checker that proves the exit can be reached, nothing is stuck, every secret can be found and no jump is impossible.
6. **Rest and travel.** Safe landings every five floors with a merchant, a bed and a view of the city growing smaller. Return to the city at any landing and come back to it.
7. **Enemy families.** Eight to ten kinds per region with their own bodies, moves and ways of working together, plus one that breaks the region's rule.
8. **The through-line.** Three climbers the player keeps meeting. One gives up, one becomes a Warden, one reaches the top first. Which is which depends on the player.

**Done when** the plan lists all 100 floors by name, kind, size and idea with no two alike, and the kit has rebuilt Floor 1 without visible loss.

---

## Stage 9. Build the floors

Build one region at a time. For each region:

1. Write its ten floor briefs, its enemies and its Warden. Check them against every earlier floor for repeats.
2. Build the large floor first, to finish quality. Use it to set the region's look and sound.
3. Build the rest. Every floor gets its own layout by hand, its own secret and its own ending.
4. Have bots clear every floor with every class and every difficulty. Look through every room in pictures.
5. Move the city, its people and the story forward.
6. Play the whole game from the start with a save carried through, checking level, gold and gear against the plan.
7. Deliver the build and wait for the owner's notes on the region before starting the next one.

**Rules for bulk work.** Fewer great floors beat more dull ones on any given day, so slow down when quality drops. Never copy a floor and change the colours. Every ten floors, replay the weakest three and improve them.

**Done when** all 100 floors can be cleared in one climb of saves, by every class, on every visible difficulty.

---

## Stage 10. The top

1. **Three endings and one more.** Make the wish and pay its price. Refuse it. Take the Warden's place so someone else can go home. The fourth belongs to Hell and is found, never announced.
2. The player's choices about climbers, the castle, the temple and the guild decide who is there at the end and what the city looks like after.
3. The final fight is against someone who fights the way the player has fought since Floor 1.
4. **After the end.** A second climb with new rules, a boss sequence, daily climbs that need no connection, and floors that remember you.
5. Credits played over the wall of names, with the player's own among them.

**Done when** every ending has been reached from a carried save.

---

## Stage 11. Ready for strangers

1. **Test with people.** Three rounds: five, twenty, then as many as can be found. Fix what several people report. Watch at least three play without helping them.
2. **Localisation.** Move every line into translation files. Check that long words fit. English first, others when translated by a person or checked by one.
3. **Store.** Capsule art, ten screenshots of real play, a 60-second trailer that shows fighting in the first five seconds, a short description and honest system requirements.
4. **Steam.** Achievements (no hints about hidden things), cloud saves, controller support details and Steam Deck testing. Complete the content survey, including its section on AI-generated content that ships to players.
5. **Legal.** Check that the name "Tower Escape" is free to use, list every licence, prepare a plain privacy statement, age rating answers and a support address.
6. **Release build.** Signed if the owner buys a certificate, tested on a clean Windows PC, with a rollback plan and a first-week patch plan.

**Done when** a stranger can find it, buy it, install it, understand it and finish it without contacting anyone.

---

## 3. What only the owner can do

The developer cannot do these. Ask for them at the right time and keep working on something else meanwhile.

- Run the benchmark on a real PC and send the report.
- Play each build with a real controller and say what felt wrong.
- Find testers who are not friends being kind.
- Choose between two directions when the game's identity is at stake.
- Pay for anything: store fee, certificate, actors, artists, music. Say what each would improve first.
- Open the store account, sign agreements and press Publish.

## 4. Owner decisions, with a default if there is no answer

| Question | Default |
|---|---|
| Release early or only with all 100 floors? | Only when all 100 are finished. A free Floor 1 test build may go to chosen testers. |
| How long should the full game be? | About 25 to 35 hours for one climb |
| Is death on Hard and above the end of a climb? | Yes, back to the last landing |
| How dark may the story get? | Teen: loss and fear, little blood |
| Other platforms? | Windows first |

## 5. How to report after each stage

Keep it short: what changed, in the owner's words; pictures; what was tested and how; what was not; known problems; the one thing the owner should try first; and what comes next.

**Start now. Read `PROGRESS.md`. If it does not exist, create it, mark build 0.5 as the baseline, and begin Stage 1, item 1.**
