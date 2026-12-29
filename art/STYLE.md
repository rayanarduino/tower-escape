# Style: the south avenue and its people

The look for the realistic redo, starting where players look most: the south
avenue, the plaza, and the eight people who belong there. Bright, clean,
lived-in, realistic. Sunny, never dark or grim. Everything here is original;
no real people and no characters from elsewhere.

This page is written so someone can dress a character from it without asking.
It follows `docs/PLAN.md` (speed first, smaller but richer) and the plots and
shop colours in `levels/street_plan.gd`. If the street's plots or colours
change there, update this page in the same pull request.

## The street they stand in

The avenue runs from the city gate to the Tower door. Shop fronts stand about
8.7 m from its middle; a shop's ground floor is 3.7 m, a house storey 3.0 m,
doorways 1.7 by 2.65 m, window sills at 0.95 m and heads at 2.65 m. People
are dressed to be read at 10 to 30 m in full sun, and still make sense in
shade, at evening, and under the inn's lanterns.

### Palette

Warm stone and whitewash carry the street; each shop owns one clear colour,
and its keeper wears a quieter version of it. Nobody wears the Tower's gold
except the Guild clerk's seal cord: gold means the Tower.

| Where | Colour | Use |
|---|---|---|
| Sunlit stone, paving | `#d8cfc0` to `#efe6d4` | Ground bounce; clothes stay darker than this or they vanish |
| Whitewash | `#f2ead8`, `#eef2e2` | Walls; keep skin and linen off pure white |
| Roof tile | terracotta `#b5544a`, slate `#5b4a86` (Guild), moss `#4f8a72` (Green Bottle) | Echo one roof colour per person, never two |
| Mara's Stores | awning blue `#4d86c6` | Mara's apron stripe and headscarf edge |
| The Green Bottle | bottle green `#58a86a` | Herbalist's sash and bottle glass |
| Pell's Bakery | marigold `#e9a13f` | Baker's neckerchief and oven mitts |
| The Last Lantern | warm amber light, deep plum-brown wood | Innkeeper's waistcoat; lantern glow is the evening key light |
| The Cinder Anvil | charcoal, iron grey, ember orange (sparingly) | Smith's apron; ember only in the forge, not on clothes |
| Hale and Daughter | madder red `#b5544a` | Armourer's lacing and daughter's ribbon |
| Climbers' Guild | slate violet `#5b4a86`, parchment, one gold cord | Clerk's coat; gold cord is the only gold on the street |
| Bunting (z 70 to 124) | the seven shop colours, faded one step | Festival only; everyday street keeps bunting down or sun-faded |

Rules that keep it readable:

- One saturated colour per person, worn above the waist. Trousers, skirts and
  boots stay in the stone/leather range so the eye lands on faces and trades.
- Skin tones span the full human range across the eight; no two neighbours in
  the street share skin, hair and top colour all three.
- Cloth is matte and slightly rough: linen, wool, canvas, leather. Shine is
  reserved for glass bottles, polished metal, wet stone and eyes.
- Dirt lives at hems, cuffs, aprons and boots, never as a grey wash over the
  whole person. These are prosperous tradespeople, not beggars.
- Evening: the same clothes, lit warm from windows and lanterns. If a colour
  dies under amber light (the Guild violet does), give that person a pale
  collar, cuffs or apron front to catch the light.

## The eight

Heights are for the shared humanoid skeleton; keep the upright walk and the
liked movement feel. Build means silhouette first: at 20 m you should know
who it is from outline and one colour before you see a face.

### 1. Mara Venn, keeper of Mara's Stores

- **Age / build:** 52, 1.68 m, sturdy, upright, forearms of someone who lifts
  crates daily. Moves briskly, stops square-on to talk.
- **Face / hair:** warm brown skin, grey-streaked black hair in a low knot,
  laugh lines, reading spectacles on a cord (worn up only at the counter).
- **Clothes:** cream linen blouse with rolled sleeves, long canvas apron in
  undyed flax with a single awning-blue stripe at the hem, brown wool skirt
  to the ankle, scuffed brown boots. Keys and a pencil at her waist.
- **Recognise her by:** the blue-striped apron and the key ring; she is the
  only person on the street who jingles.
- **Where / doing:** her doorway and the crates outside it, checking lists,
  calling prices. The street's memory: she knows everyone's name.

### 2. Tomas Reed, herbalist of The Green Bottle

- **Age / build:** 34, 1.80 m, lean and slightly stooped from bending over
  beds and benches. Slow, careful hands.
- **Face / hair:** pale olive skin, dark brown hair tied back, short beard
  with a pale streak, green-stained fingertips.
- **Clothes:** sage-green long coat with big patch pockets, off-white shirt,
  bottle-green sash at the waist, brown trousers tucked into soft boots.
  A bandolier of small corked bottles across the chest, glass catching light.
- **Recognise him by:** the bottle bandolier and the sash; faint green glass
  glints when he turns.
- **Where / doing:** window boxes and herb bundles by his door, sniffing,
  trimming, labelling. Window shows rows of green bottles, backlit.

### 3. Pell Ader, baker of Pell's Bakery

- **Age / build:** 41, 1.72 m, round and strong, flour to the elbows by
  mid-morning. Cheerful, talks with his hands.
- **Face / hair:** ruddy fair skin, sandy hair under a cloth cap, moustache,
  forearms dusted white.
- **Clothes:** white baker's shirt (never pure white in sun: warm it),
  marigold neckerchief, long white apron over checked trousers, clogs or
  heavy shoes. Oven mitts tucked at his belt.
- **Recognise him by:** marigold neckerchief, flour dust, and the tray he
  carries one-handed at shoulder height.
- **Where / doing:** doorway with trays, feeding the oven visible through the
  window, handing the first loaf to whoever is passing. Smell sells it.

### 4. Sera Lonn, innkeeper of The Last Lantern

- **Age / build:** 47, 1.75 m, tall and composed, posture like a former
  climber. Unhurried; the street slows near her door.
- **Face / hair:** deep brown skin, black hair in a long braid over one
  shoulder with a single amber bead, calm eyes, one old scar through an
  eyebrow.
- **Clothes:** deep plum-brown waistcoat over a cream blouse with wide
  sleeves, long dark skirt with an embroidered amber hem, leather belt with
  a small lantern hook (empty by day). Shawl over one arm in the evening.
- **Recognise her by:** the braid with the amber bead and the plum waistcoat;
  at night she stands in her own lantern light.
- **Where / doing:** inn steps at opening and closing, chalking the board,
  watching the avenue. Rooms, rumours and the day's last news live here.

### 5. Bram Kett, smith of The Cinder Anvil

- **Age / build:** 58, 1.78 m, broad chest and shoulders, arms like rope,
  slight limp he ignores. Economical movement.
- **Face / hair:** weathered tan skin, iron-grey hair cropped short, grey
  beard singed at one corner, burn freckles on the forearms.
- **Clothes:** charcoal shirt with sleeves cut at the elbow, heavy leather
  apron (dark brown, polished by use), grey-brown trousers, iron-toed boots.
  Hammer at his belt only when working; tongs in hand at the forge.
- **Recognise him by:** the leather apron silhouette and the grey beard; he
  is the darkest shape on the street and that is deliberate contrast.
- **Where / doing:** forge mouth and anvil, quench bucket steaming. Sparks
  and ember light are his accent colour; his clothes carry none.

### 6. Wren Hale, armourer of Hale and Daughter

- **Age / build:** 26, 1.70 m, athletic, quick, stands like she is measuring
  you for a cuirass. The "Daughter" of the sign; her father retired upstairs.
- **Face / hair:** light brown skin, dark red hair in a high plait, freckles,
  a measuring tape worn round her neck like a scarf.
- **Clothes:** russet-red fitted jacket with madder lacing, cream shirt,
  dark leather breeches, tall boots, one pauldron worn as a shop sample on
  her left shoulder, polished bright. Red ribbon at the plait's end.
- **Recognise her by:** the single bright pauldron and the measuring tape;
  she glints when nobody else does.
- **Where / doing:** her doorway with a breastplate on a stand, tapping
  metal, fitting climbers. Window: armour pieces on stands, red awning above.

### 7. Ivo Marr, clerk of the Climbers' Guild

- **Age / build:** 63, 1.74 m, slight and precise, ink on the right cuff,
  walks as if the street were a ledger: straight lines, no hurry.
- **Face / hair:** pale skin, white hair combed back, neat white moustache,
  pince-nez. Kind eyes, formal mouth.
- **Clothes:** slate-violet long coat with parchment-pale collar and cuffs
  (they catch evening light), cream waistcoat, dark trousers, polished
  shoes. The Guild seal on a single gold cord at his chest; a ledger under
  one arm, always.
- **Recognise him by:** violet coat, gold cord, ledger. The only formal
  silhouette on the street.
- **Where / doing:** Guild steps at bell times, reading names, pinning
  notices. He is how the Tower enters the street's day.

### 8. Nia Solt, lamplighter and street sweeper

- **Age / build:** 19, 1.62 m, slight and quick, everywhere at once. The
  street's youngest worker and its early riser.
- **Face / hair:** golden-brown skin, black curly hair cut short, a gap
  tooth, perpetually amused.
- **Clothes:** mustard-yellow short jacket (sun-faded, not bright), striped
  shirt, patched brown trousers rolled at the calf, bare ankles, worn shoes.
  Long lamplighter's pole over one shoulder at dusk, broom by day, a ring of
  lamp keys and a small oil can at her belt.
- **Recognise her by:** the pole at dusk and the mustard jacket; she is the
  moving point of light the evening street is timed by.
- **Where / doing:** the whole avenue: sweeping at dawn, lamps at dusk,
  errands between. She connects the seven shops; small jobs start with her.

## Dressing the crowd from these eight

The avenue needs more than eight bodies, but not more than eight designs
until the speed gate passes. Variants, in order of cheapness:

1. **Colour swaps** within the palette: apron stripe, sash, neckerchief,
   jacket and skirt colours rotate through the seven shop colours, faded one
   step for non-keepers.
2. **Hair and skin swaps** across the full range, keeping each keeper's
   signature (Mara's knot, Sera's braid, Wren's plait) unique to them.
3. **One prop each:** basket, bundle, tray, ledger, tool roll, child on hip,
   dog lead. A prop reads faster than a face at distance.
4. **Age by posture and hair**, not by new bodies: stoop, pace and grey do
   the work until step 6 of the plan.

Keep materials shared: one linen, one wool, one leather, one canvas, tinted
per person. New textures are a speed decision, not an art decision, and wait
for the laptop's numbers.

## What to avoid

- Dark, grim or desaturated grading. Aldermere is prosperous and sunny; even
  the smithy is warm, not sooty-black.
- Fantasy costume excess: no glowing runes, oversized pauldrons (Wren's one
  sample excepted), trailing capes or spiked anything on townsfolk.
- Identical faces, identical heights, or a crowd of young men. Women and men,
  old and young, every skin tone, on the first street, not later.
- Licensed or borrowed faces, clothes or pictures. CC0 and our own work
  only while the repo is public; record every asset in `docs/ASSETS.md`.
- Naming or hinting at hidden game content anywhere in art, signs or text.

## Done when

- Each of the eight can be dressed from this page without asking, and told
  apart at 20 m by silhouette plus one colour.
- The street in sun, shade and lantern light still reads bright and clean,
  with gold meaning only the Tower.
- The laptop speed gate still passes with them in the street.
