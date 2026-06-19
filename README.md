# Personal Dictionary Plugin for DankMaterialShell

A text expander plugin for the [DankMaterialShell](https://danklinux.com) (DMS) launcher. Define shortcuts for frequently used text — email addresses, code snippets, templates, and more — then instantly retrieve or paste them from the launcher.

## Features

- **Launcher Search** — Matches your query against shortcut names and expanded text values.
- **Clipboard History Search** — Optionally search your DMS clipboard history alongside dictionary entries.
- **Flexible Actions** — Choose what happens when you select a result:
  - **Copy to clipboard** — Copies the expanded text via `dms cl copy` (falls back to `wl-copy`).
  - **Paste only** — Types the text directly into the focused window using `wtype`, without touching your clipboard.
- **Direct Paste Shortcut** — Press `Shift+Enter` on any result to paste it immediately, even when set to copy-only mode.

## Screenshots

**Launcher search** — type a shortcut to instantly find and copy/paste the expanded text:

![Launcher search showing Personal Dictionary results](screenshot2.png)

**Plugin settings** — configure trigger, action mode, clipboard search, and manage entries:

![Personal Dictionary plugin settings panel](screenshot1.png)

## Requirements

- **DankMaterialShell** `>= 1.4.0`

### Optional Dependencies

These are only needed if you use the paste / direct-type features:

| Package | Purpose | Install |
|---|---|---|
| [`wtype`](https://github.com/atx/wtype) | Required for **Paste only** mode and `Shift+Enter` direct paste | `sudo pacman -S wtype` (Arch) |
| [`wl-clipboard`](https://github.com/bugaevc/wl-clipboard) | Fallback clipboard provider when DMS clipboard is unavailable | `sudo pacman -S wl-clipboard` (Arch) |

> **Note:** If you only use the **Copy to clipboard** action mode, no optional dependencies are needed — the plugin uses the built-in `dms cl copy` command.

## Installation & Setup

1. Place the `Personal Dictionary` folder into:
   ```bash
   ~/.config/DankMaterialShell/plugins/Personal Dictionary/
   ```
2. Reload DMS or run:
   ```bash
   dms restart
   ```
3. Open **DMS Settings** → **Plugins** → **Personal Dictionary** to enable the plugin.

## Configuration

All settings are accessible from **DMS Settings** → **Plugins** → **Personal Dictionary**:

| Setting | Description | Default |
|---|---|---|
| **Trigger** | Prefix to activate the plugin in the launcher. Leave empty to always show results. | *(empty)* |
| **Action on Select** | What happens when you pick a result: *Copy* or *Paste only*. | Copy |
| **Show Clipboard Results** | Include DMS clipboard history in search results. | Enabled |

## Usage

1. Open the launcher (`Ctrl+Space` or click the launcher button).
2. Type a saved shortcut (e.g. `gg`) or any text to search.
3. Press `Enter` to copy/paste based on your action mode.
4. Press `Shift+Enter` to paste directly, regardless of action mode.
