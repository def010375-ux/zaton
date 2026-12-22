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
- Added first-person walking, keyboard fallback, touch joystick, touch camera look, safe inspection prompts, pause menu, language toggle, and a mobile-only graphics toggle.
- Reused the original station geometry and collision from `station.gd`.
- Added an exploration-only station build path that skips the original carriage, character/weapon rig, station pair, and encounter-dependent ambience.
- Added a feature-tag main-scene override for `mobile_exploration`; the normal desktop main scene remains `welcome.tscn`.
- Added Android and Web export presets.
- Added GitHub Actions to import the project, smoke-test the exploration scene, export an Android APK and Web build, and upload both as artifacts.

## Verification
- [x] Godot 4.7.2 headless project import passed.
- [x] The isolated exploration scene passed an 8-frame headless smoke test (workflow run for commit `19f8be9`).
- [ ] The combined Android/Web export workflow is running; artifacts are not yet verified.
- [ ] Real-device touch, rendering, performance, memory, and browser testing remain outstanding.

## Remaining work
- [ ] Expand beyond the station into the rest of the original non-combat environment.
- [ ] Decouple outdoor environment modules from original story/game callbacks where required.
- [ ] Profile and optimize full route, shaders, textures, physics, and audio for Android/Web.
- [ ] Verify APK and Web artifacts from the export workflow.
- [ ] Test on a real Android device and mobile browser; record FPS, memory, load time, and issues.

## Current status
A separate, runnable exploration scene now exists and passes a headless smoke test. The first implemented area is the original station, with touch movement/look and safe inspection. The complete original route has not yet been ported, and no APK/Web artifact has yet been confirmed. The original `main` branch remains unchanged.
