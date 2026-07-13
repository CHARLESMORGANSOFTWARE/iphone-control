# Recovery

## iPhone in Use or disconnected

Stop. Ask the user to lock or reconnect the phone. Run `iphone-control status`, capture a fresh baseline, and plan again only after the window is present and stable.

## Accessibility permission missing

Do not retry the gesture. Identify the process running `scripts/iphone-control`; ask the user to grant that host Accessibility access in **System Settings > Privacy & Security > Accessibility**, then run `status` again.

## Drag becomes a page swipe

Release safely, capture a fresh baseline, switch from Computer Use drag to the controller, and use the named `deliberate` timing profile. Reconfirm editing mode and source coordinates before a new attempt.

## Wrong folder opens or layout reflows

Release without a further move, exit editing if necessary, capture a fresh screenshot, and discard every saved coordinate. Route around intermediate folders on the next plan.

## User interruption

Stop immediately if the user says stop/pause or moves the pointer. Do not resume from the prior batch; wait for a new request and baseline.

