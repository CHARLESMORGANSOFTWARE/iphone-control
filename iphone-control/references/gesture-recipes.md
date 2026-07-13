# Gesture recipes

All positions below are local to the iPhone Mirroring window. Capture one baseline before planning a batch.

## Tap and context menu

- Tap the visual center of an app or control: `iphone-control tap X Y`.
- Use `right-click X Y` for a context menu when the mirrored iPhone accepts it; otherwise use a press-hold drag with identical start/end coordinates only after a baseline confirms the target.

## Home Screen navigation

- Use `shortcut home` for Home Screen, `shortcut switcher` for App Switcher, and `shortcut spotlight` for Spotlight.
- Use `swipe left` or `swipe right` only when a page change is expected. Verify after the swipe before taking any action on the destination page.
- Enter and exit Home Screen editing through the visible context-menu command. Re-screenshot immediately after editing begins or ends because icons may reflow.

## Press-hold drag

1. Confirm editing mode and the source icon center.
2. Use `drag --from X,Y --to X,Y` with `--via X,Y` waypoints where an intermediate folder would otherwise be crossed.
3. The controller holds the source, moves along each waypoint, and releases only at the final point.
4. Verify the destination and source absence. If the result is a page swipe, do not retry from the old coordinates; read the recovery guide.

## Folder drop

1. Confirm the destination folder and an empty slot.
2. Use `folder-drop --from X,Y --folder X,Y --slot X,Y [--via X,Y ...]`.
3. The controller holds the source, routes through waypoints, hovers on the folder until it opens, moves to the slot, then releases.
4. Verify the app label in the folder or close it and verify absence from the original location.

