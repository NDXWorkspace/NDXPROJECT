# NDXPROJECT (NDXHUB V7.0 Ultimate)

Roblox ScriptHub & utility suite by **NDXWorkspace**, protected with **XyrenzAI Obfuscator** (`VM + SafeEnv`) and **NDX KeySystem** (KeyAuth API v1.2 + Auth Gate v2).

## Official Loadstring
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/NDXWorkspace/NDXPROJECT/refs/heads/main/keysystem.lua"))()
```

## Repository Structure
| File | Description |
| :--- | :--- |
| `keysystem.lua` | Official entrypoint — KeyAuth v1.2 Login / License / Register (with auto-retry), HWID-bound session, and **Auth Gate v2** (`PlaceId` + 30s nonce signed one-time token handoff). |
| `NDXv4.3.lua` | Main Hub (**V7.2 Ultimate**, filename kept for backward compatibility) — Official NDXHUB Logo (PNG + Procedural Vector), Custom `NDXIcons` Library (10 dynamic-themed tab icons + search icon), Game Info Tab (Logo, Place/Universe/Job ID, Global Players/Visits, Live Server Executor Heuristic Scanner), Global Search Bar, 5 Theme Presets, Mobile/PC Auto-Scale, Notification Stack, Aimbot v2, ESP v2, Fly v2, Per-Game Waypoints, Smart Server Hop, Config Profiles JSON, Auto-Detect Game Banner, & Auth Gate v2. |
| `NDXIcons.lua` | Standalone custom procedural vector icon library (16 crisp theme-reactive Roblox UI icons, zero external AssetID dependencies). |
| `assets/ndxhub_logo.png` | Official NDXHUB 256x256 cyber hexagonal emblem loaded by the Hub via `getcustomasset`. |
| `AnimalHospital_NDX.lua` | Animal Hospital **v6.0 Ultimate** — Unified 2-Stage Interact, Auto DNA, Multi-Window Check-In, Live Radar, Inventory-Verified Item Grabber, Auto Close Window, Config Save & Safe Anti-Ban. |
| `Fly GUI By NeanDX.lua` | Standalone Fly GUI utility (loaded from the Hub's Scripts tab). |
