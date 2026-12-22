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

## Required phases
- [x] Create a separate working branch from `main`.
- [x] Audit the entry scene and core startup chain.
- [x] Identify the main gameplay and environment-context dependencies.
- [x] Document the isolated exploration architecture and acceptance criteria.
- [ ] Extract environment construction from original game/story dependencies.
- [ ] Implement a dedicated exploration scene and controller.
- [ ] Add responsive touch movement, camera look, and safe contextual interaction.
- [ ] Audit rendering, shaders, physics, audio, and texture memory for Android/Web.
- [ ] Configure Android export and verify an APK build.
- [ ] Configure Web export and verify the exported build in a mobile browser.
- [ ] Test on a real Android device; record frame rate, memory use, load time, and known limitations.

## Current status
The branch contains the source audit and a concrete implementation architecture. No gameplay scripts have been changed, no mobile scene/controller has been implemented, and no APK/Web build has been produced. The original `main` branch remains unchanged.
