# The still review: marking what the painter got wrong (job still-review, 2026-11-29)

The campaign's paintings (the stills in campaign/stills) were made by ChatGPT, and some of them have the usual mistakes:
a third arm, six fingers, a blue flag where the Crown is purple, letters on a crate. This job gives one tool to mark
those mistakes, used in two ways:

1. **The stills viewer**, for you, the designer. Every still of the campaign, whether you have seen it in a mission or
   not. It is removed before the game is released.
2. **The report flag**, for players. A small flag at the top right of a still while it is shown in the campaign. It
   opens the same tool, for that one picture only.

Both open **the still marker**. Pictures are in docs/shots/still_review/.

## The still marker

The picture fills the left of the screen; the controls are on the right.

- **Draw a mark.** Pick BOX, OVAL or LASSO, then drag on the picture round the problem. A box and an oval are dragged
  corner to corner; the lasso follows your finger or mouse as a free outline. Each mark gets a number.
- **Say what it is.** The chosen mark shows ten kinds of problem: extra or missing limb, wrong hands or fingers, face,
  extra or missing weapon, wrong uniform or colour, wrong era or object, text or lettering, creature anatomy,
  perspective or scale, other. Tap one. Under them, write **what it should be instead**, for example "two hands on the
  musket, not three" or "the flag must be Crown purple".
- **Change a mark.** Pick MOVE. Tap a mark to choose it, drag it to move it, drag the small square at its lower right
  corner to make a box or an oval bigger or smaller. DELETE THIS MARK removes it; the others are numbered again. The
  list under MARKS chooses a mark too.
- **Look closer.** The mouse wheel or two fingers zoom; with MOVE chosen, dragging the empty picture moves it; the
  right or middle mouse button always moves it. FIT shows the whole picture again; plus and minus zoom.
- **Keys on a computer:** B box, O oval, L lasso, M move, F fit, Delete removes the chosen mark, Esc closes, the left
  and right arrows go to the previous and next still in the viewer.
- **SAVE** keeps the report. Closing, PREVIOUS and NEXT save by themselves too.
- **COPY REPORT** puts the report's text on the clipboard.

Each report is kept on the device in the game's user folder, under still_reports:

- `<still>.json`: the marks, in the picture's own pixels, with their kind, note and date, and the game version.
- `<still>_marked.png`: the still with the numbered marks drawn on it in yellow.

A still with no marks left and not ticked as reviewed has its report removed.

## The stills viewer (designer only)

Settings, OTHER, STILLS VIEWER (under the ANIMATION VIEWER). Every still, grouped by mission with the mission's title.
A red tag on a picture says how many problems are marked; a green tick says you have reviewed it.

- The filter buttons show ALL, MARKED (with problems), UNMARKED, or REVIEWED stills.
- Tap a still to open it in the marker. PREVIOUS and NEXT go through the stills the filter shows.
- In the marker, **MARK AS REVIEWED** ticks the still when you have looked it over, with or without problems.
- **EXPORT ALL** (in the viewer or the marker) makes a new folder, still_reports/export_ followed by the date and time,
  with every report, every marked picture and one text, all_reports.txt, of all the reports. That text is also copied
  to the clipboard, and on a computer the folder opens.

Looking at stills in the viewer does **not** count as having seen them, so it never opens a still for the main menu's
picture (Settings, DISPLAY, MAIN MENU PICTURE).

## How to send the reports to Claude

1. Mark the stills, then press EXPORT ALL.
2. Paste the copied text into the chat (or attach all_reports.txt), and attach the `_marked.png` pictures from the
   export folder.
3. Claude turns each still into **one ChatGPT redraw request**, the same way as the sprite audit
   (docs/sprite_hallucination_audit.md): the marked picture is the reference, the numbered marks say what to fix, and
   everything not marked is to stay the same.

Each report already reads like the start of a request. It gives the still's file and size, its mission and caption,
then one line per mark: the number, the kind, where it is on the picture (in pixels and in words, like "upper left"),
and what is wanted instead. Colour, era, creature and lettering marks carry a short reminder of the game's rules (the
Crown purple, the Clockwork red and brass, the Brood green, the rebels green and black; the gunpowder age; the Brood
reptilian; no lettering in pictures).

On the web build the user folder lives inside the browser, so there is no folder to open: use the copied text, and
make the pictures on a computer.

## The report flag (players)

Every real campaign still on screen has a small round flag at its top right: a mission's opening and ending, the
picture of a line in the dialogue box, a briefing, a debrief, a hub's painting if it is a still. Placeholder pictures
have none. Its tooltip says "Report a problem in this picture".

- Pressing it stops the show: the opening's lines wait, and a match played alone pauses (an online match goes on).
- The marker opens for **that picture only**, with no viewer, no other stills and no export.
- SAVE REPORT keeps the report on the player's device and says thank you. COPY REPORT copies the text; OPEN THE DISCORD
  opens the game's Discord (the link in UpdateCheck.DISCORD), to post the text with the saved picture.
- **Nothing is ever sent by itself.** There is no server: the report only leaves the device if the player copies it.
- Settings, DISPLAY, **SHOW PICTURE REPORT BUTTON** (on by default) hides the flag.
- The flag never covers the dialogue or its buttons: it sits on the picture's own corner, inside the screen.
- The game's own picture tools (the tools/shot_ scripts) and tests run without the flag unless they ask for it
  (StillReportIcon.show_in_shots).

## What to remove at release

One switch: in scripts/dev_tools.gd set **STILL_VIEWER to false**. The STILLS VIEWER button disappears from Settings
and the page refuses to open. The players' report flag stays; turn it off for everyone by making Settings'
still_report_btn default false, if you ever want that. CLAUDE.md has a line saying so.

## The files

- scripts/ui/still_reports.gd (StillReports): the reports, the marked picture (drawn pixel by pixel, so it works
  without a screen and in the web build), the text report, EXPORT ALL.
- scripts/ui/still_marker.gd (StillMarker): the marker.
- scripts/ui/still_viewer.gd (StillViewer): the viewer.
- scripts/ui/still_report_icon.gd (StillReportIcon): the flag. StillView puts it on every real still.
- scripts/dev_tools.gd (DevTools): the release switch.
- tools/test_still_review.gd: the test. tools/shot_still_review.gd: the pictures.
- Texts in tools/i18n/88_still_review.txt (English, Portuguese, Spanish).

## Claude's choices

1. The kind of a problem is picked from ten buttons, not a drop-down list: easier with a finger, and every kind is in
   view at once.
2. Marks are yellow on the saved picture with a black edge, and numbered in yellow circles: they show on dark and light
   paintings alike. The chosen mark is light blue on screen.
3. A report with no marks and no reviewed tick is removed, so the viewer's counts stay true.
4. A match played alone pauses while a player marks a picture; an online match does not (pausing it would stop the
   other player).
5. The reports are in plain English whatever the game's language, because they are written for Claude.
