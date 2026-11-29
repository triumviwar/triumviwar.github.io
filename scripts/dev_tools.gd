class_name DevTools
## Tools for the designer only, to be switched off before the game is released.
##
## AT RELEASE: set STILL_VIEWER to false (the owner, 2026-11-29: players must not browse every campaign still). That
## hides the STILLS VIEWER button in Settings > OTHER and the page refuses to open. The players' own REPORT A PROBLEM
## icon on the still in front of them stays (docs/still_review.md).

const STILL_VIEWER := true

## (tests only: the viewer's switch read through this, so a test can check the "off" case without editing the file)
static var still_viewer_test_off := false


static func still_viewer() -> bool:
	return STILL_VIEWER and not still_viewer_test_off
