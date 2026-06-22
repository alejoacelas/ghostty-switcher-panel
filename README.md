# GhosttySwitcherPanel

A small macOS agent app that shows a translucent overlay listing open Ghostty windows by title and focuses the selected one.

The intended shortcut behavior is:

- If Ghostty is frontmost: keep native `Cmd+\`` window cycling.
- Otherwise: Karabiner maps `Cmd+\`` to `F18`, and this app listens for `F18`.

## Why this shape

`Cmd+\`` is already owned by macOS for window cycling. Fighting that directly from the app is unreliable. The clean version is to let Karabiner decide when to preserve native behavior and when to invoke the switcher.

The app uses the Accessibility API directly, not AppleScript, so it only needs Accessibility permission.

## Build

```bash
./build.sh
open build/GhosttySwitcherPanel.app
```

## Accessibility

On first launch macOS should prompt for Accessibility access. Grant it for `GhosttySwitcherPanel`.

Notes:

- The build script ad-hoc signs the app bundle to avoid the worst unsigned-app behavior.
- Rebuilding can still cause macOS to treat it as changed. If the switcher stops seeing Ghostty windows, remove and re-add it in System Settings > Privacy & Security > Accessibility.
- Keeping the app at a stable path helps.

## Karabiner

Import [karabiner/ghostty-switcher-panel.json](/Users/alejo/code/tries/2026-04-03-ghostty-switcher-panel/karabiner/ghostty-switcher-panel.json) into Karabiner-Elements.

That rule does this:

- When Ghostty is frontmost, `Cmd+\`` passes through untouched.
- Otherwise, `Cmd+\`` becomes `F18`.

## Controls

- `Up` / `Down`: move selection
- `j` / `k`: move selection
- `Enter` / `Space`: focus selected Ghostty window
- `Esc`: dismiss
- click row: focus selected Ghostty window
