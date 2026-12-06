# Hyprland Floating Mode (`lua:floating`)

Custom Hyprland 0.57+ Lua workspace layout that combines free-floating window management, Windows 11-style drag & keyboard snapping, and Dwindle-style directional split navigation/rearrangement.

---

## Architecture & Files

| File | Responsibility |
| --- | --- |
| `conf/floating_layout.lua` | Registers the native `lua:floating` layout, auto-floats/retiles windows when entering/leaving floating workspaces, remembers per-app & per-window sizes, manages minimization (`special:minimized`), and persists state across reloads. |
| `conf/floating_snap.lua` | Drag-to-snap engine, Top Snap Layouts bar, Snap Assist & smart auto-split, border-respecting floating maximize, `Super+J`/`Super+K` split controls, and Dwindle-style directional focus (`focus_in_direction`) & split movement (`move_in_direction`). |
| `conf/keymaps.lua` | Binds layout toggling (`lua:floating` ↔ `scrolling`), directional focus/move, keyboard snapping, maximize/restore, minimize, and split controls. |
| `~/.config/quickshell/overlays/SnapOverlay.qml` | Visual snap preview, Top Snap Layouts bar (6 layouts), and Snap Assist picker over IPC (`quickshell ipc call snap ...`). |
| `~/.local/state/quickshell/hypr_floating_state.lua` | Persistent runtime state (floating workspaces, auto-floated windows, remembered floating sizes, snapped slots, maximized windows, minimized stack). |

---

## Keybindings

### Layout & Window State
| Shortcut | Action |
| --- | --- |
| `Super + M` / `Super + Shift + M` | Toggle active workspace between **Floating** (`lua:floating`) and **Scrolling** (`scrolling`). |
| `Super + F` | Toggle border- & gap-respecting **Maximize** in `lua:floating` (restores original floating geometry when toggled off). |
| `Super + Ctrl + F` | Explicitly unmaximize / restore floating window. |
| `Super + Shift + F` | Toggle true fullscreen (hides bar & borders). |
| `Super + H` | Minimize active window to `special:minimized`. |
| `Super + Shift + H` | Restore most recently minimized window to the active workspace. |
| `Super + V` | Toggle float, resize to `600×400`, and center window. |
| `Super + =` / `Super + -` | Grow / shrink active window width (repeatable). |
| `Super + Tab` / `Super + Shift + Tab` | Open visual Window Switcher (also restores minimized windows). |

### Dwindle-Style Navigation & Split Movement (`lua:floating`)
| Shortcut | Action |
| --- | --- |
| `Super + ← / → / ↑ / ↓` | **Focus** the adjacent split pane or floating window in that direction and raise it to the top. Ties on asymmetric splits (e.g. `Left 50%` → `Top-Right` vs `Bottom-Right`) pick the most recently focused pane. Falls back to cross-monitor focus at workspace edges. |
| `Super + Shift + ← / → / ↑ / ↓` | **Move / Swap** windows Dwindle-style across splits (details below). |
| `Super + J` | **Toggle split orientation**: flips Left/Right ↔ Top/Bottom (or column ↔ row in corners). If unsnapped, splits the active window Left and the next window Right. |
| `Super + K` | **Swap split panes** with the complementary partner (or mirrors to the opposite side if alone; swaps geometries if unsnapped). |

### Windows 11-Style Keyboard Snapping (`lua:floating`)
| Shortcut | Action |
| --- | --- |
| `Super + Ctrl + ←` | Snap Left (fills remaining open space if another split exists, e.g. Left 67% beside Right 33%). From Right half → unsnaps. Repeated presses cycle widths (`50% → 67% → 33% → 50%`). |
| `Super + Ctrl + →` | Snap Right (fills remaining open space if available). From Left half → unsnaps. Repeated presses cycle `50% → 33% → 50%`. |
| `Super + Ctrl + ↑` | From Left/Right half → Top-Left / Top-Right quarter. From Bottom-Left/Right → expands back to Left/Right half. From Bottom half → unsnaps. Otherwise → Maximize. |
| `Super + Ctrl + ↓` | From Maximize → restore. From Top-Left/Right → expands back to Left/Right half. From Left/Right half → Bottom-Left / Bottom-Right quarter. From Bottom/Bottom-corner → unsnaps. Otherwise → Bottom half. |

---

## Dwindle-Style Split Movement (`Super + Shift + Arrows`)

When splits exist on a `lua:floating` workspace, `Super + Shift + Arrow` behaves like a hybrid of Hyprland's Dwindle `swapwindow` and `movewindow`:

1. **Direct Adjacent Swap**
   If a snapped pane lies in the pressed direction, the active window and that neighbor swap slots directly while keeping focus on the active window. Works across `50/50`, `67/33`, `3 Columns`, `50 / 25+25`, and `2×2` grids.

2. **2-Pane Split Morphing**
   Pressing `↑` or `↓` in a `Left / Right` split converts it into a `Top / Bottom` split (putting the active window on the chosen side). Pressing `←` or `→` in a `Top / Bottom` split converts it back into `Left / Right`.

3. **3-Pane Split Morphing**
   Pressing toward an outer edge with no neighbor promotes the active window to that full half and stacks the other two panes cleanly into the opposite quarters:

   ```text
   Active = A (Left 50%), press Super+Shift+Up:

   +-------+-------+              +---------------+
   |       |   B   |              |       A       |
   |   A   +-------+   =======>   +-------+-------+
   |       |   C   |              |   B   |   C   |
   +-------+-------+              +-------+-------+
   ```

   Moving a corner window into an empty adjacent corner also expands any lone sibling corner in the vacated half to close gaps automatically.

4. **Joining Existing Splits from a Free-Floating Window**
   When the workspace already has snapped panes and the active window is free-floating (or maximized), pressing `Super + Shift + Arrow`:
   - Snaps into the open half/quarter on that side if space is free, **or**
   - Splits the occupied half into two quarters (turning a 2-pane split into a 3-pane split, or a 3-pane split into a `2×2` grid).

5. **Pure Floating Workspace (No Splits)**
   If no windows are snapped on the workspace, `Super + Shift + Arrow` swaps positions with the floating window in that direction.

---

## Drag-to-Snap, Snap Layouts & Auto-Split

Dragging a window (`Super + LMB` or via titlebar) on a `lua:floating` workspace activates the snap engine:

- **Top Snap Layouts Bar**: Drag near the top center of the monitor to open 6 layout presets:
  1. `50 / 50 Split`
  2. `67 / 33 Focus`
  3. `50 / 25+25 Split`
  4. `3 Columns`
  5. `2×2 Grid`
  6. `Top / Bottom Stack`
- **Edge & Corner Zones**: Drag to the left/right middle edges for side splits (smartly filling remaining space when another window is already snapped), to screen corners for `2×2` quarters, to the top edge to maximize, or to the bottom edge for horizontal splits. Shared inner edges between adjacent monitors are suppressed so cross-monitor dragging stays smooth.
- **Corner Sharing**: Snapping a window into a corner occupied by a half-split automatically shrinks the existing half-split window into the sibling quarter.
- **Smart Auto-Split & Snap Assist**:
  - If exactly **one** other unsnapped window exists when snapping a half-split (or filling the last remaining pane), it automatically tiles into the complementary slot.
  - If multiple unsnapped windows exist, the Quickshell **Snap Assist** picker opens in the empty pane.
  - Small utility dialogs and pinned/PiP windows are excluded from Snap Assist and auto-splitting.
- **Slot Swap on Drop**: Dragging one snapped window directly onto another snapped window's slot swaps their positions.
- **Unsnap-on-Drag**: Dragging a snapped or maximized window away restores its pre-snap floating size anchored proportionally under the cursor.
- **Auto-Commit on Dwell**: Holding a dragged window still over a snap preview commits it automatically after `floatSnapAutoCommitMs` (default `1500 ms`, `0` to disable).

---

## Window Lifecycle, Size Memory & Persistence

- **Entering `lua:floating`**: All tiled windows on the workspace auto-float into cascaded boxes (or their remembered size).
- **Leaving `lua:floating`**: Only windows that were auto-floated by `lua:floating` are retiled; manually floating windows (dialogs, PiP, etc.) stay floating.
- **Manual Un-Float Respected**: If you explicitly un-float a window on a `lua:floating` workspace, it is tracked as manually tiled and will not be forced back to floating.
- **Per-App & Per-Window Size Memory**: Manually resizing, retiling, or closing a floating window saves its dimensions (`w × h`) in `~/.local/state/quickshell/hypr_floating_state.lua`, restoring them the next time that window or app floats.
- **Reload Survival**: Workspace layout assignments, snapped slots, maximized geometry, and remembered sizes survive `hyprctl reload` and Quickshell restarts, and re-align automatically to your Hyprland `general.gaps_out`, `general.gaps_in`, `general.border_size`, and bar reserved area.

---

## Making `lua:floating` the Default for All Workspaces

Currently `general.layout` is set to `"dwindle"` in both `conf/decorations.lua` and `conf/dshell-overrides.lua` (which is loaded last by `hyprland.lua`). To default every new workspace to floating mode:

1. In `conf/decorations.lua`, set `layout = "lua:floating"`.
2. In `conf/dshell-overrides.lua` (or via Quickshell Settings → Layout), set `layout = "lua:floating"`.
3. Reload Hyprland (`hyprctl reload`).

---

## Settings & `layoutmsg` Commands

### Quickshell Settings (`~/.config/quickshell/settings.json`)
Snap behavior is initialized from `settings.json` and can be updated live via Quickshell SettingsCenter (`floating_layout.configure_snap(opts)`):

| Key | Default | Description |
| --- | --- | --- |
| `floatSnapEnabled` | `true` | Enable/disable drag-to-snap watcher. |
| `floatSnapTopBar` | `true` | Show the 6-preset Top Snap Layouts bar when dragging to top center. |
| `floatSnapDirectional` | `true` | Enable corner quarter zones and bottom-edge snapping. |
| `floatSnapAssist` | `true` | Enable smart auto-split and Snap Assist picker after snapping. |
| `floatSnapUnsnapOnDrag` | `true` | Restore pre-snap window size when dragging out of a snap slot. |
| `floatSnapSideMode` | `"halves"` | Default side snap width: `"halves"`, `"thirds"` (67/33), or `"columns"` (33/33/33). |
| `floatSnapTopAction` | `"layouts"` | Top edge behavior: `"layouts"`, `"maximize"`, or `"top_half"`. |
| `floatSnapEdgeThreshold` | `24` | Edge hot-zone depth in pixels (`8–80`). |
| `floatSnapGap` | `8` | Fallback snap gap in pixels when Hyprland `gaps_in` is `0` (`0–32`). |
| `floatSnapAutoCommitMs` | `1500` | Dwell auto-snap delay in ms (`0` disables dwell auto-commit). |

### Hyprland `layoutmsg` Dispatchers
You can invoke `lua:floating` actions directly with `hyprctl dispatch layoutmsg <cmd>`:

- `cascade` — Cascade all floating windows on the active workspace.
- `floatall` / `tileall` — Float or retile all windows on the active workspace.
- `center` — Center the active window.
- `togglesplit` / `swapsplit` — Same as `Super + J` / `Super + K`.
- `snap <zone>` — Snap active window (`left`, `right`, `top`, `bottom`, `tl`, `tr`, `bl`, `br`, `max`, `left23`, `right13`, `col1`, `col2`, `col3`, `unsnap`).
- `move <l|r|u|d>` — Dwindle-style directional move/swap.
- `focus <l|r|u|d>` — Dwindle-style directional focus.
