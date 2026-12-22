# Mobile Exploration Architecture

## Objective
Create a separate Android and mobile-browser edition of Zaton focused on walking, looking around, environmental storytelling, safe object interaction, and atmosphere. This is a separate product entry point; the desktop/original branch remains untouched.

## Hard boundary
The mobile exploration edition must not instantiate or expose weapon, firing, ammunition, damage, hostile encounter, or combat progression systems. Do not route through `welcome.gd -> main.tscn -> launch.gd -> main.gd`.

## Findings from source inspection
- The repository project files are at the repository root (not under `03-24h-Persistent/Source`).
- `project.godot` starts at `welcome.tscn`.
- `welcome.gd` switches directly to `main.tscn`.
- `main.tscn` starts `launch.gd`; `launch.gd` asynchronously loads `main.gd`.
- `main.gd` preloads `player.gd`, `creature.gd`, combat effects, weapon-bearing arms, and combat-driven story modules.
- `world.gd` inherits `geo.gd` and contains reusable environment construction methods, but it is not currently a standalone environment package:
  - `setup(context)` creates a station and calls `station.populate(self)`.
  - `station.populate` reaches through `world.game` to mount the station pair.
  - river/water setup and port-screen updates also reach back into the original game context.
  - `world._physics_process` expects original game mode constants.
  - some build stages construct story-specific signal/ferry systems.
- Existing `export_presets.cfg` contains a Windows Desktop preset only. Android and Web export presets are not yet configured or verified.
- The existing renderer configuration names Mobile as an alternative, but that alone does not prove that every shader/material works on Android or Web.

## Required separation work

### 1. Extract environment construction
A dedicated `mobile_world.gd` builder is now implemented and does not preload the original full `world.gd` controller. It builds:
- station geometry and collision;
- pump gallery, service passage and ascent stairs;
- surveyed street surface, yard, garden and housing;
- mobile-only low-cost environment defaults.

The mobile station path skips the carriage, station pair, original station effects and original game/encounter-dependent setup. Gallery, passage, ascent, garden and housing physics callbacks that expect the original game loop are disabled; the passage skips original game audio services. Puddle reflections are disabled in this mobile path.

The river, harbor, dock, ferry and remaining outdoor systems are not yet included. Each must be audited individually before reuse. Replace back-references such as `game.sfx`, `game.elapsed`, `game.mode`, `game.world.ferry`, and combat/story stage values with explicit optional services or local environment state. Do not instantiate story-specific signal or encounter actors just to satisfy dependencies.

### 2. Add a dedicated exploration runtime
Add a new root scene and controller, independent from `main.gd` and `player.gd`. The controller owns:
- a CharacterBody3D exploration avatar;
- a camera with touch-look input;
- a virtual joystick and context-action button;
- safe raycast-based inspection/interactions;
- pause/settings and language selection;
- optional save point/checkpoint state.

The controller may reuse approved environment assets and geometry after the environment builder has been decoupled.

### 3. Mobile input and UI
- Left-side virtual stick: movement.
- Right-side drag region: camera look.
- Context button appears only when a safe interactable is in range.
- Large, responsive touch targets; support portrait menu and landscape gameplay.
- Mouse/keyboard mappings remain available for desktop browser testing.
- Add sensitivity, UI scale, graphics preset, and audio controls.

### 4. Performance and compatibility
Audit and profile:
- custom shaders and shader globals;
- Forward+ versus Mobile renderer;
- volumetric fog, SSAO, glow, shadow map sizes, reflection viewports;
- high-resolution textures and large GLB resources;
- Jolt collision cost and static batching;
- audio stream memory and concurrent voices.

Use explicit quality tiers. Do not silently replace original desktop settings. Mobile presets must be isolated to the mobile edition.

### 5. Export and verification
- Android and Web export presets are configured with the `mobile_exploration` feature tag and selected-scene filtering.
- GitHub Actions installs pinned Godot 4.7.2 and export templates, imports the project, runs a headless exploration-scene smoke test, exports Android and Web builds, reports sizes and uploads artifacts.
- Headless import, scene smoke test, Android export and Web export all passed in CI for the first isolated build.
- The first artifact was very large; mobile Web texture compression and separate artifact uploads are being tested.
- A successful CI export is not a substitute for real-device testing.
- GitHub Pages must publish the exported Web build, not the repository source tree.
- Record Android device, OS, resolution, startup time, average/minimum FPS, memory, and known issues.

## Acceptance criteria
1. The mobile entry scene can start without loading `main.gd`, `player.gd`, `creature.gd`, `arms.gd`, or combat/story modules.
2. The player can walk, look around, pause, and interact with safe environmental objects using touch.
3. At least one representative environment route loads with collision and no missing resources.
4. Android APK installs and launches on a real Android device.
5. Web export loads and accepts touch input in a mobile browser.
6. No build is described as complete until its actual artifact and runtime smoke test have been verified.
