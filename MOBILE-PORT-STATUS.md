# Zaton Mobile Exploration — Port Status

This branch is reserved for a separate, non-combat mobile edition. The original `main` branch is preserved.

## Goal
Prepare Android and mobile-browser editions focused on exploration, story, dialogue, environmental interaction, and atmosphere. The mobile edition must not expose firearms, shooting, weapon handling, or combat encounters.

## Repository audit (2026-12-22)
- Godot project: 4.7.
- Main scene: `res://welcome.tscn`; it changes to `res://main.tscn`.
- `main.tscn` loads `launch.gd`, which loads `main.gd` and runs its staged world/player/HUD initialization.
- The world is assembled procedurally by `world.gd` and its build methods.
- 3D project with a 1920x1080 design viewport and `canvas_items` stretch mode.
- Rendering defaults to Forward+, with the Mobile renderer configured as an alternative.
- Project uses Jolt Physics and custom shader globals.
- Source import contains approximately 1,845 files (including scenes, scripts, assets, and audio).
- No verified Android or Web export presets were present during the initial audit.
- GitHub Pages currently publishes the repository site; it is not yet a Godot Web export.

## Important architectural finding
The current gameplay is not split into a standalone exploration mode. `main.gd` directly initializes the player, creature actors, combat effects, weapon-bearing player rig, and combat-driven story stages. `player.gd` itself owns weapon state, firing, ammunition, damage, and movement. The main story progression also references hostile encounters.

Therefore, simply adding touch buttons or changing the renderer would still launch the existing combat game. That is not an acceptable mobile-edition implementation. A separate exploration flow must first be designed and isolated from those systems.

## Porting rules
1. Keep `main` unchanged; all mobile-edition work belongs on this branch.
2. Do not copy combat functionality into the mobile edition.
3. Preserve non-combat environments, locations, characters, story content, ambience, and interface assets where technically compatible.
4. Build a dedicated exploration entry scene and player controller that do not instantiate combat systems.
5. Add touch movement, camera look, and context interaction only to that isolated exploration flow.
6. Audit rendering, shaders, physics, audio, and texture memory for Android and Web.
7. Do not claim a successful APK or Web build until an actual Godot export and runtime smoke test have passed.

## Required implementation phases
- [x] Create a separate working branch from `main`.
- [x] Audit the entry scene and core startup chain.
- [x] Identify the main architectural blocker to a safe mobile edition.
- [ ] Design and implement a mobile-safe exploration scene and story route.
- [ ] Add responsive touch movement, camera look, and contextual interaction.
- [ ] Audit rendering, shaders, physics, audio, and texture memory for Android.
- [ ] Configure Android export and verify an APK build.
- [ ] Configure Web export and verify the exported build in a mobile browser.
- [ ] Test on a real Android device; record frame rate, memory use, load time, and known limitations.

## Current status
The branch contains this audit and port scope only. No gameplay scripts have been changed, and no APK/Web build has been produced. The original `main` branch remains unchanged.
