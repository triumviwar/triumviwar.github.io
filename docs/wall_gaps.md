# Walls close up (branch wall-gaps)

The owner (2026-12-06, a screenshot of a palisade dragged between a Barracks and a Cottage):
"making a wall leaves these gaps, how can we fix this?"

## What was wrong

The gaps were **real holes**, not only a drawing problem: a man could walk through them.

- A building's picture stands up over the cells **above** its footprint (the roof): a Barracks
  by about one cell, a Town Hall or a Foundry by two. Letting go of a drag "on the building"
  as you see it puts the pointer on open ground above it, so the wall's last post went down one
  or two cells short of the building. The cell between was open (and half hidden behind the
  roof).
- The same happens by eye against another wall, a cliff, or the side of a building: a run let
  go one cell short leaves a one-cell hole.
- Measured in the test: the owner's pen (a Barracks and a Cottage in the east side, three drags
  aimed at them the way he did) let a man walk out before; after the fix it is closed.

Diagonal runs were already sound: the pathfinder never cuts the corner between two blocked
cells, and a man sent straight across a diagonal palisade stops at it (checked in the test).

## What changed

**A dragged wall runs on to close against what it was aimed at** (`scripts/wall_close.gd`,
used by `Game.place_line` and by the placing ghost, so you see the extra posts before you let go):

- At each end of the path, along its last stretch (straight or an exact diagonal): if the next
  cell is free and the one after it **closes** (a building, a gate, a wall, rocks or a cliff, the
  map's edge, a piece or building your side has planned, another piece of the same path), the
  free cell gets a piece too.
- Up to **3 cells** when the extra cells lie **under a building's roof** (the cells you could not
  see or point at). In the open only **one** cell is filled, so an opening of two cells or more
  that you leave on purpose stays open.
- "Closes" counts the cell straight ahead and the two forward corners: a post touching a building
  only at its corner already leaves no way through.
- A cell is only added where a piece could go anyway (ramps, Farm rows, Mill yards, sites keep
  clear, cliffs: the rules are unchanged), and it costs a piece like any other (15 gold).
- A single piece placed on its own gets nothing added. Gates laid as a line are unchanged.

**The drawing reaches the building**: an end piece whose line runs into a building now joins it
(its stakes go on to the footprint's edge instead of stopping at a lone post). Only along the
line: a palisade running past the side of a building doesn't join it. The pieces round a
building pick their pictures again when it goes up or comes down (`Game._relink_round`).

**The computer's walls**: the computer's expansion walls (`AIExpandWall`) and its ramp walls
(`AI` ramp band) are planned by flooding the ground (every cell an enemy could walk through is
walled), so they close by construction and need no change; they never lay a dragged line. Their
end pieces beside a building join it in the picture the same way.

## Pictures

`docs/shots/wall_gaps/`: `before_pen.png` (the owner's case, holes by the Barracks and the
Cottage), `after_pen.png` (closed), `after_cases.png` (each side of an Armoury, two diagonals, a
run closing on another wall, the two-cell opening kept), `after_diagonal.png` (a man stopped by a
diagonal palisade).

## Test

`tools/test_wall_gaps.gd` (headless; `-- shots` under xvfb for the pictures): the pen leaks with
the rule off and is closed with it on, the closing cells and the end piece's join, straight runs
one short from west, east and south, two short under a roof (closed) and in the open (kept),
two diagonals, a run one short of another wall, a single piece, the ghost's cells in the open,
no corner step through a diagonal, a man shut in a triangle with a diagonal side stays in.

## Claude's choices (for the owner to confirm)

1. **One cell in the open, up to three under a roof.** A two-cell gap in the open is left alone
   as a deliberate opening (a way out for your own men); only one-cell holes are filled.
2. **Cliffs, rocks and the map's edge close too**, not only buildings and walls: a run dragged to
   a cliff one cell short is closed the same way.
3. **The extra pieces cost gold** like any other piece (the label shows the full count).
4. **The end piece joins the building in its picture** (stakes to the footprint's edge) but not
   cliffs or rocks.

## The owner's answer (2026-12-06)

"If I leave 1 square gap, it's a gap. It is supposed to be a gap. What was not supposed to happen is gaps when 2
buildings meet." So a line is only closed up where it meets a BUILDING (or a building the side has planned): the one
cell between its end and the building, plus the cells under the building's roof. A line stopped one cell short of
another wall, a gate, a cliff, rocks or the map's edge keeps its gap (choices 1 and 2 above are replaced by this).
tools/test_wall_drag.gd is back to its 7 pieces.
