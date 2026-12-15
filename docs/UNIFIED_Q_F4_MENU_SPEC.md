# Unified Q / F4 Menu — Native SpawnMenu Specification

## Goal

Extend Garry's Mod's existing native SpawnMenu rather than drawing a replacement frame. Preserve the stock SpawnMenu frame, CreationMenu property sheet, Spawnlists browser, category tree, content panel and spawn icons. Add 2007RP's DarkRP tabs to that same native interface.

## Controls

- Q uses the engine's native hold-to-open/release-to-close behaviour.
- On a fresh session, Q opens the native Spawnlists/Props tab.
- F4 is disabled during the current test phase; suppress the legacy DarkRP F4 bind so no second menu appears.
- Q is the only menu-opening key for now; Q reopens the last manually selected tab.
- No duplicate or second Derma frame is created.

## Native interface and Props

- Retain the stock Spawnlists CreationMenu tab and native prop browsing/spawning behaviour.
- Filter the engine and addon spawnlist tables to these categories only:
  - Construction Props
  - Comic Props
  - Builder → Basic
  - Builder → Plastic
  - Builder → Gears
  - Half-Life 2 → Props
  - Half-Life 2 → Combine
  - Half-Life 2 → Items and Weapons
  - Counter-Strike: Source → Map Props
- Remove stock Weapons, Entities, Vehicles, Post Process, Dupes and Saves tabs.
- Preserve the native Tools pane and tool definitions. Filter the CreationMenu tabs separately; do not globally remove tools.
- Do not modify stock Garry's Mod files.

## Added CreationMenu tabs

1. Jobs — DarkRP jobs, including normal become-job and vote commands.
2. Entities — DarkRP custom entities visible to the player's current job; DarkRP remains authoritative.
3. Inventory — empty Coming soon placeholder.
4. Loadout — empty Coming soon placeholder.
5. Casino — empty Coming soon placeholder.
6. Misc — empty Coming soon placeholder.
7. Admin — visible to everyone; disabled and greyed out for non-admins. Authorised admins can open the installed ULX XGUI using `ulx menu`.

## Implementation boundaries

- Register tabs through `spawnmenu.AddCreationTab`.
- Filter existing prop tables rather than rebuilding the prop browser.
- Use the native SpawnMenu and CreationMenu; do not create a parallel DFrame.
- Do not route F4 to the unified menu during the current test phase; suppress the legacy DarkRP F4 bind.
- Persist manual tab selection in a client cookie.
- Keep DarkRP/ULX authoritative for actions and permissions.
- Handle spawnmenu reloads without duplicating tabs/hooks.
- Verify against the actual installed GMod, DarkRP and ULX runtime before production use.

## Acceptance checklist

- [ ] Q opens native SpawnMenu on Props and closes on release.
- [ ] F4 does not open either menu during the Q-only test phase.
- [ ] Manual tab selection is remembered across Q openings.
- [ ] No custom replacement frame or duplicate menu exists.
- [ ] Native prop tree, icons and spawning remain functional.
- [ ] Only the approved nine prop categories appear.
- [ ] Excluded stock CreationMenu tabs are absent and the native Tools pane remains visible.
- [ ] Finger Poser is absent from the native Tools list.
- [ ] Jobs and job-specific Entities function with the installed DarkRP version.
- [ ] Placeholder tabs render.
- [ ] Admin tab is visible to everyone, disabled/greyed out for non-admins, and opens ULX for authorised admins.
- [ ] No stock GMod files are modified.
- [ ] No Lua errors on startup or `spawnmenu_reload`.
