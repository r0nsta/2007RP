# Unified Q / F4 Menu — Design Specification

## Goal

Replace the separate player-facing Q spawn menu and DarkRP F4 menu with one 2007RP interface inspired by the original Garry's Mod spawn menu. The same menu is opened by both keys, with input-specific opening behaviour and one shared remembered tab.

This document defines the first implementation slice. It is intentionally a specification, not a claim that the menu is already implemented.

## Core interaction

- **Q:** open while held; close when released. First-ever/default tab: **Props**.
- **F4:** toggle the menu open/closed. First-ever/default tab: **Jobs**.
- **Shared tab memory:** once a player has selected a tab, opening with either key returns to that last selected tab. The initial defaults above apply only before a tab has been selected.
- Switching between Q and F4 must not create duplicate frames.
- Releasing Q closes the menu only when it was opened by Q. It must not close a menu that has since been toggled/pinned open with F4.
- Escape closes the menu. Clicking a tab changes the remembered tab.
- Opening/closing must preserve normal gameplay input and cursor behaviour.

## Visual direction

- Keep the familiar, utilitarian Garry's Mod spawn-menu layout: dark neutral panels, compact tab strip, scrollable content, square/low-radius controls, restrained orange selection/highlight colour.
- Avoid a modern full-screen dashboard aesthetic. The menu should feel native to the original Q menu.
- Use one shared frame and content region. Tabs should be clear and compact; content should adapt to the available screen size.
- Use the same visual language for Jobs, Entities, Inventory, Loadout, Casino, Misc and Admin.

## Player tabs and content

Tabs, in order:

1. **Props** — filtered original spawn-menu prop categories. Keep only:
   - Construction Props
   - Comic Props
   - Plastic
   - Basic
   - Gears
   - Half-Life 2: Props
   - Combine
   - Items and Weapons
   - Counter-Strike: Source: Map Props

   Preserve the existing category contents and spawn behaviour. Do not create replacement prop lists if the stock spawnmenu already exposes the categories.

2. **Jobs** — DarkRP jobs, with the normal job information and a working become-job action. This is the F4 initial tab.

3. **Entities** — DarkRP entities relevant to the player's current job. Filter server-side/authoritatively where possible; never rely on client-side hiding as permission enforcement.

4. **Inventory** — intentionally empty placeholder. Show a subtle “Coming soon” state; do not invent inventory functionality.

5. **Loadout** — intentionally empty placeholder. Show a subtle “Coming soon” state.

6. **Casino** — intentionally empty placeholder. Show a subtle “Coming soon” state.

7. **Misc** — intentionally empty placeholder. Show a subtle “Coming soon” state.

### Player exclusions

Do not expose these stock Q-menu tabs:
- Weapons
- Entities
- Vehicles
- Post Process
- Dupes
- Saves

The stock **Tools** tab should not be exposed. The following tools must not be available through this menu:
- Axis, Ball Socket, Elastic, Hydraulic, Motor, Muscle, Pulley, Rope, Slider, Winch
- Balloons, Duplicator, Dynamite, Emitter, Hoverball, Lamps, Light, Thruster, Wheel
- Eye Poser, Finger Poser, Face Poser, Inflator, Camera, Paint, Trails

Do not globally break tool functionality or remove tools from the server unless that is a separate gameplay decision; this specification concerns availability in the unified menu for regular players.

## Admin view

- Admins receive the same shared menu and player tabs, plus an **Admin** tab.
- Do not expose the stock Weapons, Entities, Vehicles, Post Process, Dupes or Saves tabs to admins either.
- Do not expose the stock Tools tab to admins through this menu.
- Admin tab is the integration point for ULX UI.
- Detect admin access using the server's authoritative permission system / ULX or DarkRP user-group APIs. Do not trust a client-provided boolean.
- Non-admins must not be able to open or invoke Admin actions by manipulating client UI or net messages.
- Integrate with the installed ULX version's supported client UI/API rather than recreating ULX commands. If ULX is absent, show a graceful unavailable state and keep the rest of the menu working.

## Implementation boundaries

- Build one Derma-based client menu frame and one tab registry; avoid maintaining separate Q and F4 menu implementations.
- Keep menu state (last tab, open source, Q-held state) in a small client-side controller.
- Resolve jobs and job-specific entities through existing DarkRP APIs already present in the project. Do not duplicate job/entity definitions.
- Keep server-authoritative permission checks for entity spawning and admin actions.
- Avoid editing stock Garry's Mod files. Hook/bind into the game's existing menu entry points and hide/replace the stock menu only for this addon.
- Clean up hooks, panels and timers on reload; avoid duplicate hooks or duplicate frames.
- Handle missing DarkRP/ULX dependencies without Lua errors.
- Keep the first pass focused on the menu shell, navigation, input behaviour and Props/Jobs integration. Placeholder tabs remain empty.

## Acceptance checklist

- [ ] Q opens the unified menu on Props on a fresh session.
- [ ] Holding Q keeps it open; releasing Q closes it.
- [ ] F4 opens the same menu on Jobs on a fresh session and toggles it closed.
- [ ] After selecting any tab, either key reopens on that last selected tab.
- [ ] Q release does not close a menu opened/toggled by F4.
- [ ] Only the approved prop categories appear.
- [ ] The excluded stock tabs and Tools tab are absent for regular players and admins.
- [ ] Jobs list and become-job action work with the installed DarkRP version.
- [ ] Entities are limited to the player's permitted/current-job entities.
- [ ] Inventory, Loadout, Casino and Misc render as empty placeholders.
- [ ] Admin tab is visible only to authorized admins and connects to ULX when available.
- [ ] No duplicate panels/hooks after Lua refresh; no errors when optional dependencies are absent.

## Suggested implementation order

1. Inspect the actual addon/server structure and installed DarkRP/ULX versions.
2. Implement the shared Derma frame, tab registry, styling and persistent last-tab state.
3. Implement Q hold/release and F4 toggle routing.
4. Integrate the stock prop category data with the allowlist above.
5. Integrate DarkRP Jobs and job-specific Entities.
6. Add empty placeholder tabs.
7. Add permission-gated ULX Admin integration.
8. Test key edge cases and permissions on a local server before merging.
