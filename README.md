# Tower Escape, partial build 0.9.0

A single-player third-person fantasy action RPG in Godot 4.6.2. **This build is partial.** It has the walled city of Aldermere, with the Tower at its centre, Floors 1 to 10, and two smaller cities outside the walls, Tidewick and Highcairn.

## Play it (Windows)
Unzip the Windows build anywhere, keep the files together and run `TowerEscape.exe`. There are two Windows builds: the ARM one is for laptops with a Snapdragon processor, the other is for Intel and AMD. Windows may warn that the publisher is unknown, because the build is not signed. If it runs slowly, set Quality to Low and lower the 3D resolution scale in Options > Video. If it will not start, run `TowerEscape.exe --rendering-method gl_compatibility`.

Saves live in `%APPDATA%\Godot\app_userdata\Tower Escape\tower_escape_v1`.

## Good to know
- **Attacks work in the air.** A light attack cuts on the way through. A heavy attack throws you at the ground and lands with you. One blow per jump.
- **Jump onto things.** Crates, barrels, carts, benches, fountain rims and rails are solid in the shape you see. Reach the edge of one in mid-air and you climb up. Let go of the direction to drop straight down; tap jump for a short hop.
- **Attacks step in** toward the enemy you are facing. Roll, block or attack again before a swing has fully finished to keep the fight moving.
- **The map** in the corner turns with the camera. M opens the whole one. Inside the Tower, rooms appear once you have walked in them. Options > Comfort turns the small one off.
- You arrive in town already holding your class's weapon. The Tower door is straight up the avenue. Shops line both sides of it, and every door with a sign can be entered. The mirror and the wall of names are in the plaza, and the training yard is to its left.
- **The city:** castle to the north, market east, temple west. Four stairs climb to the top of the wall, one at the end of each slanting street.
- **Classes** start from the same 64 points, spread differently. **Vitality is health. Defense is armor.** The Reaver has the most health; the Ranger is the quickest and the most fragile.
- **Status card:** spend points with the + buttons while you are in town.
- **Meals** from the inn or the bakery last until your next climb ends.
- **Crates, barrels and pots** can be pushed and broken. People back away from a drawn swing, and guards object to it.
- **The menu** (Esc, or Menu on a controller) holds status, gear, arts, marks, field notes, titles and options. Q and E, or LB and RB, turn the pages. P or View jumps straight to Status.
- **Every difficulty is a different watch**, with its own enemies, habits, Warden and hour of the day. The Tower door tells you who is on duty.
- **Wardens change at half health.** The gold line on their health bar shows where.
- **Clearing a floor** gives you a choice of one reward out of three, and the first win over each Warden gives a relic that changes a rule.
- **Achievements and titles** are in the menu. Many titles come from how you climb. People in town notice the ones you wear.
- **Each floor is harder than the last:** more health, heavier blows, bigger groups. Each has one idea of its own, and a way past its Warden that is not a killing blow.
- **Two roads leave Aldermere.** The south gate opens to Tidewick after three floors, the west gate to Highcairn after six. The walk takes hours, so look at the sky. A sign in each city leads home.
- **Something is different on every climb** of Floor 1.
- Not everything in the Tower has to be killed.
- **Speed test:** Options > Video, while in town. It takes half a minute and says how the game runs on your computer. The result is saved as `speedtest.txt` beside the saves.
- **Marks** grow from what you live through: traps, poison, blows, parries, even dying. They survive a lost climb.
- **Field notes** list each enemy move once it has reached you, with its timing and whether it can be parried.
- When a climb ends, a third of your pending gold waits where you fell.
- One **spring** near the end of the Gauntlet closes every wound, once per climb.
- With no enemy near you walk, and walking is quiet. A hit from behind on an enemy that has not noticed you does 50% more damage. Options > Comfort turns walking off, along with the impact pause, damage numbers and the goal marker.
- Options > Video can show the frame rate. Each run also adds a line to `playlog.csv` beside the saves. It stays on your computer.
- The Tower keeps some things to itself.

## Controls
| Action | Keyboard and mouse | Controller |
|---|---|---|
| Move, look | WASD, mouse | Sticks |
| Sprint, jump, roll | Shift, Space, Ctrl | L3, A, B |
| Light, heavy | Left button, Q | RB, RT |
| Timed block, or bow aim | Right button | LT |
| Parry | F | Y |
| Interact, potion, next potion | E, R, wheel down | X, D-pad up, D-pad right |
| Swap weapon | X | D-pad left |
| Lock on, next target | Tab, N | R3, flick right stick |
| Abilities | 1 to 4 | Hold LB + A, B, X, Y |
| Inventory, character, pause | I, P, Esc | D-pad down, View, Menu |
| Map | M | Menu, then RB |

Everything can be rebound in Options > Keyboard and Options > Controller. Button names follow the controller you hold (Xbox, PlayStation or Switch). Tilt the stick gently to walk. While locked on, flick the right stick to change target. Unplugging the controller pauses the game.

## Open the project
Install Godot 4.6.2, import `project.godot`, wait for the first import and press F5.

## Tests
```
tools/check_all.sh          # everything, about 15 minutes. "quick" for the short version
godot --headless --fixed-fps 60 res://tests/tests.tscn                        # rules, saves, physics. Exit code = failures
godot --headless --fixed-fps 60 res://tests/playthrough.tscn -- Easy sword 1 .85   # a bot plays the floor. Mode, weapon, seed, skill
godot --fixed-fps 60 res://tests/pad_test.tscn                                   # the whole menu flow and controls by controller events, needs a window
godot res://tests/input_test.tscn                                             # real key and mouse events, needs a window
```

## Export
Install the 4.6.2 export templates, then `godot --headless --export-release "Windows Desktop" path/TowerEscape.exe`. Use the "Windows ARM" preset for Snapdragon laptops.

See `docs/WALKTHROUGH.md`, `docs/ASSETS.md` and `BUILD_STATUS.md`.
