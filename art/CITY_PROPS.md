# City props: Tidewick and Highcairn, as built

Companion to `art/CITIES.md`. That page says how the two cities should
look; this one records the props they actually use, with the footprints
the game plans routes around, so future dressing keeps the walking line
clear. Numbers are from `levels/city_fill.gd` (the `KIND` table: keep-clear
radius, then the block used for route planning) and the city scripts on
`tower/floors-3-10` at 43c83a0. Words only; no game code.

Shared rules, as in `art/CITIES.md`: every prop keeps the walking line
clear, gold means the Tower and appears in neither city, one saturated
colour per view (signal red in Tidewick, forge orange in Highcairn).

## Tidewick props in use

| Prop | Footprint (m) | Keep-clear (m) | Notes |
| --- | --- | --- | --- |
| Net rack (`net`) | 3.0 by 0.4 | 1.6 | Against rails, never across a boardwalk. Longer and thinner than the 2.4 by 0.6 in `art/CITIES.md`; that page should be corrected to match. |
| Fish drying rack (`fish`) | 1.8 by 0.9 | 1.1 | Downwind of doors. Depth is 0.9, not the 0.8 in `art/CITIES.md`. |
| Crates (`crates`) | 1.9 by 1.0 | 1.1 | Stacked; cats on top where the sun is. |
| Barrels (`barrels`) | 1.5 by 1.4 | 0.9 | Salt and tar; tar-black at the waterline. |
| Planter (`planter`) | 1.8 by 0.7 | 1.0 | Sea-green or harbour-blue paint, faded. |
| Washing line (`line`) | 4.4 by 0.8 | 2.2 | Sail canvas and oilskins; never over a doorway. |
| Urn (`urn`) | 0.9 by 0.9 | 0.55 | Shells, mostly. Pim Cockle is buying. |
| Sacks (`sacks`) | 1.4 by 1.2 | 0.9 | Keep off the wet boards. |
| Table (`table`) | 2.2 by 2.2 | 1.35 | Herring Square; mending nets while talking. |
| Wagon (`wagon`) | 1.9 by 2.8 | 1.7 | Shore end only; boardwalks are for feet. |
| Garden (`garden`) | 4.2 by 3.0 | 2.5 | Behind houses, above the tide's reach. |
| Hive (`hive`) | 0.8 by 0.8 | 0.6 | One per view is plenty. |
| Timber (`wood`) | 2.4 by 1.1 | 1.3 | Silvered, stacked off the boards. |
| Saw bench (`saw`) | 2.6 by 2.4 | 1.6 | Shipwright's end of town. |
| Water butt (`butt`) | 1.2 by 0.5 | 0.8 | By the lighthouse keeper's door. |
| Flag (`flag`) | 0.3 by 0.3 | 0.3 | The one signal-red note per view lives here or on a door. |

Not yet built, from `art/CITIES.md`: mooring posts at boardwalk edges
(gulls on top), coiled rope flat enough to walk over (0.5 m disc, no
keep-clear), tide marks on every stilt (green below, white salt above).
These are dressing, not obstacles; none may narrow a boardwalk.

## Highcairn props in use

| Prop | Footprint (m) | Keep-clear (m) | Notes |
| --- | --- | --- | --- |
| Ore cart | 1.12 by 1.62 | on rails | Rim size as built; body 1.0 by 1.5. `art/CITIES.md` says 1.2 by 0.8 and should be corrected. Rails flush or ramped where paths cross. |
| Timber stack (`wood`) | 2.4 by 1.1 | 1.3 | Against walls, snow slab on top. |
| Crates (`crates`) | 1.9 by 1.0 | 1.1 | Lift crates; keep the lift queue clear. |
| Barrels (`barrels`) | 1.5 by 1.4 | 0.9 | Forge end; forge orange stays sparing. |
| Sacks (`sacks`) | 1.4 by 1.2 | 0.9 | Coal sacks by the mine mouth. |
| Trough (`trough`) | 1.9 by 0.7 | 0.8 | Ice skimmed at shift change. |
| Wagon (`wagon`) | 1.9 by 2.8 | 1.7 | Bottom terrace only. |
| Barrow (`barrow`) | 0.9 by 1.8 | 0.9 | Leaning where the work stopped. |
| Washing line (`line`) | 4.4 by 0.8 | 2.2 | Frozen stiff half the year; that is the joke, keep it. |
| Saw bench (`saw`) | 2.6 by 2.4 | 1.6 | |
| Tent (`tent`) | 3.0 by 3.2 | 2.1 | Prospectors', outside the terraces. |
| Table (`table`) | 2.2 by 2.2 | 1.35 | Soup, mostly. |
| Flag (`flag`) | 0.3 by 0.3 | 0.3 | Deep red against snow. |

Not yet built, from `art/CITIES.md`: sledges leaned at doors, coal
scuttles (0.5 m), snowmen with miners' lamps, icicles only where nobody
walks, cleared paths darker than the snow beside them so the walking
line reads at a glance.

## Corrections owed to art/CITIES.md

- Net rack 2.4 by 0.6 m -> 3.0 by 0.4 m as built.
- Fish drying rack 1.8 by 0.8 m -> 1.8 by 0.9 m as built.
- Ore cart 1.2 by 0.8 m -> 1.12 by 1.62 m rim as built.
- Fish crates "0.6 m square, stacked three high" and salt barrels
  "0.7 m" describe single pieces; the planned blocks above are the
  clusters. Both can stay if labelled as such.

## Done when

- A dresser can place any prop above from this page without asking,
  and the walking line, doorways and lift queue stay clear.
- `art/CITIES.md` and this page agree on every number.
