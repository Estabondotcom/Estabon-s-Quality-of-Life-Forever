# Testing Estabon's Quality of Life

## Checks performed outside the client

- Parsed every Lua file from the TOC in loading order using TeX Lua.
- Loaded the TOC modules against mocked WoW APIs and exercised login, first-run save, module enabling, profile copying, fishing on/off, loot chat accounting, two kill samples, quest XP, and both resets.
- Checked ZIP integrity and the single top-level addon folder.

## Check in WoW Forever

Enable script errors with `/console scriptErrors 1` for the test session. Begin with a character that has no Estabon's Quality of Life settings.

1. **Setup and profiles.** Choose only a few modules, confirm the selections take effect, and reload. Check a second character gets its own prompt. Switch profiles and copy settings. Confirm modules, gear, and tracker resets stay character-local where specified.
2. **Fishing.** Test a configured pole and one additional piece of gear, including an initial two-hand or off-hand setup. Toggle in and out, try a full bag, and reload while active. Compare effective skill with the client before and after changing gear, adding a lure, or using a relevant buff. Test keyboard, mouse mode toggle, and controller inputs. Confirm successive hardware presses lure, cast, and catch, and that a normal nearby interaction still works. Re-enter combat with the mode active and watch for blocked actions. Compare each audio channel with the splash audible. Exit and check the original settings return.
3. **Loot.** Loot a stack with a known NPC sell price and direct copper/silver. Open a container and sell the results. Verify item counts, cash, and combined value against the log and confirm the sale adds no loot income. Try an uncached item, change filters, and exercise pause, resume, and reset.
4. **Gathering.** Approach an herb, mine, skinnable corpse, and chest. Move the interaction target between them. Test each category toggle and confirm the overlay disappears when the target or its nameplate goes away. Try different glow styles and pulse rates.
5. **XP.** Kill mobs with different XP awards, including an AoE pull. Turn in a quest and compare the totals and estimated kills. Cross a level boundary, pause and resume, and test a max-level or XP-disabled character.
6. **Radials.** Build a wheel with item, spell, macro, equipment, profession, and nested slots. Test keyboard and mouse bindings by opening a wheel, clicking an icon, pressing the binding twice, and clicking outside. Verify an outside click never fires a slot. Test permitted in-combat actions, changes after combat, and collisions with the fishing binding.
7. **Containers.** Loot eligible and locked containers. Verify opening defers during fishing, combat, casting, vendor and bank use, and limited bag space. Confirm disabled categories stay closed and test the loot tracker at the same time.
8. **Macro Maker.** Put ordinary and stat-buff food, multiple water ranks, and unusable consumables in bags. Generate a preset, inspect the selected IDs, and use it. Change the inventory, then edit the macro manually and verify automatic refresh preserves the edited body.
9. **Coexistence.** Repeat binding and event checks with EllesmereUI, WeakAuras, Bagnon, and Details enabled.

## Visual settings and editor checks

- On Fishing, Loot, and XP, pick different fonts and sizes while watching the specimen. Change a swatch, cancel it, and confirm the previous color returns. Set contrasting gradient endpoints and switch between horizontal and vertical directions. Reload and confirm the saved appearance.
- Loot more distinct items than fit in the session window. Scroll in both directions, hover for tooltips, and resize or restyle the window. Pause, resume, and reset while checking visible counts and vendor value.
- Add a wheel action from the browser, click an existing slot, filter the icon gallery, and apply an icon. Move a slot, restore the action's default icon, and remove a slot. Open the actual wheel with its assigned binding to compare the saved slot order and icons.

## Fishing button, skill, and mini-menu checks

- Right-drag the fish button, click it twice, and reload. Confirm the position and size persist and the border changes with fishing mode.
- Compare base and effective skill before and after gear, food, and a lure, then let each temporary bonus expire. Check a mapped zone, a documented exception such as Bay of Storms, and an area missing from the guide.
- Open the radial editor’s Mini menu picker. Bind Character, Guild, Social, Talents, and Legacy on a test wheel. Open each from the bound wheel using mouse and native controller input.
