# Development

## Source audit and extraction

| Feature | Reference and approach |
| --- | --- |
| Fishing | ForeverFishing `Systems.lua`, `FishingControls.lua`, `FishingInformation.lua`, and `Journal.lua` establish gear, lure, controller, and skill API behavior. GlowingNodes `Core/OneKey.lua` shows when to return control to native Interact. FlareUI `Modules/Fishing.lua` shows a protected binding owner. The module implements these concepts independently and uses no camera control. |
| Loot | PlunderScroll `Core.lua` supplies its MIT localized format matcher. `Tracker.lua`, `Display.lua`, and `SessionWindow.lua` informed the independent implementation. Auctionator and TSM integration is absent. |
| Gathering | GlowingNodes `Core/SoftTarget.lua` and `Core/Glow.lua` demonstrate soft cursor classification and nameplate anchoring. The implementation uses a new overlay and reads only the current soft target. Profession thresholds and categories outside the current cursor classifier remain open. |
| XP | ForeverXPBar `ForeverXPBar.lua` and FlareUI `Modules/XPBar.lua` informed XP events and display. The independent tracker averages 20 recent kill samples and retains quest awards separately. |
| Radial | FlareUI `Modules/RadialMenu.lua` was adapted. The bundled wheel textures were generated from geometric shapes and gradients. A small event and profile adapter replaces its AceEvent and shared UI dependencies. Frame and macro entry points keep their original names for compatibility. The settings page edits the original engine's action schema. |
| Containers | FlareUI `Modules/Bags.lua` supplies the MIT opener pattern and activity checks. ClamPulpFan identifies five clam item IDs. Additional categories rely on the `hasLoot` flag and item names. |
| Macro Maker | MacroMakerForever `Food.lua` demonstrates tooltip-based recovery ranking and character macro updates. The new module uses independent presets and detects user edits before updating. |
| Settings | FlareUI's profile and settings layout served as reference. The addon uses its own sidebar and an account profile plus a character profile. |

## Load order and state

`Core.lua` creates the private namespace and login handler. Each feature file registers a module. `Settings.lua` adds setup and slash command handlers before `PLAYER_LOGIN`. The TOC declares `ForeverQoLDB` as the only SavedVariables root. It holds account settings and per-character feature choices, profiles, gear configuration, and macro ownership data. Loot and XP sessions are in memory.

Loot registers localized item and money chat events and item cache events. XP listens for player XP updates, kill feedback, quest turn-ins, and rested changes. Gathering listens for soft target and nameplate events. Containers and Macro Maker react to bag, cache, and activity events. The fishing mode timer runs only while fishing mode is enabled and active. The fishing overrides use secure buttons and native Interact. The radial engine uses its upstream secure attributes and snippets.

## Compatibility and open questions

No bundled libraries or reference addon installations are required. Namespaced globals reduce collisions, but overrides can still compete for the same key. The native Interact override, radial binding collisions, client security, effective skill modifiers, and the availability of the protected macro action paths require the Forever client. Fishing thresholds come from the Forever Fishing guide in `JournalReferenceData.lua`. The implementation maps guide values to client map IDs, applies documented subzone exceptions, and leaves uncovered water areas unspecified. The guide values have not been independently checked against the server. The provisional SFX setting needs splash testing. The code does not promise isolation between sounds sharing a client mixer channel.

Known gaps also include in-game controller glyph verification, localization of food and container recognition, and profile import/export. Account versus character profile copying covers settings and bindings. First-run module selections and fishing gear remain character-specific.
