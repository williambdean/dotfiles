# scripts/

macOS automation scripts. Each automation has an AppleScript source file and a shell installer.

## heic-to-png

Automatically converts HEIC files to PNG when dropped into `~/Downloads`. The original HEIC is deleted after successful conversion.

**Files:**
- `heic-to-png.applescript` — source (version controlled)
- `heic-to-png.scpt` — compiled binary (generated, not version controlled)
- `install-heic-to-png.sh` — compiles the script, symlinks it, and attaches the Folder Action

**Requirements:** ImageMagick (`brew install imagemagick`)

**Install:**
```bash
bash scripts/install-heic-to-png.sh
```

This is also called automatically by `setup.sh`.

## memory-hygiene

Memory hygiene for the 16 GB Mac. Chrome is the main consumer, not pi.

```bash
scripts/memory-hygiene.sh setup          # Chrome policy plists (Memory Saver)
scripts/memory-hygiene.sh mem            # RAM/swap/top-consumers snapshot
scripts/memory-hygiene.sh chrome-quit    # free Chrome's memory
scripts/memory-hygiene.sh chrome-restart # quit + relaunch, tabs restored
```

## herdr-gh-repo

Opens the focused Herdr pane's repo on GitHub. Bound to `prefix+g` in
`herdr/config.toml`.

## herdr-focus-state

Status-bar command (`tab_bar_right` in `herdr/config.toml`, every 2s) that
records which pane kind (agent vs plain terminal) was focused last, into
`~/.cache/herdr/last-{agent,terminal}-{pane,tab}`. Outputs nothing.

## herdr-toggle-agent-terminal

Bound to `prefix+T`. Toggles focus between the latest agent pane and the
latest terminal pane, using the state written by `herdr-focus-state`.
`--dry-run` prints the target pane id instead of focusing it.
