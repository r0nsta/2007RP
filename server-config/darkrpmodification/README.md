# 2007RP DarkRP Modification configuration overlay

These are configuration overrides for the upstream [FPtje/darkrpmodification](https://github.com/FPtje/darkrpmodification) addon.

## Install
Copy the contents of this folder into the existing `garrysmod/addons/darkrpmodification/` installation, preserving the paths. These are full replacement configuration files, not a standalone copy of DarkRP or DarkRP Modification.

Upstream source used: `master` at the time this overlay was prepared.

## Important notes
- `norespawn = false` with `instantjob = true` makes job changes respawn players immediately.
- `chiefjailpos = false` disables the Chief's jail-position command. Admin-only jail-position management is not provided by this setting and requires a separate permission-controlled implementation.
- Shipment definitions remain enabled; shipment anti-spam and spawn delays are left at upstream defaults.
- `voiceradius` remains enabled; local voice distances are increased to 650 units, and yell distance to 750.
- `maxvehicles = 0` prevents vehicle ownership by setting the ownership limit to zero.
- Hunger, sleep, player scaling, F1 and hitman menu modules are disabled in `disabled_defaults.lua`.
- Test on a staging server before deploying to a live server.
