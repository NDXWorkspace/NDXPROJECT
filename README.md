# NDXPROJECT (NDXHUB V9.0 Bento Pro & Acrylic Glass Edition)

Roblox ScriptHub & utility suite by **NDXWorkspace**, built with a multi-component **Bento Pro Dashboard + Acrylic Glassmorphism UI** (Hero Banner, 2x2 Live KPI Grid, 2x2 Quick Action Tiles, Theme Swatch Cards, Segmented Controls, Dual-Action Rows, Keycap Badges, Sidebar Profile Card, Footer Status Bar & Intro Loader), protected with **XyrenzAI Obfuscator v2.0.0-ULTRA** (`VM + SafeEnv`) and **NDX KeySystem** (KeyAuth API v1.2 + Auth Gate v2).

## Official Loadstring
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/NDXWorkspace/NDXPROJECT/refs/heads/main/keysystem.lua"))()
```

## Repository Structure
| File | Description |
| :--- | :--- |
| `keysystem.lua` | Official entrypoint — KeyAuth v1.2 Login / License / Register (with auto-retry), HWID-bound session, and **Auth Gate v2** (`PlaceId` + 30s nonce signed one-time token handoff). |
| `NDXv4.3.lua` | Main Hub (**V8.0 Acrylic Glass Edition**, filename kept for backward compatibility) — Multi-layer DropShadow, Top Neon Glow Strip, Adjustable Glass Transparency & Acrylic Blur, MacLib Active Pill Sidebar, Official NDXHUB Logo, Custom `NDXIcons` Library, Game Info Tab (Logo + Live Server Executor Heuristic Scanner), Global Search Bar, 5 Glass Theme Presets, Mobile/PC Auto-Scale, Notification Stack, Aimbot v2, ESP v2, Fly v2, Per-Game Waypoints, Smart Server Hop, Config Profiles JSON, Auto-Detect Game Banner, & Auth Gate v2. |
| `NDXIcons.lua` | Standalone custom procedural vector icon library (16 crisp theme-reactive Roblox UI icons, zero external AssetID dependencies). |
| `assets/ndxhub_logo.png` | Official NDXHUB 256x256 cyber hexagonal emblem loaded by the Hub via `getcustomasset`. |
| `AnimalHospital_NDX.lua` | Animal Hospital **v6.0 Ultimate** — Unified 2-Stage Interact, Auto DNA, Multi-Window Check-In, Live Radar, Inventory-Verified Item Grabber, Auto Close Window, Config Save & Safe Anti-Ban. |
| `Fly GUI By NeanDX.lua` | Standalone Fly GUI utility (loaded from the Hub's Scripts tab). |
