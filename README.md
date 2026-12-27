# 🔥 NDXPROJECT (NDXHUB V4.6)

Official Roblox ScriptHub & utility suite by **NDXWorkspace**, protected with **XyrenzAI Obfuscator** (`VM + SafeEnv`) and **NDX KeySystem** (KeyAuth).

## 🚀 Official Loadstring
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/NDXWorkspace/NDXPROJECT/refs/heads/main/keysystem.lua"))()
```
*(Old `NDXHUB.lua` link automatically redirects to `keysystem.lua`.)*

## 📁 Repository Structure
| File | Description |
| :--- | :--- |
| `keysystem.lua` | **Official Entrypoint** — KeyAuth Login / License / Register with double-verify (`check`), HWID-bound session, and signed one-time token handoff. |
| `NDXv4.3.lua` | **Main Hub (V4.6)** — Protected by XyrenzAI VM + Auth Gate (direct execution without KeySystem is blocked). |
| `NDXHUB.lua` | Compatibility redirect loader pointing to `keysystem.lua`. |
| `Fly GUI By NeanDX.lua` | Standalone Fly GUI utility (loaded from the Hub's Scripts tab). |
