# Estabon's Quality of Life

Estabon's Quality of Life is a standalone quality-of-life addon for World of Warcraft: Forever. This is a development build for interface 16001 and the Forever client game type.

## Profiles

Each character starts with a profile named after them. In **General → Profiles**, save your current settings under a new shared name, then use **Load shared profile** on any character to load a local copy. Switch back to your character’s profile to return to their original settings. Existing Account settings are available as the **Account** preset when they contain saved settings.

## Installation

1. Extract the ZIP into the Forever client's `Interface/AddOns` directory. The result should be `Interface/AddOns/EstabonsQoL/EstabonsQoL.toc`.
2. Enable **Estabon's Quality of Life** on the character selection screen and log in.
3. Choose the modules for that character and click **Save my choices**. Open `/eqol` any time to adjust them. The original `/fqol` command also works.

### Upgrading from ForeverQoL

Close WoW before upgrading. To keep your settings, copy
`WTF/Account/<account>/SavedVariables/ForeverQoL.lua` to
`WTF/Account/<account>/SavedVariables/EstabonsQoL.lua`. Move the old
`Interface/AddOns/ForeverQoL` folder out of AddOns and extract the new ZIP.
The internal settings variable remains `ForeverQoLDB`, so the copied file works as-is.

## Basic use

- **Fishing** includes a fish button. Left-click to toggle fishing mode and right-drag to move the button. The Fishing page controls its visibility, size, mode key, and per-character loadout. Drag your fishing pole and return weapons into the item slots. Empty return slots use your previously equipped weapons. Additional fishing gear can still be entered as slot and item ID pairs. On the Fishing page, click **Apply Lure / Cast / Catch** to record a keyboard or mouse binding, or **Fishing controller button** to record a controller button. Both work in fishing mode. Clear either binding to use WoW’s **Interact** key for that input type.
- **Loot** shows a scrolling item and coin feed, plus a session panel. The session window lists item icons, quantities, and NPC vendor value. Scroll through the list or hover an item for its tooltip.
- **Gathering** highlights selected herbs, ore, and recognized treasure chests when the client exposes a usable nameplate. The glow has an optional beam and adjustable color, height, and intensity.
- **Experience** shows current and rested XP and session estimates. Pause, resume, and reset on the Experience page. The settings sidebar includes a Reload UI button.
- **Radial menus** have a visual editor. Choose a wheel, click a slot or **Add slot**, browse or filter actions from your character, and use **Choose icon** to override a slot’s icon. Use **Mini menu** in the editor to add Character, Social, Guild, Talents, Legacy, and the other available menus. The preview edits the wheel without casting or using anything. Click the **Keyboard / mouse binding** control and press the key or mouse button to record it. Press the binding to open the wheel, then click a slot. A second press or a click outside dismisses the wheel.
- **Automatic containers** opens eligible items one at a time when the game exposes the loot flag and the configured category is enabled.
- **Hover tooltips** lets you move standard Blizzard hover tooltips to the cursor and change their scale, including tooltips for units, items, spells, buffs, and UI controls.
- **Macro Maker** creates editable character macros. Unedited presets can update as bags change. Food and water selection uses English item tooltip text in this build.

Use **Unlock movable frames** on the General page to drag the fishing, loot, and XP frames. Appearance settings use sliders, font samples, swatches, and live previews. Background and XP fill gradients have separate endpoint colors. Press Enter to save text fields such as bindings.

## Current limitations

The fishing HUD displays base skill plus the total modifier reported by the client. Minimum and no-escape thresholds come from the supplied Forever Fishing guide. The HUD labels them as guide values and shows unavailable when the guide has no matching area. SFX is the provisional preserved channel. Other effects on the same channel can remain audible. The client must confirm the audio channel, gear behavior, secure input, and addon compatibility.

Container name classification uses English item names outside the explicit clam list. Native Gamepad UI pauses automated opening, as it does in the reference implementation. Profile import/export is pending. See TESTING.md for the in-game acceptance checks.
