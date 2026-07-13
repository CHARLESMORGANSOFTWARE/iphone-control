# iPhone Control Skill Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build, validate, and install a reusable `iphone-control` Codex skill for reliable low-level iPhone Mirroring control.

**Architecture:** Keep the actionable workflow in a concise `SKILL.md`, detailed gesture/recovery information in two references, and deterministic CoreGraphics execution in a Swift controller behind a cache-aware shell wrapper. The controller resolves an iPhone Mirroring window at action time and works solely from window-local coordinates.

**Tech Stack:** Markdown/YAML, Bash, Swift with AppKit, CoreGraphics, and XCTest-free Swift dry-run integration tests.

## Global Constraints

- Keep `SKILL.md` under 500 lines and use progressive disclosure.
- Do not automate protected categories without action-time confirmation.
- Refuse missing, disconnected, undersized, or ambiguous iPhone Mirroring windows.
- Treat all coordinates as window-local; resolve global coordinates at execution time.
- Use `--dry-run` for parsing and geometry tests; live mutations require explicit authorization.
- Install the validated skill into `${CODEX_HOME:-$HOME/.codex}/skills/iphone-control` and preserve this workspace source.

---

### Task 1: Initialize the skill and define its contract

**Files:**
- Create: `iphone-control/SKILL.md`
- Create: `iphone-control/agents/openai.yaml`
- Create: `iphone-control/references/gesture-recipes.md`
- Create: `iphone-control/references/recovery.md`

**Interfaces:**
- Produces: the discoverable `iphone-control` folder and its workflow/recovery instructions.

- [x] **Step 1: Initialize the skill template**

Run:

```bash
python3 /Users/charlesemorganiv/.codex/skills/.system/skill-creator/scripts/init_skill.py iphone-control --path "/Volumes/EXT/Applications/Ios Control Skill" --resources scripts,references --interface display_name="iPhone Control" --interface short_description="Control a paired iPhone through Mirroring" --interface default_prompt="Use $iphone-control to safely navigate my mirrored iPhone."
```

- [x] **Step 2: Replace the template with the concise execution contract**

Write frontmatter with `name: iphone-control` and a description naming iPhone Mirroring, paired iPhone, touch control, Home Screen, long-press, swipe, and drag triggers. Define inspect-plan-execute-verify, invalidators, Computer Use versus controller selection, and protected-action confirmations.

- [x] **Step 3: Add progressive-disclosure references**

Document recipe-level gestures in `gesture-recipes.md` and observable failures with exact recovery behavior in `recovery.md`.

- [x] **Step 4: Validate metadata**

Run:

```bash
python3 /Users/charlesemorganiv/.codex/skills/.system/skill-creator/scripts/quick_validate.py "iphone-control"
```

Expected: successful validation.

### Task 2: Build the dry-run controller with testable geometry

**Files:**
- Create: `iphone-control/scripts/iphone_control.swift`
- Create: `iphone-control/scripts/iphone-control`
- Create: `iphone-control/tests/test_dry_run.sh`

**Interfaces:**
- Consumes: CLI input `status`, `tap`, `right-click`, `swipe`, `drag`, `folder-drop`, and `shortcut`.
- Produces: an executable whose dry-run output exposes resolved bounds and gesture stages; exit code 0 for valid dry runs and nonzero actionable errors otherwise.

- [x] **Step 1: Write failing dry-run cases**

Create `test_dry_run.sh` that compiles the Swift controller with an injected fixture window and asserts the output stages for `tap 10 20`, a waypoint drag, and a malformed coordinate failure.

- [x] **Step 2: Run the tests to verify they fail before controller implementation**

Run:

```bash
bash iphone-control/tests/test_dry_run.sh
```

Expected: failure because the controller entrypoint does not exist.

- [x] **Step 3: Implement parsing, named timing profiles, and dry-run geometry**

Add Swift argument parsing, `CGPoint` parsing, command validation, local-to-global conversion, named timing profiles, and structured dry-run stages. Permit a `--fixture-window X,Y,W,H` only for dry-run tests.

- [x] **Step 4: Re-run the dry-run cases**

Run:

```bash
bash iphone-control/tests/test_dry_run.sh
```

Expected: all dry-run assertions pass.

### Task 3: Add live window discovery and CoreGraphics execution

**Files:**
- Modify: `iphone-control/scripts/iphone_control.swift`
- Modify: `iphone-control/scripts/iphone-control`
- Modify: `iphone-control/tests/test_dry_run.sh`

**Interfaces:**
- Consumes: `--dry-run`, optional `--fixture-window`, and documented commands.
- Produces: live controller actions using CoreGraphics only after a unique, valid window is resolved.

- [x] **Step 1: Extend the test with status and shortcut commands**

Add assertions that `status --dry-run` reports bounds and that `shortcut home --dry-run` renders `keyDown` then `keyUp` stages.

- [x] **Step 2: Run test to verify it fails**

Run:

```bash
bash iphone-control/tests/test_dry_run.sh
```

Expected: the new status/shortcut assertions fail.

- [x] **Step 3: Implement live discovery and actions**

Use `CGWindowListCopyWindowInfo` to identify on-screen windows owned by `com.apple.ScreenContinuity`; select the unique largest phone-like candidate; make `status` read-only; post CoreGraphics mouse events for taps/right-clicks/swipes/press-hold drags; send Cmd-1/2/3 shortcuts. Fail before posting events if Accessibility trust is missing.

- [x] **Step 4: Re-run all dry-run tests**

Run:

```bash
bash iphone-control/tests/test_dry_run.sh
```

Expected: all tests pass.

### Task 4: Final validation and installation

**Files:**
- Modify: `iphone-control/**`
- Create: `${CODEX_HOME:-$HOME/.codex}/skills/iphone-control/**`

**Interfaces:**
- Produces: an installed, validated personal skill matching the workspace source.

- [x] **Step 1: Run static checks and skill validation**

Run:

```bash
swiftc -typecheck iphone-control/scripts/iphone_control.swift
python3 /Users/charlesemorganiv/.codex/skills/.system/skill-creator/scripts/quick_validate.py iphone-control
bash iphone-control/tests/test_dry_run.sh
```

Expected: each command exits 0.

- [x] **Step 2: Install the exact validated source**

Run:

```bash
mkdir -p "${CODEX_HOME:-$HOME/.codex}/skills"
ditto "iphone-control" "${CODEX_HOME:-$HOME/.codex}/skills/iphone-control"
```

- [x] **Step 3: Validate the installed copy**

Run:

```bash
python3 /Users/charlesemorganiv/.codex/skills/.system/skill-creator/scripts/quick_validate.py "${CODEX_HOME:-$HOME/.codex}/skills/iphone-control"
```

Expected: successful validation.
