# 2007RP Unified Menu (WIP)

This addon is the first implementation slice of the unified Q / F4 menu described in [the project specification](../../../../docs/UNIFIED_Q_F4_MENU_SPEC.md).

## Install

Copy the `2007rp_menu` folder into:

```
garrysmod/addons/
```

The client Lua file is loaded automatically from `lua/autorun/client/`.

## Current status

Implemented in this slice:
- Shared Derma frame and compact tab strip.
- Q hold-to-open / release-to-close input routing.
- F4 toggle input routing (the player's F4 bind must be `gm_showspare2`).
- Last-selected tab persistence using client cookies.
- DarkRP job listing and a Become action when DarkRP is loaded.
- Empty placeholder panels for unfinished sections.

Not implemented yet:
- Stock prop browser integration and the nine-category allowlist.
- DarkRP job-specific entity integration and server-side spawn permission enforcement.
- ULX Admin tab and admin permission checks.
- Full compatibility testing against the server's exact Garry's Mod, DarkRP and ULX versions.

This is an early development build. Test on a local or staging server before using it on a live server.
