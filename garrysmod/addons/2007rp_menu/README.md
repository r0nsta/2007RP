# 2007RP Unified Q / F4 Menu

A Derma-based replacement menu for the stock Q spawn menu and DarkRP F4 menu.

## Install

Copy the `2007rp_menu` folder into the server's:

```
garrysmod/addons/
```

Restart the server. Make sure clients receive the addon through the same Workshop collection or addon distribution method used by your server.

## Controls

- **Q** — opens on Props while held; closes on release if Q opened it.
- **F4** — toggles the same menu, initially on Jobs.
- After a player clicks a tab, both keys reopen on that last-selected tab.
- Escape closes the menu.

The default key binds are `+menu` for Q and `gm_showspare2` for F4. If your server uses different binds, update the matching bind strings in the client Lua file.

## Included

- **Props:** reads the existing engine and addon spawnlists; displays only Construction Props, Comic Props, Plastic, Basic, Gears, Half-Life 2: Props, Combine, Items and Weapons, and Counter-Strike: Source: Map Props. It does not create a duplicate prop catalogue.
- **Jobs:** reads DarkRP's job/category data and uses DarkRP's normal job command so the server retains authority over job changes.
- **Entities:** lists DarkRP custom entities allowed for the player's current team. Purchase buttons call the entity's normal DarkRP command; DarkRP remains responsible for checking job restrictions, custom checks, price, limits, and purchase hooks.
- **Inventory, Loadout, Casino, Misc:** intentionally empty Coming soon panels.
- **Admin:** shown to engine admins/superadmins. The button opens the installed ULX menu with `ulx menu`; ULX remains responsible for command permissions.

The stock Weapons, Entities, Vehicles, Post Process, Dupes, Saves and Tools tabs are not included in this menu. No global tool definitions are removed or disabled.

## Compatibility and safety

- Requires Garry's Mod.
- Jobs and DarkRP custom entities require DarkRP.
- The Admin integration requires ULX/ULib to be installed for the XGUI menu.
- The client UI only filters what is displayed. DarkRP and ULX continue to enforce all actions server-side.
- This addon does not add server net messages or client-controlled admin actions.
- It does not modify stock Garry's Mod files.

## Important test checklist

Before live use, test on the exact server build and with the actual DarkRP/ULX versions:

1. Fresh join: Q opens Props; F4 opens Jobs.
2. Click another tab, close, then verify both keys reopen that tab.
3. Hold Q and release it; verify the menu closes.
4. Open with F4, tap Q, release Q; verify the F4-opened menu stays open.
5. Verify all nine prop categories and their models; test actual spawning.
6. Verify job categories, admin-only jobs, job changes, votes and custom checks.
7. Verify entity visibility for multiple jobs and server-side purchase denials.
8. Verify regular players cannot see Admin and admins can open ULX XGUI.
9. Verify no stock excluded tabs or Tools tab can be reached through the unified menu.
10. Check client/server console for Lua errors after a Lua refresh and full restart.

This repository does not contain a server configuration, DarkRP installation, ULX installation, or a running GMod test environment. Compatibility with the target server therefore still needs in-game verification.
