# BREWBOUND

A third-person 3D sandbox adventure prototype built with Godot 4.8.

## Current prototype

- 3D outdoor test area with a controllable character.
- On-screen movement, jump, collect, brew, and power buttons.
- Five collectible ingredient types.
- Distinct traversal traits for each brewed form: Skyling double-jumps, Cinder beast moves faster and leaps higher, Shellback trades speed for steadier movement, and the other forms have their own tuned movement.
- Two-ingredient brewing: the first ingredient chooses the form; the second chooses the power.
- Satchel capacity and regenerating energy.

This is an early playable prototype. It does not yet contain the full world, enemies, guardian encounters, recipe journal, save system, multiplayer, or polished character animations.

## Build an Android APK

GitHub Actions builds a debug APK automatically when code is pushed to `main`, or when the workflow is manually started.

1. Open the **Actions** tab.
2. Select **Build BREWBOUND Android APK**.
3. Open the latest successful run.
4. Download the **BREWBOUND-Android-APK** artifact ZIP and extract the APK.

The APK is a debug build for testing, not a Play Store release.

## Controls

Use the on-screen directional buttons to move. Jump to hop, collect when near a glowing ingredient, brew after collecting two ingredients, and use Power to activate the second ingredient's effect. Keyboard controls (WASD/arrows, Space, E) are also available when testing on desktop.

## Engine

Godot Engine 4.8. See https://godotengine.org/ and https://docs.godotengine.org/en/4.8/.
