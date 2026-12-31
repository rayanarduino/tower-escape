# Style: characters, realistic but bright

Design bible for the character update. Words only; building belongs to the
workshop and the character code. Companions: `art/STYLE.md` (Aldermere
townsfolk), `art/CLASSES_GOBLINS.md`, `art/WARDENS.md`, `art/CITIES.md`.

## Shared rules

- **Read at 20 m in this order:** silhouette, one saturated colour above
  the waist, weapon shape, face and hair. If a character needs its face to
  be identified, the silhouette has failed.
- **Bright, never grim.** Skin, cloth and leather stay in mid-to-light
  values. The near-black Knight is the anti-pattern: armour reads as
  sunlit steel with warm bounce, not as a dark shape. Darkness is reserved
  for outlines, eye sockets, forge interiors and the Unlit Gallery.
- **Gold means the Tower.** No hero, goblin, Warden below Floor 10, or
  townsfolk wears gold. Bronze, brass and copper are people's warm metals;
  gold arrives with the Castellan.
- **Upright walk, correct grips** are design constraints: every outfit
  clears the weapon arc, shield arm and bow draw. Capes, skirts, aprons
  and hair are checked in motion, not in a T-pose.
- **One workshop, mixed parts.** Heads, hair, skin tones, clothes and
  armour are shared across heroes, townsfolk and goblins where anatomy
  allows. Variation comes from combination and palette, not unique meshes.
- **Licences recorded.** Every downloaded base or resource is checked for
  commercial use and recorded; restricted files stay out of the public
  repo, under git-ignored `assets/licensed/` only.

## The six heroes

| Hero | Silhouette at 20 m | Palette | Weapon read |
|---|---|---|---|
| Knight (sword) | Broad shoulders, straight verticals, shield as a flat rectangle | Sunlit steel, cream cloth, madder-red accent | Straight blade plus shield edge; the only big flat shield plane |
| Vanguard (hammer) | Widest, low centre of mass, heavy forearms | Iron, dark leather, ochre cloth | Hammer head high at rest; biggest mass above the shoulders |
| Reaver (axe) | Lean, diagonal, asymmetric: one pauldron, one bare arm | Russet, undyed wool, blackened iron | Axe crescent; asymmetry is the identifier |
| Sentinel (spear) | Tallest, narrow, spear extends the line upward | Slate blue-grey, pale cloth, silvered steel | Spear point above head height; the tallest vertical line |
| Ranger (bow) | Slim, hooded or capped, quiver diagonal on the back | Forest green, tan leather, no metal shine | Bow curve; quiver readable from behind, the player's usual view |
| Mage (staff) | Flowing verticals, layered cloth, no armour planes | Deep violet or teal, pale trim, warm wood | Staff head shape (orb, ring or fork); cloth movement sells it |

### Man and woman, without stereotypes

- Same armour coverage, same weapon size, same stance and walk. No
  exposed midriffs, no heels, no smaller shields.
- Differentiate through anatomy (shoulder/hip proportions, jaw, brow),
  hair options offered to both, and fit: armour shaped to the body
  wearing it, never shrunk or sexualised.
- Palette belongs to the class, not the sex: both Knights are the same
  red-and-steel read at 20 m.
- Faces vary in age and features across all twelve; scars, spectacles and
  grey hair are available to everyone. No default pretty or rugged face.
- Long hair is tied, braided or capped for both sexes in combat classes,
  and never clips weapons or shields.

## Goblins: variation without losing the feel

Preserve the liked goblin feel and movement exactly: same skeleton, same
proportions family, same gait. Vary surface and kit, never the read.

- **By kind, silhouette first.** Goblin: base body, scrap cloth, short
  blade. Warrior: scrap armour planes, broader outline. Archer: hood,
  quiver diagonal, bow curve. Shaman: fetish staff, layered rags, tallest
  read. Powder Goblin: keg on the back, a round mass no other kind has.
  Champion: largest, most complete armour, banner or plume, hotter trim;
  reads as the one to kill first.
- **Individuals within a kind:** skin tone from yellow-green to
  brown-green, ear length and notches, nose and jaw variants, hair tufts
  or bald, muted scrap cloth colours, one patched or missing armour
  piece, a war-paint stripe in the floor's accent. Two side by side
  differ; a pack still reads as one kind at a glance.
- **Scaling with height is visible:** trim colour heats as floors rise
  (madder to ember to violet), armour completes, posture straightens.
  Difficulty shows before it is numerical.

## Wardens and townsfolk

- **Wardens, Floors 1 to 10:** each owns its floor's accent and one
  exaggerated silhouette feature tied to the floor's idea (chains,
  oven-door chest plate, bell helm, lamp, candle crown, standard, curtain
  veil, the Castellan's gold). Recognisable before the first blow; the
  halfway change alters light or silhouette, not just health.
- **Townsfolk:** dressed for weather first, trade second, one saturated
  colour above the waist matching their shop. Aldermere aprons and shop
  colours; Tidewick oilskins and harbour blue; Highcairn layered wool and
  mittens on cords. Named people get one unique identifier; crowd folk
  vary by workshop combination. Dirt at hems and cuffs only.

## Budgets

- Triangles: heroes and Wardens at most about 30k, goblins 20k (packs),
  townsfolk 15k (crowds), crowd variants sharing meshes with palette
  swaps. Test the total on screen: Knight plus three goblins, and a full
  town square, on the owner's laptop.
- Materials shared and tinted: skin tones, cloth palette, leather, steel,
  iron, wood, hair. Shine reserved for polished metal, glass, wet
  surfaces and eyes. Watch draw calls per character, not just triangles.
- Hair is geometry on a shared material. Eyes get the one small specular
  accent, for life at conversation distance.

## Screenshot review checklist

1. Interface hidden at 20 m: class, kind or city named from silhouette
   and one colour?
2. Back view: quiver, shield, staff head, powder keg still readable?
3. Mid-swing, mid-draw, blocking: grips correct, nothing clipping?
4. Shade side and evening lamplight: still bright, not a black shape?
5. Pack test: six goblins, kinds distinct, individuals varied, no twins
   side by side?
6. Twelve heroes in a row: six classes obvious, pairs equal in armour
   and presence?
7. Gold audit: none outside Floor 10 and the Tower.
8. Speed: Knight plus three goblins and a town square inside the frame
   budget on the owner's laptop.

## Risks

- Realistic drift into grim: hold the bright palette; mood from light.
- Uncanny faces: clean planes and strong brows beat attempted
  photorealism. Budget face work first.
- Animation breakage: check every attack, dodge, parry and climb in
  motion; clipping appears there, not in stills.
- Variation cost: test worst-case draw calls with a full pack and a full
  street, not single characters.
