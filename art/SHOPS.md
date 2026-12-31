# Shop dressing: the seven south-avenue shops

What each shop front shows of its trade, for step 3 of `docs/PLAN.md`
("shop windows that show their trade"). Companion to `art/STYLE.md`
(the people and palette); plots, widths and colours come from
`levels/street_plan.gd`. Bright, clean, lived-in, realistic. Everything
original; no hidden content in signs, goods or text.

## Rules for every front

- Read the trade at 20 m from silhouette and one colour, before any sign
  text. The keeper in `art/STYLE.md` wears a quieter version of the same
  colour, so person and shop match without a label.
- Window band is sill 0.95 m to head 2.65 m; doorway 1.7 by 2.65 m at
  `door_x`. Dress inside that band: goods between 1.0 and 2.2 m read best;
  nothing hanging below 2.2 m over the pavement.
- Keep the doorway, a 1.2 m swing/standing patch in front of it, and the
  NPC route along the front completely clear. Pavement dressing hugs the
  wall (depth 0.6 m or less) and never narrows the avenue walk below the
  lamp line at 7.6 m from the middle.
- One hero arrangement per window, repeated small goods around it. Shared
  materials only (wood, canvas, glass, ceramic, iron, linen), tinted per
  shop; new textures wait for the laptop speed numbers.
- Goods are the shop's real stock, tidy but handled: one item out of line,
  a price slate, a tool left where it was used. No glowing goods, no gold
  (gold means the Tower), no text a player must read to understand a shop.
- Evening: each window is a warm rectangle with the hero silhouette dark
  against it. If a display only works in daylight, it is not finished.
- Loose, knockable things already placed in `street_plan.gd` (`LOOSE`)
  stay where they are; dressing must not duplicate or block them.

## The seven, Tower to gate

The Tower stands at z 0 and the south gate at about z 152, so z rises
toward the gate: Mara and the smith (z 75-76) are nearest the Tower, the
inn (z 114) is at the gate end. Listed in that order.

### 1. Mara's Stores (left, z 75.5, awning blue `#4d86c6`)

General stores: the avenue's pantry and hardware in one.
- **Window:** stacked crates and sacks behind glass, blue-striped canvas
  over the top crate; jars in a row on the sill, labels blank or one word.
- **Doorway:** hanging scale and a chalk price slate beside the door;
  brooms and a rope coil in a barrel, tight to the wall.
- **Pavement:** two crates and a basket (already in `LOOSE` nearby), one
  crate open with apples or onions showing. Nothing stacked above 1.1 m.
- **Sign:** painted board, blue band, a crate-and-key mark. No lettering
  needed to know it sells everything.

### 2. The Green Bottle (left, z 88.0, bottle green `#58a86a`)

Herbalist: glass and leaves.
- **Window:** rows of green bottles on two shelves, backlit by day and
  lamplit by night; herb bundles hanging in the top corners, clear of the
  2.2 m line inside the glass.
- **Doorway:** window boxes with living herbs either side, a mortar on a
  small wall bracket, bundles drying under the awning edge.
- **Pavement:** one planter and a watering can; keep it the greenest,
  quietest front on the street.
- **Sign:** a bottle silhouette in green glass or painted wood.

### 3. Pell's Bakery (left, z 100.0, marigold `#e9a13f`)

Bakery: warmth you can see.
- **Window:** loaves and rolls on wooden boards in a stepped pile, one
  tray tilted toward the street; flour dust on the sill inside, oven glow
  visible behind, never soot.
- **Doorway:** a leaning board with the day's loaves chalked as pictures,
  sacks of flour just inside the door, visible but out of the walk.
- **Pavement:** a bench and one basket of yesterday's rolls for the birds;
  crumbs are a texture, not geometry.
- **Sign:** a loaf mark, marigold band. Smell cannot be modelled; the
  stepped golden pile does the work.

### 4. The Last Lantern (left, z 114.0, two floors, no awning)

Inn: the evening anchor. Widest front (16 m), two window bays.
- **Windows:** left bay tables, mugs and a hearth glow; right bay a
  noticeboard and stacked chairs before opening. Curtains half-drawn,
  cream linen, plum-brown wood frames.
- **Doorway:** one large hanging lantern, lit at dusk (Nia's round ends
  here), a boot scraper and a bench under the windows.
- **Pavement:** two barrels as standing tables, tight to the wall; a
  hitching rail only if it keeps the NPC route clear.
- **Sign:** a lantern mark, amber on plum-brown. At night this front is
  the brightest on the avenue and the others dim toward it.

### 5. The Cinder Anvil (right, z 76.0, no awning, stone wall)

Smithy: dark shape, warm mouth.
- **Window:** small and high goods only: horseshoes, hinges and tools on
  pegs, iron grey against pale stone. The forge itself is the display:
  ember glow in the open front, quench bucket steaming.
- **Doorway:** an anvil silhouette just inside, coal scuttle and a stack
  of bar iron along the wall, all inside the 0.6 m pavement depth.
- **Pavement:** one barrel and a grindstone on a frame; sparks stay in
  the forge, never over the walk.
- **Sign:** an anvil mark in iron on wood. Ember orange appears here and
  nowhere else on the street.

### 6. Hale and Daughter (right, z 88.5, madder red `#b5544a`)

Armourer: polished metal, red awning.
- **Window:** one breastplate on a stand as hero, helmet and pauldrons
  flanking it, leather straps and a red cloth under each piece. The only
  window allowed to glint in sun.
- **Doorway:** a second stand with a shield, measuring marks chalked on a
  board, a stool and a polishing cloth left on it.
- **Pavement:** a crate of rivets and straps; keep metal off the ground
  and the walk completely clear for fitting customers.
- **Sign:** a shield mark, madder band. Nothing oversized or spiked:
  real armour, well kept.

### 7. Climbers' Guild (right, z 103.0, two floors, slate violet `#5b4a86`)

Guild hall: order, paper, the Tower's presence on the street.
- **Windows:** left bay a noticeboard with pinned parchment sheets (blank
  or ruled lines only, no readable lore), right bay a long table, ledger
  and map roll silhouettes. Parchment pale, violet frames.
- **Doorway:** wide steps kept empty, a bell beside the door, one gold
  seal disc above it — the street's only gold, matching Ivo's cord.
- **Pavement:** nothing loose. A bench and a lamp, both fixed, both clear
  of the steps. This front is formal where the others are busy.
- **Sign:** a tower mark in violet and parchment, no words needed.

## Cheap variants and staging

- **Time of day:** morning (shutters open, goods being carried out),
  midday (full display), evening (lantern and window glow, pavement goods
  brought in). Same meshes, moved or hidden; no new art per hour.
- **Festival:** bunting in the seven shop colours, faded one step, plus
  one extra crate or tray per front. Everyday street keeps bunting down.
- **Crowd tie-in:** each keeper's signature prop from `art/STYLE.md`
  (tray, ledger, bottle bandolier, measuring tape) matches the window hero
  so a player links person to shop at a glance.
- **Speed:** aim for each front to be one welded dressing group plus its
  loose items; glass is one material street-wide. If a front needs its own
  texture, it waits for step 1's numbers like everything else.

## Done when

- A new player walking gate to Tower can name each trade from across the
  avenue without reading a sign, in sun and at dusk.
- Doorways, the NPC route and the lamp line stay clear with all dressing
  in place, and the laptop speed gate still passes.
- No front uses gold except the Guild seal, ember except the forge, or
  glow except windows and lanterns.
