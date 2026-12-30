# STEAL A PLANET — Android 3D Multiplayer

A first Godot 4 prototype with a 3D hub, twelve biome islands, glowing collectible planet-orbs, a base, a roaming guardian monster, coins, a speed upgrade, Android touch buttons, and an early ENet host/join implementation.

## Build an APK
1. Open the Actions tab.
2. Choose Build STEAL A PLANET Android APK.
3. Press Run workflow, or wait for a build after a push to main.
4. Download the STEAL-A-PLANET-Android-APK artifact from the completed run.

This is a debug APK for testing, not a Play Store release.

## Multiplayer
Uses ENet port 2456. The intended first test is on the same Wi-Fi: one device hosts; another joins using the host device's local IP. This is an early networking prototype, not yet reliable online matchmaking. Internet relay, player accounts and cloud saves are not implemented.

## Current limitations
The first milestone is a working project/build pipeline. Multiplayer spawning and synchronization still need testing and improvement. Polished monster attack animations, saving, sound, more detailed environments, and full progression are not complete. Original Roblox place files and Lua scripts cannot be converted automatically into Godot scenes; those systems need to be rebuilt.
