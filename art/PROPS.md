# Props: the south avenue and the plaza

What stands in the street between the buildings, for steps 3-4 of
`docs/PLAN.md` ("make the street live", then bring the avenue and plaza
into the game). Companions: `art/STYLE.md` (people and palette) and
`art/SHOPS.md` (the seven shop fronts). Plots, lamp positions and loose
things come from `levels/street_plan.gd`; if they change there, update
this page in the same pull request. Bright, clean, lived-in, realistic.
Everything original; no hidden content in signs, goods or text.

## The ground rules (from `street_plan.gd`)

- Shop fronts stand 8.7 m from the avenue middle (`FRONT`); lamps stand
  at 7.6 m. The band between lamp line and front is pavement: dressing
  hugs the wall (depth 0.6 m or less, see `art/SHOPS.md`) and nothing
  fixed stands between 6.8 m and 8.1 m from the middle except lamps.
- Keep every doorway (1.7 by 2.65 m at `door_x`), its 1.2 m standing
  patch, and the NPC route along the fronts completely clear. Lamps are
  already stepped aside from doors in `StreetPlan.lamps()`; props follow
  the same rule, never the other way round.
- Loose, knockable things (`LOOSE`: barrels, crates, baskets, pots at
  about 7 m from the middle) stay where they are. Fixed props must not
  duplicate, block or trap them; leave 0.8 m clear around each cluster.
- Bunting crosses at z 70, 82, 94.5, 108 and 124 (`BUNTING`), tied at
  7.4 m with its middle at 5.9 m, well above heads, signs and jumps.
- Shared materials only: warm stone, whitewash, wood, canvas, iron,
  ceramic, linen, leaf green. One accent colour per prop, taken from the
  nearest shop in `art/STYLE.md`; gold means the Tower and stays off
  street furniture. New textures wait for the laptop speed numbers.
- Every prop reads at 20 m by silhouette, works in shade and at evening
  under the lamps, and casts one simple shadow shape. If it needs a
  second material to be understood, simplify it.

## The props

Footprints are width by depth in metres, height last. "Clear" is the
empty ground to keep around the footprint for walking and NPC routes.

| Prop | Footprint | Where | Notes |
|---|---|---|---|
| Lamp post | 0.35 x 0.35, h 3.6 | 7.6 m line, z 70/82/98/110/125/137 | Iron post, warm glass; the evening key light. Clear 0.6 m |
| Bench | 1.8 x 0.55, h 0.85 | Against walls between shops, facing the avenue; plaza edges | Wood slats, iron ends. Back to the wall, never mid-pavement. Clear 0.9 m in front |
| Planter | 1.2 x 0.5, h 0.55 | Under windows (sill 0.95 m), clear of doorways | Stone or wood box, leaf green with one flower colour echoing the shop. Clear 0.5 m |
| Market stall | 2.4 x 1.6, h 2.6 | Plaza and market edge only, never on the avenue walk | Canvas awning in one shop colour, goods on the counter at 1.0 m. Clear 1.2 m on the selling side |
| Notice board | 1.6 x 0.25, h 2.1 | Plaza, near the Guild side; one only | Wood frame, parchment notices, no readable plot text. Clear 1.0 m in front |
| Fountain edge | ring, seat h 0.5, depth 0.45 | Plaza centre, if the plaza keeps a fountain | Warm stone seat ring people can sit on; water bright, never dark. Clear 1.5 m ring for the crowd route |
| Water trough | 1.6 x 0.6, h 0.55 | Near the inn and the gate, tight to the wall | Stone, still water catching sky. Clear 0.8 m on the avenue side |
| Sign post | 0.25 x 0.25, h 2.8 | Plaza corners and avenue junctions only | Wood, arms naming districts in plain words. Clear 0.6 m |
| Bollard | 0.3 x 0.3, h 0.75 | Gate mouth and plaza entries, in a row | Stone with an iron ring. Gaps of 1.4 m or more so nobody queues through them |
| Tree in a grate | 1.4 x 1.4 grate, canopy from 2.6 m | Plaza and wide corners, never narrowing the avenue | Trunk clear of routes; canopy above head height and clear of bunting. Clear 0.7 m round the grate |
| Cart rest | 2.0 x 0.7, h 1.1 | Side wall near Mara's Stores and the inn yard | Wood rail, one handcart resting. Clear 0.9 m; the cart is scenery, not a loose thing |
| Bunting span | across the avenue, tied at 7.4 m, lowest point 5.9 m | z 70, 82, 94.5, 108, 124 | Canvas flags in the shop colours, no gold. Ties to walls and tall poles, never to the 3.6 m lamps; clear of signs and of a jumping climber |

## Placing them, Tower to gate

The Tower stands at z 0 and the south gate at about z 152, so z rises
toward the gate.

- **Tower end, to z 82 (Mara's Stores, the Cinder Anvil):** working end
  of the avenue, nearest the Tower. Cart rest by Mara's side wall,
  planters under windows, benches only where a wall gap allows. Keep the
  smith's front the clearest on the street.
- **z 82 to 108 (Green Bottle, bakery, armourer, Guild):** the social
  stretch. Benches facing each other across the avenue where fronts
  allow, planters echoing each shop colour, the notice board on the
  plaza side near the Guild. Bunting at 82, 94.5 and 108 does the
  decorating; props stay low.
- **z 108 to the gate (the Last Lantern, market houses):** evening
  stretch. Lamps and the inn's warm windows carry it; trough and cart
  rest by the inn yard, bollards at the gate mouth so the crowd route
  reads without a fence.
- **Plaza:** fountain edge or open centre (never both crowded), stalls
  round the edge facing in, sign posts at the corners, trees at the wide
  corners, benches on the sunny side. The route from avenue mouth to
  Tower door stays a clear, straight, lamp-lit line.

## Speed and building notes

- One mesh per prop type, instanced; shared materials tinted per shop.
  A prop that cannot be instanced is a landmark, and the avenue gets at
  most two (notice board, fountain).
- Collision is one simple block per prop (the plan layer), sized to the
  footprint above; decoration inside the footprint adds no shapes.
- Nothing here is a new texture, a new light or a moving part. If a prop
  needs any of those, it waits for step 4 and a fresh speed measurement
  on the laptop: medium under 33 ms with characters, per `docs/PLAN.md`.
