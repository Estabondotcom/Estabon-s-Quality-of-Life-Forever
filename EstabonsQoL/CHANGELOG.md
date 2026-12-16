# Changelog

## 0.3.76

- Reduced Easy Mail interaction with Blizzard’s recipient field and mailbox focus handling in Gamepad UI.

## 0.3.75

- Replaced Blizzard dropdowns and the XP reset menu with EQoL-owned menus.

- Added an option to show current and next levels inside the Experience bar.

## 0.3.74

- Replaced the Easy Mail recipient dropdown with an EQoL picker to avoid gamepad UI errors when selecting an alt.

## 0.3.73

- Improved automatic preset updates when bags or item data change. Added per-macro Refresh and Delete buttons.

## 0.3.72

- Added a full-bags sound that follows the fishing splash channel and plays on each inventory-full error. Toggle it or preview it with Test Play under Loot scroll and tracker.

## 0.3.71

- Bag Summary uses direct sort buttons to avoid blocked actions when changing sort order.

- Added /eqol debug to show recent blocked and forbidden addon actions reported by WoW.

- Bag Summary counts the contents of every equipped bag, including the reagent bag and specialty bags.

- Added a Quick Settings checklist for the WoW Forever new-character preset, with keyboard binding conflict review before Save & Reload.

## 0.3.70

- Restored class and reaction colors on unit tooltip names and difficulty colors on level lines.
- Added Reputation mode to the Experience bar with faction standing and progress toward the next rank.

## 0.3.69

- Restored the game’s creature difficulty colors on enemy tooltip level lines.

## 0.3.68

- Easy Mail previews total quantities per item and estimated postage with coin icons, and uses full character names including Forever surnames. Character names stay visible beside their role dropdowns.
- Added Easy Mail for sending profession materials or unbound green-or-better gear and crafting materials to your own characters. Bank mail includes raw fish and skips trophy catches.

- Macro Maker shows preset icons that can be dragged directly onto the action bar. Food and drink icons follow the current macro item.

## 0.3.67

- Added a Bag Summary button to Blizzard bags with item quantities, vendor totals, and sorting by rarity, quantity, or value. Its appearance has a separate section in the Loot tab.

- Added a warning to the Radial Menu tab about changing settings in Gamepad Mode.
- Reapply the fishing and minimap button visibility after entering the world.

## 0.3.66

- Auto Containers skips items that require a key or lockpicking using known item IDs and the bag tooltip.

## 0.3.65

- Auto Containers opens eligible containers while Gamepad UI is active.

## 0.3.64

- Auto Containers can open newly looted containers during an active fishing cast.

## 0.3.63

- Added a prefilled **Default** radial with Character, Talents, Spellbook, Legacy, Collections, Hearthstone, Quest Log, Guild, Professions, and Group Finder. It starts without a keybind.
- Editing Default and clicking **Apply** saves a named custom wheel while preserving the built-in wheel.
- Added a **New Wheel** button and a **Wheel to edit** dropdown. Multiple wheels can be used with separate keybinds.

## 0.3.62

- Added a starter Quick actions radial with nine game panels and a Hearthstone shortcut.

## 0.3.61

### Changes since v0.3.58

- **Character profiles:** Each character starts with a profile named after them. Save named presets in **General → Profiles** and load them on any character as independent copies. Existing Account settings carry over as a shared preset.
- **Auto Containers diagnostics:** Run `/eqol containers debug` to see recent bag scans, reasons the opener waited, and errors around an open attempt.
- **Gamepad UI test:** Run `/eqol containers test` to allow a single eligible container-opening attempt in Gamepad UI and inspect the result in the diagnostics.

## 0.3.59

- Added named character profiles and account-wide shared presets that characters can load as independent copies.

## 0.3.58

### Changes since v0.3.52

- **Automatic containers:** Newly looted clams and other eligible containers open as soon as the catch is collected, including when you catch multiple items at once.
- **Quick Loot compatibility:** Auto Containers waits for EllesmereUI Quick Loot to finish its queued pickups when used alongside WoW Auto Loot.
- **Long fishing sessions:** The opener recovers from missed loot-window close events and makes containers eligible again after a retry cooldown.
- **Fishing skill:** Fishing bonuses from active Well Fed buffs now appear under **Food**.

## 0.3.57

- Read fishing bonuses from active Well Fed buffs and show the amount under Food.

## 0.3.56

- Wait for EllesmereUI Quick Loot to finish queued pickups before opening a newly looted container.

## 0.3.55

- Start opening containers as soon as the last item in a multi-item catch is collected, even if the empty loot window is still visible.

## 0.3.54

- Open newly caught clams and other eligible containers between fishing casts. Recognize known clams while their loot flag is still loading.

## 0.3.53

- Recheck newly looted bags as the loot window closes and item data becomes available, so eligible containers can open with the bags closed.

## 0.3.52

### Changes since v0.3.48

- **Loot feed:** Incoming and existing rows slide together, keeping the spacing steady as queued loot appears.
- **Container opening:** Failed opens retry per bag slot, and the opener advances as soon as a bag update confirms success.
- **XP bar:** Height can be set from 10 to 40 using the slider or manual entry. Existing heights are clamped to this range.
- **Fishing Mode Box:** The Fishing tab has a dedicated appearance section with a live preview.
- **Fishing skill:** The box shows base skill and bonuses from your rod, lure, food, and other gear. Any unexplained bonus is labeled **Unattributed**.

## 0.3.51

- Added a dedicated Fishing Mode Box appearance section with a matching live preview.
- Added a fishing skill breakdown for the rod, lure, food, and other gear.

## 0.3.50

- Limited the XP bar height to 10–40.

## 0.3.49

- Retry containers that do not open on the first attempt and advance sooner when the bag update confirms an open.

## 0.3.48

- Split loot feed and session tracker appearance controls within the Loot tab. Existing appearance settings carry over to both.

## 0.3.47

- Added a custom circular fishing-mode toggle icon.

## 0.3.46

- Added the addon logo to WoW’s AddOns list and the minimap button.

## 0.3.45

- Replaced all five bundled radial textures with original artwork.

## 0.3.44

- Removed loot and XP session persistence and the login/reload session prompt.

## 0.3.43

- Restored per-character loot and XP session recovery on login and reload.
- Added the Reload UI sidebar button and a header notice for settings that signal a reload requirement.

## 0.3.42

- Re-arm automatic lures on expiration and retry failed applications after a short cooldown.

## 0.3.41

- Restored version 0.3.30 behavior and retained the vendor-value deduction for opened inventory containers.

## 0.3.30

- Extended cursor anchoring and scale adjustments to standard Blizzard hover tooltips for items, spells, buffs, UI controls, and units. Item comparisons keep their relative position.

## 0.3.29

- Added a native tooltip scale preview in the Adjustments section.
- Renamed the installed addon folder to `EstabonsQoL`. See the README for the saved-settings migration.

## 0.3.28

- Simplified unit tooltip settings to cursor anchoring and scaling of the original Blizzard tooltip.

## 0.3.27

- Rebranded the addon as Estabon's Quality of Life. Added `/eqol` while keeping the existing installation and settings identifiers.

## 0.3.26

- Added optional unit tooltips with cursor anchoring, offsets, appearance settings, and configurable information.

## 0.3.25

- Loot entries keep their own frames and glide from their current position when a new pickup moves the feed.

## 0.3.24

- XP resets now resume paused tracking and use the current player XP as the baseline.

## 0.3.23

- Slowed the loot feed's row shifts and spaced out queued pickups to make bursts easier to follow.

## 0.3.22

- Added a movable minimap button that opens ForeverQoL settings. General includes a show/hide toggle.

## 0.3.21

- Added an optional soft detection ding for herbs, ore, and treasure chests, with a separate toggle for each.

## 0.3.20

- Added an XP-bar right-click menu for resetting the hourly rate, kills, quests, or all XP statistics.

## 0.3.19

- Increased loot-feed drift and slide speeds by 50%.

## 0.3.18

- Centered each complete loot-feed entry. Animated pickups enter in a queue, with smooth movement for entries already on screen.

## 0.3.17

- Added a thin vertical divider between an item’s quantity and its vendor value in the loot feed.

## 0.3.16

- Moved loot-feed vendor values beside item names and quantities, with space reserved for the price when a name is long.

## 0.3.15

- Increased loot-feed drift speed and lengthened both fades.
- Grouped loot settings into Feed, Session Tracker, and Shared Appearance sections.

## 0.3.14

- Restyled settings and the fishing popup with a dark teal theme.
- Added eased loot fade-in and fade-out with gentle upward movement.

## 0.3.13

- Replaced loot rarity checkboxes with a Poor-through-Legendary minimum rarity menu.

## 0.3.12

- Anchored loot-scroll item and coin icons to the same rows as their text. Both the loot scroll and tracker now use the game’s rarity colors for item names.

## 0.3.11

- Added an in-game Help tab, bounded numeric fields beside every slider, and individual loot rarity checkboxes.

## 0.3.10

- Moved the loot list directly under the totals and added an adjustable divider.

## 0.3.9

- Restored selected herb and mining node glows and their individual settings. All glow targets must be world objects, so lootable and skinnable corpses stay dark.

## 0.3.8

- Limited gathering glows to recognized treasure chest objects. Corpse and other node glows are disabled.

## 0.3.7

- Added built-in WoW coin textures as a fallback when the client formatter returns plain text. Loot-scroll currency lines show the amount alone.

## 0.3.6

- Radial bindings now toggle the wheel. Click a slot to choose it, or click outside to dismiss it.
- Loot names display without brackets, and feed icons follow the configured font size.

## 0.3.5

- Replaced the gathering marker with a layered glow, rotating ring and rays, and a fading light beam. The gathering settings preview uses the same effect.

## 0.3.4

- Loot totals, item values, and hourly rates now use gold, silver, and copper. The display uses native coin icons where available.

## 0.3.3

- Added press-to-record keyboard and mouse bindings for radial menus and fishing.
- Replaced the separate radial controller field with a dedicated fishing controller recorder. Existing fishing gamepad bindings move to the new field.

## 0.3.2

- Added drag-and-drop fishing pole and return weapon slots. Updated the gear swap to use the client equipment API and restore the main hand before the off hand.

## 0.3.1

- Added a configurable fishing-only key for applying lures, casting, and catching.

## 0.3.0

- Added a movable fish icon that toggles fishing mode.
- Added alternate reads for base fishing skill and the client’s aggregate bonus, plus guide thresholds for covered areas.
- Added a Mini menu action picker for the radial editor.

## 0.2.0

- Replaced appearance text fields with color swatches, live gradients, font specimens, and sliders.
- Added a scrollable item breakdown directly to the loot session window.
- Rebuilt radial editing around a clickable wheel preview, a searchable action browser, and a per-slot icon gallery.

## 0.1.0

- Added per-character setup, module toggles, character and account settings profiles, and shared frame controls.
- Added initial fishing, vendor-only loot tracking, gathering highlights, XP tracking, secure radial menus, automatic containers, and Macro Maker.
- Added independent loot and XP session controls and a combined reset.
- Parsed every TOC Lua file and exercised shared and module behavior with mocked client APIs.
