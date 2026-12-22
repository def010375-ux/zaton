# Zaton Mobile Exploration — Port Status

This branch is reserved for a separate, non-combat mobile edition. The original `main` branch is preserved.

## Goal
Prepare Android and mobile-browser editions focused on exploration, story, dialogue, environmental interaction, and atmosphere. The mobile edition must not expose firearms, shooting, weapon handling, hostile encounters, or combat progression.

## Repository audit (2026-12-22)
- Godot project: 4.7.
- Project files are at repository root; the earlier imported-source folder path is not the active layout.
- Main scene: `res://welcome.tscn`; it changes to `res://main.tscn`.
- `main.tscn` loads `launch.gd`, which loads `main.gd`.
- `main.gd` preloads player, creature, weapon/arms, combat effects, and combat-driven story modules.
- `world.gd` inherits `geo.gd` and procedurally assembles the station, streets, yards, buildings, gardens, port, and river environments.
- `world.gd` is not currently a standalone environment package: its setup and update methods reach through `world.game`, `station.populate` mounts game-dependent station behavior, and water/port systems refer to ferry, stage, elapsed time, and game sound.
- The project uses a 1920x1080 design viewport and `canvas_items` stretch mode.
- Rendering defaults to Forward+, with the Mobile renderer configured as an alternative.
- Project uses Jolt Physics and custom shader globals.
- Source import contains approximately 1,845 files (including scenes, scripts, assets, and audio).
- `export_presets.cfg` contains a Windows Desktop preset. Android and Web presets are not configured/verified.
- GitHub Pages currently publishes the repository site; it is not yet a Godot Web export.

## Architecture decision
A separate exploration runtime is required. It must not route through `welcome.gd -> main.tscn -> launch.gd -> main.gd`, and must not instantiate `player.gd`, `creature.gd`, weapon/arms, or combat effects.

Before reusing `world.gd`, environment construction must be decoupled from the original game context. The detailed implementation plan and acceptance criteria are in [MOBILE-EXPLORATION-ARCHITECTURE.md](MOBILE-EXPLORATION-ARCHITECTURE.md).

## Implemented in this branch
- Added `mobile_exploration.tscn` and an independent `mobile_exploration.gd` controller.
- Added first-person walking, keyboard fallback, touch joystick, touch camera look, safe inspection prompts, pause menu, language toggle, and mobile-only graphics settings.
- Added a separate `mobile_world.gd` builder. It does not load the original full `world.gd` controller.
- Reused original station, pump-gallery, passage, ascent, street, garden, and housing geometry/collision.
- Opened the non-combat exploration route through the station, gallery and stair ascent; the outdoor yard and housing become visible as the player reaches the surface.
- The mobile path skips the carriage, station pair, original player/weapon rig, creature actors, combat effects, and original sound/game callbacks.
- Added a feature-tag main-scene override for `mobile_exploration`; the normal desktop main scene remains `welcome.tscn`.
- Added Android and Web export presets using the mobile scene and its dependencies.
- Added GitHub Actions for Godot import, scene smoke test, Android APK export, Web export, size reporting, and separate artifact uploads.

## Verification
- [x] Godot 4.7.2 headless project import passed.
- [x] The isolated mobile exploration scene passed the 8-frame headless smoke test on commit `b1f9d31`.
- [x] Android APK export succeeded on commit `b1f9d31`.
- [x] Web export succeeded on commit `b1f9d31`.
- [x] Workflow artifact upload succeeded on commit `b1f9d31`.
- [ ] Latest run with the original `world.gd` restored and separate artifacts is still being validated.
- [ ] Real-device touch, rendering, performance, memory, and browser testing remain outstanding.

## Build size observed in the first successful export
- Android APK: approximately 389 MB.
- Web PCK: approximately 362 MB; WebAssembly: approximately 38 MB.
- This is a large first build. A follow-up export enables mobile texture compression for Web and splits APK/Web artifacts; its size is not yet confirmed.

## Remaining work
- [ ] Extend the exploration route to the river, harbor, docks and other non-combat areas.
- [ ] Review remaining optional preloads and unused resources to reduce build size.
- [ ] Profile and optimize shaders, textures, physics and memory on Android/Web.
- [ ] Test on a real Android device and mobile browser; record FPS, memory, load time and issues.

## Current status
A separate mobile exploration edition now has a runnable route through the station, pump gallery, ascent and part of the outdoor city. Android and Web exports have both succeeded in CI, but the first builds are large and have not been tested on a physical phone or browser. The original `main` branch remains unchanged.
