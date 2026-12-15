# 2007RP Native Q / F4 Menu Extension

This addon extends Garry's Mod's **existing native SpawnMenu**. It does not create a replacement Derma frame.

## Install

Copy the `2007rp_menu` folder into the server's:

```
garrysmod/addons/
```

Restart the server and distribute the addon to clients using the server's normal Workshop/addon delivery method.

## Controls

- **Q** — uses Garry's Mod's native hold-to-open/release-to-close behaviour. On a fresh session it opens the original Spawnlists/Props tab.
- **F4** — toggles the same native SpawnMenu, initially on Jobs.
- After a tab is manually selected, both keys reopen on the remembered tab.
- There is one native SpawnMenu frame; no second menu is created.

## Native interface

- Retains the stock SpawnMenu frame, CreationMenu property sheet, Spawnlists tab, category tree, content panel and native spawn icons.
- Filters the engine and addon spawnlist tables to the approved categories only: Construction Props, Comic Props, Plastic, Basic, Gears, Half-Life 2: Props, Combine, Items and Weapons, and Counter-Strike: Source: Map Props.
- Removes the stock Weapons, Entities, Vehicles, Post Process, Dupes, Saves and Tools interface from this player-facing menu. Tool definitions are not globally removed.
- Adds Jobs, Entities, Inventory, Loadout, Casino and Misc as native CreationMenu tabs. Admins also receive Admin.
- Hides the native Tools pane so it cannot be opened through this menu.

## Tabs

- **Props:** the original GMod Spawnlists tab and original prop content/spawn behaviour, filtered by category.
- **Jobs:** DarkRP jobs and normal DarkRP job/vote commands.
- **Entities:** DarkRP custom entities available to the player's current job. Purchase commands are sent through DarkRP for server-side validation.
- **Inventory, Loadout, Casino, Misc:** empty Coming soon placeholders.
- **Admin:** opens the installed ULX XGUI menu using `ulx menu`; visible only when the client is recognised as an admin.

## Compatibility and safety

- Requires Garry's Mod and a gamemode that provides the native Sandbox SpawnMenu/CreationMenu APIs.
- Jobs and DarkRP entities require DarkRP.
- Admin integration requires ULX/ULib.
- Client-side filtering is presentation only. DarkRP and ULX remain responsible for server-side permissions and actions.
- No stock Garry's Mod files are modified.
- The addon does not globally disable or remove tool definitions.

## In-game test checklist

1. Fresh join: Q opens the native SpawnMenu on Spawnlists/Props and closes on release.
2. Fresh join: F4 opens that same native menu on Jobs; F4 again closes it.
3. Click Jobs, Props and another custom tab; close and verify both keys reopen the last manually selected tab.
4. Confirm there is only one menu frame and the native Spawnlists tree/icons still work.
5. Confirm only the nine approved prop categories appear and models spawn normally.
6. Test job changes, votes, admin-only jobs and custom checks.
7. Test job-specific entity visibility and server-side purchase denials.
8. Confirm regular players do not see Admin and authorised admins can open ULX.
9. Confirm stock Weapons, Entities, Vehicles, Post Process, Dupes, Saves and Tools interfaces are absent.
10. Check client console after a full restart and after `spawnmenu_reload`.

This repository does not include a running GMod test server or installed DarkRP/ULX runtime. The implementation has been aligned with the public native SpawnMenu/CreationMenu API, but still needs in-game verification on the target server.
