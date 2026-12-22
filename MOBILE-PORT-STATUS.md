# Zaton Mobile Exploration — Port Status

This branch is reserved for a separate, non-combat mobile edition. The original `main` branch is preserved.

## Goal
Prepare Android and mobile-browser editions focused on exploration, story, dialogue, environmental interaction, and atmosphere. The mobile edition must not expose firearms, shooting, weapon handling, or combat encounters.

## Initial repository audit
- Godot project: 4.7
- Main scene: `res://welcome.tscn`
- 3D project with a 1920x1080 design viewport and `canvas_items` stretch mode.
- Rendering defaults to Forward+, with the Mobile renderer configured as an alternative.
- Project uses Jolt Physics and custom shader globals.
- Source import contains approximately 1,845 files (including scenes, scripts, assets, and audio).
- No verified Android or Web export presets were present during the initial audit.
- GitHub Pages currently publishes the repository site; it is not yet a Godot Web export.

## Porting rules
1. Keep `main` unchanged; all mobile-edition work belongs on this branch.
2. Do not copy combat functionality into the mobile edition.
3. Preserve non-combat environments, locations, characters, story content, ambience, and interface assets where technically compatible.
4. Add touch movement, camera look, and context interaction only after the non-combat scene flow is isolated.
5. Do not claim a successful APK or Web build until an actual Godot export and runtime smoke test have passed.

## Required implementation phases
- [ ] Identify the non-combat exploration scene flow and its dependencies.
- [ ] Create a mobile-safe entry scene that does not load combat systems.
- [ ] Add responsive touch movement, camera look, and contextual interaction.
- [ ] Audit rendering, shaders, physics, audio, and texture memory for Android.
- [ ] Configure Android export and verify an APK build.
- [ ] Configure Web export and verify the exported build in a mobile browser.
- [ ] Test on a real Android device; record frame rate, memory use, load time, and known limitations.

## Current status
Branch created from the original `main`. This commit records the scope and audit only; it is not an exported or playable mobile build.
