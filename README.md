# NDXPROJECT (NDXHUB V4.6)

Roblox ScriptHub & utility suite by **NDXWorkspace**, protected with **XyrenzAI Obfuscator** (`VM + SafeEnv`) and **NDX KeySystem** (KeyAuth).

## Official Loadstring
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/NDXWorkspace/NDXPROJECT/refs/heads/main/keysystem.lua"))()
```

## Repository Structure
| File | Description |
| :--- | :--- |
| `keysystem.lua` | Official entrypoint — KeyAuth v1.2 Login / License / Register, HWID-bound session, and signed one-time token handoff. |
| `NDXv4.3.lua` | Main Hub (V4.6) — Protected by XyrenzAI VM + Auth Gate (direct execution without KeySystem is blocked). |
| `AnimalHospital_NDX.lua` | Animal Hospital v2.1 OP + Safe Anti-Ban script (loaded from the Hub's Scripts tab). |
| `Fly GUI By NeanDX.lua` | Standalone Fly GUI utility (loaded from the Hub's Scripts tab). |
